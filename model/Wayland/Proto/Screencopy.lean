import Wayland.Core
import Wayland.Wire.Screencopy

namespace Wayland.Screencopy

def managerInterface := "zwlr_screencopy_manager_v1"
def frameInterface := "zwlr_screencopy_frame_v1"
def interfaces := [managerInterface, frameInterface]

structure Rectangle where
  x : Int
  y : Int
  width : Int
  height : Int
  deriving Repr, BEq

structure ShmLayout where
  format : Nat
  width : Nat
  height : Nat
  stride : Nat
  deriving Repr, BEq

structure DmabufLayout where
  format : Nat
  width : Nat
  height : Nat
  deriving Repr, BEq

structure Timestamp where
  secondsHigh : Nat
  secondsLow : Nat
  nanoseconds : Nat
  deriving Repr, BEq

inductive Compatibility where
  | compatible | incompatible | unknown
  deriving Repr, BEq

structure Copy where
  buffer : Id
  withDamage : Bool
  compatibility : Compatibility
  damageEvents : Nat := 0
  deriving Repr, BEq

inductive Phase where
  | enumerating
  | offered
  | copying (copy : Copy)
  | flagged (copy : Copy) (bits : Nat)
  | ready (timestamp : Timestamp)
  | failed (used : Bool)
  deriving Repr, BEq

def Phase.used : Phase → Bool
  | .enumerating | .offered => false
  | .failed used => used
  | .copying _ | .flagged _ _ | .ready _ => true

def Phase.finished : Phase → Bool
  | .ready _ | .failed _ => true
  | _ => false

def Phase.awaitsOffers : Phase → Bool
  | .enumerating => true
  | _ => false

structure Frame where
  manager : Id
  version : Nat
  output : Id
  overlayCursor : Int
  region : Option Rectangle
  phase : Phase := .enumerating
  shm : Option ShmLayout := none
  dmabuf : Option DmabufLayout := none
  deriving Repr, BEq

structure Data where
  managers : List (Id × Nat) := []
  frames : List (Id × Frame) := []
  shmBuffers : List (Id × ShmLayout) := []

private def set (xs : List (Id × α)) (id : Id) (value : α) : List (Id × α) :=
  (id, value) :: xs.filter (·.1 != id)

def Data.putFrame (d : Data) (id : Id) (frame : Frame) : Data :=
  {d with frames := set d.frames id frame}

def Data.observeShmBuffer (d : Data) (id : Id) (layout : ShmLayout) : Data :=
  {d with shmBuffers := set d.shmBuffers id layout}

def Data.forgetBuffer (d : Data) (id : Id) : Data :=
  {d with shmBuffers := d.shmBuffers.filter (·.1 != id)}

/-- An unknown producer or descriptor stays open. A known shm client buffer
is compatible only if the frame advertised matching shm attributes. -/
def compatibility (w : World Data) (f : Frame) (id : Id) : Compatibility :=
  if f.shm.isNone && f.dmabuf.isNone then .incompatible
  else
    match w.data.shmBuffers.lookup id with
    | none =>
      match w.bufferExtent id with
      | none => .unknown
      | some size =>
        if f.shm.any (fun layout => (layout.width, layout.height) == size) ||
            f.dmabuf.any (fun layout => (layout.width, layout.height) == size) then .unknown
        else .incompatible
    | some layout => if f.shm == some layout then .compatible else .incompatible

inductive Op where
  | capture (frame : Id) (overlayCursor : Int) (output : Id) (region : Option Rectangle)
  | copy (buffer : Id) (withDamage rejectAttributes : Bool)
  deriving Repr, BEq

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/wlr-screencopy-unstable-v1.xml", iface, element, quote⟩

def bindManager : Clause (World Data × Id × Nat) (Decision Data) where
  id := "zwlr_screencopy_manager_v1.bind.manager"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "request/bind",
    "Binds a new, client-created object to the server using the specified name as the identifier."⟩
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let data := {c.1.data with managers := set c.1.data.managers c.2.1 c.2.2}
    .accept ((c.1.put c.2.1 (.foreign managerInterface)).withData data)

