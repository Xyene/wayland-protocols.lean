import Wayland.Core
import Wayland.Wire.ExportDmabuf

namespace Wayland.ExportDmabuf

def managerInterface : String := "zwlr_export_dmabuf_manager_v1"
def frameInterface : String := "zwlr_export_dmabuf_frame_v1"
def interfaces : List String := [managerInterface, frameInterface]

inductive CancelReason where
  | temporary | permanent | resizing
  deriving Repr, BEq, DecidableEq

def CancelReason.ofWire (value : Nat) : Option CancelReason :=
  let code := (Int.ofNat value)
  if code == Wire.zwlr_export_dmabuf_frame_v1.Enum_cancel_reason.temporary.value then some .temporary
  else if code == Wire.zwlr_export_dmabuf_frame_v1.Enum_cancel_reason.permanent.value then some .permanent
  else if code == Wire.zwlr_export_dmabuf_frame_v1.Enum_cancel_reason.resizing.value then some .resizing
  else none

inductive FramePhase where
  | waiting
  | collecting (advertised received : Nat)
  | ready
  | cancelled (reason : CancelReason)
  deriving Repr, BEq, DecidableEq

def FramePhase.inFlight : FramePhase → Bool
  | .waiting | .collecting .. => true
  | _ => false

structure Frame where
  output : Id
  overlayCursor : Int
  followsPermanentFailure : Bool
  phase : FramePhase := .waiting
  deriving Repr, BEq

structure Data where
  frames : List (Id × Frame) := []
  permanentlyFailed : List Id := []

abbrev CaptureWorld := World Data

def putFrame (w : CaptureWorld) (id : Id) (frame : Frame) : CaptureWorld :=
  w.withData {w.data with frames := (id, frame) :: w.data.frames.filter (·.1 != id)}

def sameOutput (w : CaptureWorld) (a b : Id) : Bool :=
  a == b || (!w.outputRemoved a && !w.outputRemoved b &&
    (w.outputGlobals.lookup a).any (fun global => w.outputGlobals.lookup b == some global))

def knownFailed (w : CaptureWorld) (output : Id) : Bool :=
  w.data.permanentlyFailed.any (sameOutput w output)

inductive Op where
  | capture (frame : Id) (overlayCursor : Int) (output : Id)
  deriving Repr, BEq

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/wlr-export-dmabuf-unstable-v1.xml", iface, element, quote⟩

def bindManager : Clause (CaptureWorld × Id) (Decision Data) where
  id := "zwlr_export_dmabuf_manager_v1.bind.manager"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "request/bind",
    "Binds a new, client-created object to the server using the specified name as the identifier."⟩
  phase := .effect
  guard := Guard.ofBool fun (w, id) => w.fresh id
  effect := fun (w, id) => .accept (w.put id (.foreign managerInterface))

structure Capture where
  world : CaptureWorld
  newFrame : Id
  overlayCursor : Int
  output : Id

def captureOutput : Clause Capture (Decision Data) where
  id := "zwlr_export_dmabuf_manager_v1.capture_output.create_frame"
  xml := anchor managerInterface "request/capture_output" "Capture the next frame of an entire output."
  phase := .effect
  guard := Guard.ofBool fun c =>
    c.world.fresh c.newFrame && c.world.liveRecipient ⟨c.output, "wl_output", "", []⟩
  effect c :=
    let frame : Frame := ⟨c.output, c.overlayCursor, knownFailed c.world c.output, .waiting⟩
    .accept (putFrame (c.world.put c.newFrame (.foreign frameInterface)) c.newFrame frame)

def destroyManager : Clause (CaptureWorld × Id) (Decision Data) where
  id := "zwlr_export_dmabuf_manager_v1.destroy.preserve_frames"
  xml := anchor managerInterface "request/destroy"
    "All objects created by the manager will still remain valid, until their appropriate destroy request has been called."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => w.liveRecipient ⟨id, managerInterface, "", []⟩
  effect := fun (w, id) => .accept (w.kill id)

def destroyFrame : Clause (CaptureWorld × Id) (Decision Data) where
  id := "zwlr_export_dmabuf_frame_v1.destroy.retire_frame"
  xml := anchor frameInterface "request/destroy" "It can be called at any time by the client."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => w.liveRecipient ⟨id, frameInterface, "", []⟩
  effect := fun (w, id) => .accept ((w.kill id).withData
    {w.data with frames := w.data.frames.filter (·.1 != id)})

def rules : Rules Data Op := fun s id obj action =>
  let world := s.world
  if obj.iface == managerInterface then
    match action with
    | .core (.bind ..) => some (Decision.ofClause bindManager (world, id))
    | .core .destroy => some (Decision.ofClause destroyManager (world, id))
    | .protocol (.capture newFrame overlay output) =>
      let c : Capture := ⟨world, newFrame, overlay, output⟩
      some (if captureOutput.test c then Decision.ofClause captureOutput c else badObject)
    | _ => none
  else if obj.iface == frameInterface then
    match action with
    | .core .destroy => some (Decision.ofClause destroyFrame (world, id))
    | _ => none
  else none

inductive Signal where
  | describe (objects : Nat)
  | object
  | ready (nanoseconds : Nat)
  | cancel (reason : CancelReason)
  deriving Repr, BEq, DecidableEq