structure Capture where
  world : World Data
  id : Id
  frame : Frame

private def Capture.create (c : Capture) : Decision Data :=
  .accept ((c.world.put c.id (.foreign frameInterface)).withData (c.world.data.putFrame c.id c.frame))

def captureOutput : Clause Capture (Decision Data) where
  id := "zwlr_screencopy_manager_v1.capture_output.create_frame"
  xml := anchor managerInterface "request/capture_output" "Capture the next frame of an entire output."
  phase := .effect
  guard := Guard.ofBool (fun c => c.frame.region.isNone)
  effect := Capture.create

def captureRegion : Clause Capture (Decision Data) where
  id := "zwlr_screencopy_manager_v1.capture_output_region.create_frame"
  xml := anchor managerInterface "request/capture_output_region" "Capture the next frame of an output's region."
  phase := .effect
  guard := Guard.ofBool (fun c => c.frame.region.isSome)
  effect := Capture.create

def destroyManager : Clause (World Data × Id) (Decision Data) where
  id := "zwlr_screencopy_manager_v1.destroy.preserve_frames"
  xml := anchor managerInterface "request/destroy"
    "All objects created by the manager will still remain valid, until their appropriate destroy request has been called."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData {c.1.data with
    managers := c.1.data.managers.filter (·.1 != c.2)})

def destroyFrame : Clause (World Data × Id) (Decision Data) where
  id := "zwlr_screencopy_frame_v1.destroy.retire_frame"
  xml := anchor frameInterface "request/destroy" "This request can be sent at any time by the client."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData {c.1.data with
    frames := c.1.data.frames.filter (·.1 != c.2)})

structure CopyContext where
  world : World Data
  id : Id
  frame : Frame
  buffer : Id
  withDamage : Bool
  rejectAttributes : Bool

def CopyContext.compatibility (c : CopyContext) : Compatibility :=
  Screencopy.compatibility c.world c.frame c.buffer

private def CopyContext.start (c : CopyContext) : Decision Data :=
  let next := {c.frame with phase := .copying ⟨c.buffer, c.withDamage, c.compatibility, 0⟩}
  .accept (c.world.withData (c.world.data.putFrame c.id next))

def alreadyUsed : Clause CopyContext Fault where
  id := "zwlr_screencopy_frame_v1.copy.already_used"
  xml := anchor frameInterface "enum/error/entry/already_used" "the object has already been used to copy a wl_buffer"
  phase := .state
  guard := Guard.ofBool (fun c => c.frame.phase.used)
  effect c := ⟨c.id, frameInterface, Wire.zwlr_screencopy_frame_v1.Enum_error.already_used.value.toNat⟩

def invalidBuffer : Clause CopyContext Fault where
  id := "zwlr_screencopy_frame_v1.copy.invalid_buffer"
  xml := anchor frameInterface "enum/error/entry/invalid_buffer" "buffer attributes are invalid"
  phase := .state
  guard := Guard.ofBool (fun c =>
    (c.frame.phase == .offered || c.frame.phase.used) && c.rejectAttributes && c.compatibility != .compatible)
  effect c := ⟨c.id, frameInterface, Wire.zwlr_screencopy_frame_v1.Enum_error.invalid_buffer.value.toNat⟩

def prematureCopy : Clause CopyContext (Decision Data) where
  id := "zwlr_screencopy_frame_v1.copy.before_offers_complete"
  xml := anchor frameInterface "description"
    "The \"buffer_done\" event is sent afterwards to indicate that all supported buffer types have been enumerated. The client will then be able to send a \"copy\" request."
  phase := .state
  guard := Guard.ofBool (fun c => c.frame.phase.awaitsOffers)
  effect _ := .gap {name := "screencopy.copyBeforeOffersComplete"}

def copyAfterFailure : Clause CopyContext (Decision Data) where
  id := "zwlr_screencopy_frame_v1.copy.after_failure"
  xml := anchor frameInterface "description"
    "Once either a \"ready\" or a \"failed\" event is received, the client should destroy the frame."
  phase := .state
  guard := Guard.ofBool (fun c => c.frame.phase == .failed false)
  effect _ := .gap {name := "screencopy.copyAfterUnusedFailure"}

def copyFrame : Clause CopyContext (Decision Data) where
  id := "zwlr_screencopy_frame_v1.copy.submit"
  xml := anchor frameInterface "request/copy" "Copy the frame to the supplied buffer."
  phase := .effect
  guard := Guard.ofBool (fun c => c.frame.phase == .offered && !c.withDamage && !c.rejectAttributes)
  effect := CopyContext.start

def copyDamaged : Clause CopyContext (Decision Data) where
  id := "zwlr_screencopy_frame_v1.copy_with_damage.submit"
  xml := anchor frameInterface "request/copy_with_damage" "Same as copy, except it waits until there is damage to copy."
  phase := .effect
  guard := Guard.ofBool (fun c =>
    c.frame.version ≥ 2 && c.frame.phase == .offered && c.withDamage && !c.rejectAttributes)
  effect := CopyContext.start

def copyDecision (c : CopyContext) : Decision Data :=
  if c.withDamage && c.frame.version < 2 then badMethod
  else
    let faults := resolveClauseFaults "screencopy.copyFaultPrecedence" [alreadyUsed, invalidBuffer] .state c
    let gaps := (Clause.active [prematureCopy, copyAfterFailure] .state [] c).head?
    let effects := (Clause.active [copyFrame, copyDamaged] .effect [] c).head?
    (faults.or ((gaps.or effects).map (Decision.ofClause · c))).getD
      (.gap {name := "screencopy.unavailableCopyChoice"})

def rules : Rules Data Op := fun s id obj action =>
  let w := s.world
  match obj, action with
  | .foreign "zwlr_screencopy_manager_v1", .core (.bind _ version) =>
    some (Decision.ofClause bindManager (w, id, version))
  | .foreign "zwlr_screencopy_manager_v1", .protocol (.capture frame overlay output region) => do
    let version ← w.data.managers.lookup id
    if !w.fresh frame || !(w.get output).any (fun o => o.iface == "wl_output") then
      return badObject
    let context : Capture := ⟨w, frame, {manager := id, version, output, overlayCursor := overlay, region}⟩
    (Clause.active [captureOutput, captureRegion] .effect [] context).head?.map (Decision.ofClause · context)
  | .foreign "zwlr_screencopy_manager_v1", .core .destroy =>
    some (Decision.ofClause destroyManager (w, id))
  | .foreign "zwlr_screencopy_frame_v1", .protocol (.copy buffer damaged reject) => do
    let frame ← w.data.frames.lookup id
    if w.dead.contains buffer || (w.get buffer).any (fun o => o.iface != "wl_buffer") then
      return badObject
    return copyDecision ⟨w, id, frame, buffer, damaged, reject⟩
  | .foreign "zwlr_screencopy_frame_v1", .core .destroy =>
    some (Decision.ofClause destroyFrame (w, id))
  | _, _ => none

inductive Signal where
  | shm (layout : ShmLayout)
  | dma (layout : DmabufLayout)
  | bufferDone
  | flags (bits : Nat)
  | damage
  | ready (time : Timestamp)
  | failed
  deriving Repr, BEq

def offerShm : Clause (Frame × ShmLayout) Frame where
  id := "zwlr_screencopy_frame_v1.buffer.shm_layout"
  xml := anchor frameInterface "event/buffer"
    "This event is sent once after the frame is created if wl_shm buffers are supported."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.phase.awaitsOffers && c.1.shm.isNone)
  effect c := {c.1 with shm := some c.2, phase := if c.1.version < 3 then .offered else .enumerating}