structure Delivery where
  world : CaptureWorld
  id : Id
  frame : Frame
  signal : Signal

private def Delivery.modify (c : Delivery) (phase : FramePhase) : CaptureWorld :=
  putFrame c.world c.id {c.frame with phase}

def describeFrame : Clause Delivery CaptureWorld where
  id := "zwlr_export_dmabuf_frame_v1.frame.describe"
  xml := anchor frameInterface "event/frame"
    "If the capture didn't fail, this event is always emitted first before any other events."
  phase := .state
  guard := Guard.ofBool fun c =>
    match c.frame.phase, c.signal with
    | .waiting, .describe _ => true
    | _, _ => false
  effect c := match c.signal with
    | .describe objects => c.modify (.collecting objects 0)
    | _ => c.world

def transferObject : Clause Delivery CaptureWorld where
  id := "zwlr_export_dmabuf_frame_v1.object.transfer"
  xml := anchor frameInterface "event/frame"
    "This event is followed by a number of \"object\" as specified by the \"num_objects\" argument."
  phase := .state
  guard := Guard.ofBool fun c =>
    match c.frame.phase, c.signal with
    | .collecting advertised received, .object => received < advertised
    | _, _ => false
  effect c := match c.frame.phase with
    | .collecting advertised received => c.modify (.collecting advertised (received + 1))
    | _ => c.world

def announceReady : Clause Delivery CaptureWorld where
  id := "zwlr_export_dmabuf_frame_v1.ready.readable"
  xml := anchor frameInterface "description"
    "If the capture is successful, the compositor will first send a \"frame\" event, followed by one or several \"object\"."
  phase := .state
  guard := Guard.ofBool fun c =>
    match c.frame.phase, c.signal with
    | .collecting advertised received, .ready _ =>
      decide (0 < advertised ∧ received = advertised) && !c.frame.followsPermanentFailure
    | _, _ => false
  effect c := c.modify .ready

def validTimestamp : Clause Delivery CaptureWorld where
  id := "zwlr_export_dmabuf_frame_v1.ready.valid_timestamp"
  xml := anchor frameInterface "event/ready" "Hence, for valid timestamps tv_nsec must be in [0, 999999999]."
  phase := .arguments
  guard := Guard.ofBool fun c =>
    match c.signal with
    | .ready nanoseconds => nanoseconds < 1000000000
    | _ => false
  effect c := c.world

def validObjectCount : Clause Delivery CaptureWorld where
  id := "zwlr_export_dmabuf_frame_v1.frame.object_count"
  xml := anchor frameInterface "event/frame/arg/num_objects"
    "indicates how many objects (FDs) the frame has (max 4)"
  phase := .arguments
  guard := Guard.ofBool fun c =>
    match c.signal with
    | .describe count => count ≤ 4
    | _ => false
  effect c := c.world

def cancelFrame : Clause Delivery CaptureWorld where
  id := "zwlr_export_dmabuf_frame_v1.cancel.before_ready"
  xml := anchor frameInterface "description"
    "If the capture failed, the \"cancel\" event is sent. This can happen anytime before the \"ready\" event."
  phase := .state
  guard := Guard.ofBool fun c =>
    match c.signal with
    | .cancel _ => c.frame.phase.inFlight
    | _ => false
  effect c := match c.signal with
    | .cancel reason => c.modify (.cancelled reason)
    | _ => c.world

def markPermanent : Clause Delivery CaptureWorld where
  id := "zwlr_export_dmabuf_frame_v1.cancel.remember_permanent_failure"
  xml := anchor frameInterface "event/cancel"
    "If the failure is permanent, any further attempts to capture the same source will fail again."
  phase := .effect
  guard := Guard.ofBool fun c => c.signal == .cancel .permanent
  effect c :=
    let data := c.world.data
    c.world.withData {data with permanentlyFailed := c.frame.output :: data.permanentlyFailed}

def stateClauses : List (Clause Delivery CaptureWorld) :=
  [describeFrame, transferObject, announceReady, cancelFrame]

def acceptDelivery (c : Delivery) : Except String (CaptureWorld × List String) :=
  let arguments := Clause.active [validObjectCount, validTimestamp] .arguments [] c
  let fault := match c.signal with
    | .describe _ => some "exportDmabuf.invalidObjectCount"
    | .ready _ => some "exportDmabuf.invalidTimestamp"
    | _ => none
  if let some reason := if arguments.isEmpty then fault else none then
    .error reason
  else
    let active := Clause.active stateClauses .state [] c
    match active with
    | [clause] =>
      let next := clause.effect c
      let effect := Clause.active [markPermanent] .effect [] c
      let next := effect.foldl (fun w ext => ext.effect {c with world := w}) next
      .ok (next, (arguments ++ active ++ effect).map (·.id))
    | [] => .error "exportDmabuf.frameSequence"
    | _ => .error "exportDmabuf.frameClauseOverlap"

def observe (w : CaptureWorld) (id : Id) (signal : Signal) :
    Except String (CaptureWorld × List String) :=
  if w.liveRecipient ⟨id, frameInterface, "", []⟩ then
    match w.data.frames.lookup id with
    | some frame => acceptDelivery ⟨w, id, frame, signal⟩
    | none => .error "exportDmabuf.missingFrameState"
  else .error "exportDmabuf.missingLiveFrame"

end Wayland.ExportDmabuf