def offerDmabuf : Clause (Frame × DmabufLayout) Frame where
  id := "zwlr_screencopy_frame_v1.linux_dmabuf.dmabuf_layout"
  xml := anchor frameInterface "event/linux_dmabuf"
    "This event is sent once after the frame is created if linux-dmabuf buffers are supported."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.version ≥ 3 && c.1.phase.awaitsOffers && c.1.dmabuf.isNone)
  effect c := {c.1 with dmabuf := some c.2}

def finishOffers : Clause Frame Frame where
  id := "zwlr_screencopy_frame_v1.buffer_done.complete_offers"
  xml := anchor frameInterface "event/buffer_done" "This event is sent once after all buffer events have been sent."
  phase := .effect
  guard := Guard.ofBool (fun f => f.version ≥ 3 && f.phase.awaitsOffers)
  effect f := {f with phase := .offered}

def indicateFlags : Clause (Frame × Nat) Frame where
  id := "zwlr_screencopy_frame_v1.flags.before_ready"
  xml := anchor frameInterface "event/flags" "This event is sent once before the \"ready\" event."
  phase := .effect
  guard := Guard.ofBool (fun c =>
    match c.1.phase with
    | .copying copy => copy.compatibility != .incompatible && c.2 ≤ 1
    | _ => false)
  effect c :=
    match c.1.phase with
    | .copying copy => {c.1 with phase := .flagged copy c.2}
    | _ => c.1

def indicateDamage : Clause Frame Frame where
  id := "zwlr_screencopy_frame_v1.damage.damage_copy"
  xml := anchor frameInterface "event/damage"
    "This event is sent right before the ready event when copy_with_damage is requested. It may be generated multiple times for each copy_with_damage request."
  phase := .effect
  guard := Guard.ofBool (fun f =>
    match f.phase with
    | .copying copy | .flagged copy _ => copy.withDamage && copy.compatibility != .incompatible
    | _ => false)
  effect f :=
    let count (copy : Copy) := {copy with damageEvents := copy.damageEvents + 1}
    match f.phase with
    | .copying copy => {f with phase := .copying (count copy)}
    | .flagged copy bits => {f with phase := .flagged (count copy) bits}
    | _ => f

def indicateReady : Clause (Frame × Timestamp) Frame where
  id := "zwlr_screencopy_frame_v1.ready.success"
  xml := anchor frameInterface "event/ready" "Hence, for valid timestamps tv_nsec must be in [0, 999999999]."
  phase := .effect
  guard := Guard.ofBool (fun c =>
    match c.1.phase with
    | .flagged copy _ => c.2.nanoseconds < 1000000000 && (!copy.withDamage || copy.damageEvents > 0)
    | _ => false)
  effect c := {c.1 with phase := .ready c.2}

def indicateFailure : Clause Frame Frame where
  id := "zwlr_screencopy_frame_v1.failed.terminate"
  xml := anchor frameInterface "description"
    "If the capture failed, the \"failed\" event is sent. This can happen anytime before the \"ready\" event."
  phase := .effect
  guard := Guard.ofBool (fun f => !f.phase.finished)
  effect f := {f with phase := .failed f.phase.used}

def applySignal (f : Frame) (signal : Signal) : Except String (Frame × String) :=
  let fire {C : Type} (c : Clause C Frame) (context : C) :=
    if c.test context then .ok (c.effect context, c.id) else .error c.id
  match signal with
  | .shm layout => fire offerShm (f, layout)
  | .dma layout => fire offerDmabuf (f, layout)
  | .bufferDone => fire finishOffers f
  | .flags bits => fire indicateFlags (f, bits)
  | .damage => fire indicateDamage f
  | .ready time => fire indicateReady (f, time)
  | .failed => fire indicateFailure f

def observe (w : World Data) (id : Id) (signal : Signal) :
    Except String (World Data × String) :=
  if w.liveRecipient ⟨id, frameInterface, "", []⟩ then
    match w.data.frames.lookup id with
    | some f => (applySignal f signal).map fun (next, clause) =>
        (w.withData (w.data.putFrame id next), clause)
    | none => .error "screencopy.eventWithoutFrame"
  else .error "screencopy.eventWithoutFrame"

end Wayland.Screencopy
