import Wayland.Core
import Wayland.Wire.ImageCopyCapture

namespace Wayland.ImageCopyCapture

def manager := "ext_image_copy_capture_manager_v1"
def sessionIface := "ext_image_copy_capture_session_v1"
def frameIface := "ext_image_copy_capture_frame_v1"
def cursorIface := "ext_image_copy_capture_cursor_session_v1"
def sourceIface := "ext_image_capture_source_v1"
def outputManager := "ext_output_image_capture_source_manager_v1"
def toplevelManager := "ext_foreign_toplevel_image_capture_source_manager_v1"

def interfaces : List String :=
  [manager, sessionIface, frameIface, cursorIface, sourceIface, outputManager, toplevelManager]

inductive Source where
  | output (resource : Id)
  | toplevel (resource : Id)
  deriving Repr, BEq

def Source.object : Source → Id
  | .output id | .toplevel id => id

def Source.interface : Source → String
  | .output _ => "wl_output"
  | .toplevel _ => "ext_foreign_toplevel_handle_v1"

structure Batch where
  size : Option (Nat × Nat) := none
  shm : List Nat := []
  dmabuf : List Nat := []
  hasDevice : Bool := false
  deriving Repr

inductive Stage where
  | editable | capturing | ready | failed
  deriving Repr, BEq, DecidableEq

structure Session where
  source : Source
  cursor : Option Id := none
  paintCursors : Bool := false
  building : Batch := {}
  advertised : Option Batch := none
  stopped : Bool := false
  deriving Repr

structure Rectangle where
  x : Int
  y : Int
  width : Int
  height : Int
  deriving Repr

def Rectangle.validDamage (r : Rectangle) : Bool :=
  r.x ≥ 0 && r.y ≥ 0 && r.width > 0 && r.height > 0

structure Frame where
  session : Id
  stage : Stage := .editable
  attachment : Option Id := none
  knownSizeMismatch : Bool := false
  damage : List Rectangle := []
  transform : Option Nat := none
  resultDamage : List Rectangle := []
  time : Option (Nat × Nat × Nat) := none
  capturedHasBuffer : stage ≠ .editable → attachment.isSome = true := by simp
  deriving Repr

structure Cursor where
  source : Source
  pointer : Id
  session : Option Id := none
  inside : Bool := false
  position : Option (Int × Int) := none
  pendingHotspot : Option (Int × Int) := none
  hotspot : Option (Int × Int) := none
  deriving Repr

structure Data where
  sources : List (Id × Source) := []
  sessions : List (Id × Session) := []
  frames : List (Id × Frame) := []
  cursors : List (Id × Cursor) := []

abbrev CaptureWorld := World Data
abbrev CaptureDecision := Decision Data

def store (entries : List (Id × α)) (id : Id) (value : α) : List (Id × α) :=
  (id, value) :: entries.filter (·.1 != id)

def setSession (w : CaptureWorld) (id : Id) (s : Session) : CaptureWorld :=
  w.withData {w.data with sessions := store w.data.sessions id s}

def setFrame (w : CaptureWorld) (id : Id) (f : Frame) : CaptureWorld :=
  w.withData {w.data with frames := store w.data.frames id f}

def setCursor (w : CaptureWorld) (id : Id) (c : Cursor) : CaptureWorld :=
  w.withData {w.data with cursors := store w.data.cursors id c}

inductive Op where
  | source (newId : Id) (target : Source)
  | session (newId source : Id) (options : Nat)
  | cursor (newId source pointer : Id)
  | cursorSession (newId : Id)
  | frame (newId : Id)
  | attach (buffer : Id)
  | damage (rect : Rectangle)
  | capture
  deriving Repr

private def copyAnchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml", iface, element, quote⟩

private def sourceAnchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/ext-image-capture-source/ext-image-capture-source-v1.xml", iface, element, quote⟩

private def frameError (id : Id) (code : Wire.ext_image_copy_capture_frame_v1.Enum_error) : Fault :=
  ⟨id, frameIface, code.value.toNat⟩

private abbrev NewSource := CaptureWorld × Id × Source

private def insertSource (c : NewSource) : CaptureDecision :=
  .accept ((c.1.put c.2.1 (.foreign sourceIface)).withData
    {c.1.data with sources := store c.1.data.sources c.2.1 c.2.2})

def createOutputSource : Clause NewSource CaptureDecision where
  id := "ext_output_image_capture_source_manager_v1.create_source.output"
  xml := sourceAnchor outputManager "request/create_source" "Creates a source object for an output."
  phase := .effect
  guard := Guard.ofBool (fun c => c.2.2.interface == "wl_output")
  effect := insertSource

def createToplevelSource : Clause NewSource CaptureDecision where
  id := "ext_foreign_toplevel_image_capture_source_manager_v1.create_source.toplevel"
  xml := sourceAnchor toplevelManager "request/create_source" "Creates a source object for a foreign toplevel handle."
  phase := .effect
  guard := Guard.ofBool (fun c => c.2.2.interface == "ext_foreign_toplevel_handle_v1")
  effect := insertSource

def destroySource : Clause (CaptureWorld × Id) CaptureDecision where
  id := "ext_image_capture_source_v1.destroy.source"
  xml := sourceAnchor sourceIface "request/destroy" "Destroys the image capture source. This request may be sent at any time by the client."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData
    {c.1.data with sources := c.1.data.sources.filter (·.1 != c.2)})

def destroyCaptureManager : Clause (CaptureWorld × Id) CaptureDecision where
  id := "ext_image_copy_capture_manager_v1.destroy.manager"
  xml := copyAnchor manager "request/destroy" "Other objects created via this interface are unaffected."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

def destroyOutputManager : Clause (CaptureWorld × Id) CaptureDecision where
  id := "ext_output_image_capture_source_manager_v1.destroy.manager"
  xml := sourceAnchor outputManager "request/destroy" "objects created by the manager will remain valid after its destruction."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

def destroyToplevelManager : Clause (CaptureWorld × Id) CaptureDecision where
  id := "ext_foreign_toplevel_image_capture_source_manager_v1.destroy.manager"
  xml := sourceAnchor toplevelManager "request/destroy" "objects created by the manager will remain valid after its destruction."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

structure SessionContext where
  world : CaptureWorld
  receiver : Id
  newId : Id
  source : Source
  options : Nat

def invalidOptions : Clause SessionContext CaptureDecision where
  id := "ext_image_copy_capture_manager_v1.create_session.invalid_option"
  xml := copyAnchor manager "request/create_session"
    "If the options bitfield is invalid, the invalid_option protocol error is sent."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.options > 1)
  effect c := err c.receiver manager Wire.ext_image_copy_capture_manager_v1.Enum_error.invalid_option.value

def createSession : Clause SessionContext CaptureDecision where
  id := "ext_image_copy_capture_manager_v1.create_session.session"
  xml := copyAnchor manager "request/create_session" "Create a capturing session for an image capture source."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.options ≤ 1)
  effect c := .accept (setSession (c.world.put c.newId (.foreign sessionIface)) c.newId
    {source := c.source, paintCursors := c.options == 1})

def createCursor : Clause (CaptureWorld × Id × Source × Id) CaptureDecision where
  id := "ext_image_copy_capture_manager_v1.create_pointer_cursor_session.cursor"
  xml := copyAnchor manager "request/create_pointer_cursor_session"
    "Create a cursor capturing session for the pointer of an image capture source."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (setCursor (c.1.put c.2.1 (.foreign cursorIface)) c.2.1
    {source := c.2.2.1, pointer := c.2.2.2})

structure CursorContext where
  world : CaptureWorld
  receiver : Id
  newId : Id
  cursor : Cursor

def duplicateCursorSession : Clause CursorContext CaptureDecision where
  id := "ext_image_copy_capture_cursor_session_v1.get_capture_session.duplicate_session"
  xml := copyAnchor cursorIface "request/get_capture_session"
    "This request must not be sent more than once, or else the duplicate_session protocol error is raised."
  phase := .state
  guard := Guard.ofBool (fun c => c.cursor.session.isSome)
  effect c := err c.receiver cursorIface
    Wire.ext_image_copy_capture_cursor_session_v1.Enum_error.duplicate_session.value

def getCursorSession : Clause CursorContext CaptureDecision where
  id := "ext_image_copy_capture_cursor_session_v1.get_capture_session.session"
  xml := copyAnchor cursorIface "request/get_capture_session" "Gets the image copy capture session for this cursor session."
  phase := .effect
  guard := Guard.ofBool (fun c => c.cursor.session.isNone)
  effect c :=
    let w := setCursor c.world c.receiver {c.cursor with session := some c.newId}
    .accept (setSession (w.put c.newId (.foreign sessionIface)) c.newId
      {source := c.cursor.source, cursor := some c.receiver})

def destroyCursor : Clause (CaptureWorld × Id) CaptureDecision where
  id := "ext_image_copy_capture_cursor_session_v1.destroy.cursor"
  xml := copyAnchor cursorIface "request/destroy" "Destroys the session. This request can be sent at any time by the client."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData
    {c.1.data with cursors := c.1.data.cursors.filter (·.1 != c.2)})

structure FrameConstruction where
  world : CaptureWorld
  session : Id
  newId : Id
  stopped : Bool

def frameExists (d : Data) (session : Id) : Bool :=
  d.frames.any (fun (_, frame) => frame.session == session)

def duplicateFrame : Clause FrameConstruction CaptureDecision where
  id := "ext_image_copy_capture_session_v1.create_frame.duplicate_frame"
  xml := copyAnchor sessionIface "request/create_frame"
    "If a client sends a create_frame request before a previous frame object has been destroyed, the duplicate_frame protocol error is raised."
  phase := .state
  guard := Guard.ofBool (fun c => frameExists c.world.data c.session)
  effect c := err c.session sessionIface Wire.ext_image_copy_capture_session_v1.Enum_error.duplicate_frame.value

def createFrame : Clause FrameConstruction CaptureDecision where
  id := "ext_image_copy_capture_session_v1.create_frame.frame"
  xml := copyAnchor sessionIface "request/create_frame" "Create a capture frame for this session."
  phase := .effect
  guard := Guard.ofBool (fun c => !frameExists c.world.data c.session && !c.stopped)
  effect c := .accept (setFrame (c.world.put c.newId (.foreign frameIface)) c.newId
    {session := c.session})

def destroySession : Clause (CaptureWorld × Id) CaptureDecision where
  id := "ext_image_copy_capture_session_v1.destroy.keep_frames"
  xml := copyAnchor sessionIface "request/destroy"
    "This request doesn't affect ext_image_copy_capture_frame_v1 objects created by this object."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData
    {c.1.data with sessions := c.1.data.sessions.filter (·.1 != c.2)})

def destroyFrame : Clause (CaptureWorld × Id) CaptureDecision where
  id := "ext_image_copy_capture_frame_v1.destroy.frame"
  xml := copyAnchor frameIface "request/destroy" "This request can be sent at any time by the client."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData
    {c.1.data with frames := c.1.data.frames.filter (·.1 != c.2)})

structure FrameContext (Argument : Type) where
  world : CaptureWorld
  object : Id
  frame : Frame
  arg : Argument

def attachLate : Clause (FrameContext Id) Fault where
  id := "ext_image_copy_capture_frame_v1.attach_buffer.already_captured"
  xml := copyAnchor frameIface "request/attach_buffer"
    "This request must not be sent after capture, or else the already_captured protocol error is raised."
  phase := .state
  guard := Guard.ofDecidable (fun c => c.frame.stage ≠ .editable)
  effect c := frameError c.object .already_captured

def damageLate : Clause (FrameContext Rectangle) Fault where
  id := "ext_image_copy_capture_frame_v1.damage_buffer.already_captured"
  xml := copyAnchor frameIface "request/damage_buffer"
    "This request must not be sent after capture, or else the already_captured protocol error is raised."
  phase := .state
  guard := Guard.ofDecidable (fun c => c.frame.stage ≠ .editable)
  effect c := frameError c.object .already_captured

def captureLate : Clause (FrameContext Unit) Fault where
  id := "ext_image_copy_capture_frame_v1.capture.already_captured"
  xml := copyAnchor frameIface "request/capture"
    "This request may only be sent once, or else the already_captured protocol error is raised."
  phase := .state
  guard := Guard.ofDecidable (fun c => c.frame.stage ≠ .editable)
  effect c := frameError c.object .already_captured

def attachBuffer : Clause (FrameContext Id) CaptureDecision where
  id := "ext_image_copy_capture_frame_v1.attach_buffer.replace"
  xml := copyAnchor frameIface "request/attach_buffer" "The new buffer replaces any previously attached buffer."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.frame.stage = .editable)
  effect c := .accept (setFrame c.world c.object
    {c.frame with attachment := some c.arg, capturedHasBuffer := by simp})

def invalidDamage : Clause (FrameContext Rectangle) Fault where
  id := "ext_image_copy_capture_frame_v1.damage_buffer.invalid_buffer_damage"
  xml := copyAnchor frameIface "request/damage_buffer"
    "If x or y are strictly negative, or if width or height are negative or zero, the invalid_buffer_damage protocol error is raised."
  phase := .state
  guard := Guard.ofBool (fun c => !c.arg.validDamage)
  effect c := frameError c.object .invalid_buffer_damage

def addDamage : Clause (FrameContext Rectangle) CaptureDecision where
  id := "ext_image_copy_capture_frame_v1.damage_buffer.accumulate"
  xml := copyAnchor frameIface "request/damage_buffer"
    "This request may be sent multiple times to describe a region."
  phase := .effect
  guard := Guard.ofBool (fun c => c.frame.stage == .editable && c.arg.validDamage)
  effect c := .accept (setFrame c.world c.object {c.frame with damage := c.arg :: c.frame.damage})

def noBuffer : Clause (FrameContext Unit) Fault where
  id := "ext_image_copy_capture_frame_v1.capture.no_buffer"
  xml := copyAnchor frameIface "request/capture"
    "A buffer must be attached before this request is sent, or else the no_buffer protocol error is raised."
  phase := .state
  guard := Guard.ofBool (fun c => c.frame.attachment.isNone)
  effect c := frameError c.object .no_buffer

def mismatchedSize (c : FrameContext Unit) : Bool :=
  (do
    let buffer ← c.frame.attachment
    let actual ← c.world.bufferExtent buffer
    let session ← c.world.data.sessions.lookup c.frame.session
    let batch ← session.advertised
    let reported ← batch.size
    return actual != reported).getD false

def beginCapture : Clause (FrameContext Unit) CaptureDecision where
  id := "ext_image_copy_capture_frame_v1.capture.begin"
  xml := copyAnchor frameIface "request/capture" "Capture a frame."
  phase := .effect
  guard := Guard.ofBool (fun c => c.frame.stage == .editable && c.frame.attachment.isSome)
  effect c :=
    if attached : c.frame.attachment.isSome = true then
      .accept (setFrame c.world c.object
        {c.frame with
          stage := .capturing
          knownSizeMismatch := mismatchedSize c
          capturedHasBuffer := fun _ => attached})
    else badObject

private def choose {C : Type} (c : C) (clauses : List (Clause C CaptureDecision)) :
    CaptureDecision :=
  ((clauses.find? (·.test c)).map (Decision.ofClause · c)).getD badObject

private def targetExists (w : CaptureWorld) (target : Source) : Bool :=
  (w.get target.object).any (·.iface == target.interface)

def removedOutputTiming : Clause (CaptureWorld × Source) CaptureDecision where
  id := "ext_image_copy_capture_session_v1.stopped.output_removal_timing"
  xml := copyAnchor sessionIface "event/stopped"
    "This event indicates that the capture session has stopped and is no longer available."
  phase := .state
  guard := Guard.ofBool (fun (w, source) => match source with
    | .output id => w.outputRemoved id
    | .toplevel _ => false)
  effect _ := .gap {name := "imageCopyCapture.removedOutputTiming"}

private def removalGap (w : CaptureWorld) (source : Source) : Option CaptureDecision :=
  if removedOutputTiming.test (w, source) then
    some (Decision.ofClause removedOutputTiming (w, source))
  else none

def rules : Rules Data Op := fun s receiver object action => Id.run do
  let w := s.world
  match object, action with
  | .foreign "ext_output_image_capture_source_manager_v1", .protocol (.source newId (.output id)) =>
    if !w.fresh newId || !targetExists w (.output id) then return some badObject
    if let some gap := removalGap w (.output id) then return some gap
    return some (Decision.ofClause createOutputSource (w, newId, .output id))
  | .foreign "ext_foreign_toplevel_image_capture_source_manager_v1", .protocol (.source newId (.toplevel id)) =>
    if !w.fresh newId then return some badObject
    if !targetExists w (.toplevel id) then
      return some (.gap {name := "imageCopyCapture.unknownToplevel"})
    return some (Decision.ofClause createToplevelSource (w, newId, .toplevel id))
  | .foreign "ext_image_capture_source_v1", .core .destroy =>
    return some (Decision.ofClause destroySource (w, receiver))
  | .foreign "ext_image_copy_capture_manager_v1", .core .destroy =>
    return some (Decision.ofClause destroyCaptureManager (w, receiver))
  | .foreign "ext_output_image_capture_source_manager_v1", .core .destroy =>
    return some (Decision.ofClause destroyOutputManager (w, receiver))
  | .foreign "ext_foreign_toplevel_image_capture_source_manager_v1", .core .destroy =>
    return some (Decision.ofClause destroyToplevelManager (w, receiver))
  | .foreign "ext_image_copy_capture_manager_v1", .protocol (.session newId src options) =>
    let some source := w.data.sources.lookup src | return some badObject
    if !w.fresh newId then return some badObject
    if let some gap := removalGap w source then return some gap
    return some (choose {world := w, receiver, newId, source, options} [invalidOptions, createSession])
  | .foreign "ext_image_copy_capture_manager_v1", .protocol (.cursor newId src pointer) =>
    let some source := w.data.sources.lookup src | return some badObject
    if !w.fresh newId then return some badObject
    if let some gap := removalGap w source then return some gap
    if !(w.get pointer).any (·.iface == "wl_pointer") then
      return some (.gap {name := "imageCopyCapture.unknownPointer"})
    return some (Decision.ofClause createCursor (w, newId, source, pointer))
  | .foreign "ext_image_copy_capture_cursor_session_v1", .protocol (.cursorSession newId) =>
    let some cursor := w.data.cursors.lookup receiver | return some badObject
    if !w.fresh newId then return some badObject
    if let some gap := removalGap w cursor.source then return some gap
    return some (choose {world := w, receiver, newId, cursor} [duplicateCursorSession, getCursorSession])
  | .foreign "ext_image_copy_capture_cursor_session_v1", .core .destroy =>
    return some (Decision.ofClause destroyCursor (w, receiver))
  | .foreign "ext_image_copy_capture_session_v1", .protocol (.frame newId) =>
    let some session := w.data.sessions.lookup receiver | return some badObject
    if !w.fresh newId then return some badObject
    let c := {world := w, session := receiver, newId, stopped := session.stopped}
    if duplicateFrame.test c then return some (Decision.ofClause duplicateFrame c)
    if createFrame.test c then return some (Decision.ofClause createFrame c)
    return some (.gap {name := "imageCopyCapture.frameAfterStop"})
  | .foreign "ext_image_copy_capture_session_v1", .core .destroy =>
    return some (Decision.ofClause destroySession (w, receiver))
  | .foreign "ext_image_copy_capture_frame_v1", .core .destroy =>
    return some (Decision.ofClause destroyFrame (w, receiver))
  | .foreign "ext_image_copy_capture_frame_v1", .protocol (.attach buffer) =>
    let some frame := w.data.frames.lookup receiver | return some badObject
    let c := {world := w, object := receiver, frame, arg := buffer}
    return resolveClauseFaults "imageCopyCapture.attachOverlap" [attachLate] .state c
      |>.or (some (Decision.ofClause attachBuffer c))
  | .foreign "ext_image_copy_capture_frame_v1", .protocol (.damage rect) =>
    let some frame := w.data.frames.lookup receiver | return some badObject
    let c := {world := w, object := receiver, frame, arg := rect}
    return resolveClauseFaults "imageCopyCapture.damagePrecedence" [damageLate, invalidDamage] .state c
      |>.or (some (Decision.ofClause addDamage c))
  | .foreign "ext_image_copy_capture_frame_v1", .protocol .capture =>
    let some frame := w.data.frames.lookup receiver | return some badObject
    let c := {world := w, object := receiver, frame, arg := ()}
    return resolveClauseFaults "imageCopyCapture.capturePrecedence" [captureLate, noBuffer] .state c
      |>.or (some (Decision.ofClause beginCapture c))
  | _, _ => return none

inductive SessionEvent where
  | size (width height : Nat)
  | shm (format : Nat)
  | dmabuf (format : Nat)
  | device | done | stopped

inductive FrameEvent where
  | transform (value : Nat)
  | damage (rect : Rectangle)
  | time (secondsHi secondsLo nanos : Nat)
  | ready
  | failed (reason : Nat)

inductive CursorEvent where
  | enter | leave
  | position (x y : Int)
  | hotspot (x y : Int)

abbrev Observed (α : Type) := Except String (α × String)

private def applyObserved (c : C) (clause : Clause C α) : Observed α :=
  if clause.test c then .ok (clause.effect c, clause.id)
  else .error clause.id

def bufferSize : Clause (Session × Nat × Nat) Session where
  id := "ext_image_copy_capture_session_v1.buffer_size.one_in_batch"
  xml := copyAnchor sessionIface "description"
    "zero or one dmabuf_device event, and exactly one buffer_size event."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.1.stopped && c.1.building.size.isNone)
  effect c := {c.1 with building := {c.1.building with size := some (c.2.1, c.2.2)}}

def shmFormat : Clause (Session × Nat) Session where
  id := "ext_image_copy_capture_session_v1.shm_format.advertise"
  xml := copyAnchor sessionIface "event/shm_format"
    "Provides the format that must be used for shared-memory buffers."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.1.stopped)
  effect c := {c.1 with building := {c.1.building with shm := c.2 :: c.1.building.shm}}

def dmaFormat : Clause (Session × Nat) Session where
  id := "ext_image_copy_capture_session_v1.dmabuf_format.advertise"
  xml := copyAnchor sessionIface "event/dmabuf_format" "Provides the format that must be used for dma-buf buffers."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.1.stopped)
  effect c := {c.1 with building := {c.1.building with dmabuf := c.2 :: c.1.building.dmabuf}}

def dmaDevice : Clause Session Session where
  id := "ext_image_copy_capture_session_v1.dmabuf_device.at_most_one"
  xml := copyAnchor sessionIface "description"
    "zero or one dmabuf_device event, and exactly one buffer_size event."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.stopped && !c.building.hasDevice)
  effect c := {c with building := {c.building with hasDevice := true}}

def doneBatch : Clause Session Session where
  id := "ext_image_copy_capture_session_v1.done.complete_batch"
  xml := copyAnchor sessionIface "event/done"
    "The compositor must always end a batch of buffer constraint events with this event, regardless of whether it sends the initial constraints or an update."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.stopped && c.building.size.isSome)
  effect c := {c with building := {}, advertised := some c.building}

def stopSession : Clause Session Session where
  id := "ext_image_copy_capture_session_v1.stopped.unavailable"
  xml := copyAnchor sessionIface "event/stopped"
    "This event indicates that the capture session has stopped and is no longer available."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.stopped)
  effect c := {c with stopped := true}

def observeSession (s : Session) : SessionEvent → Observed Session
  | .size w h => applyObserved (s, w, h) bufferSize
  | .shm format => applyObserved (s, format) shmFormat
  | .dmabuf format => applyObserved (s, format) dmaFormat
  | .device => applyObserved s dmaDevice
  | .done => applyObserved s doneBatch
  | .stopped => applyObserved s stopSession

def frameTransform : Clause (Frame × Nat) Frame where
  id := "ext_image_copy_capture_frame_v1.transform.before_ready"
  xml := copyAnchor frameIface "event/transform"
    "This event is sent before the ready event and holds the transform that the compositor has applied to the buffer contents."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.stage == .capturing && c.2 ≤ 7)
  effect c := {c.1 with transform := some c.2}

def frameDamage : Clause (Frame × Rectangle) Frame where
  id := "ext_image_copy_capture_frame_v1.damage.before_ready"
  xml := copyAnchor frameIface "event/damage"
    "This event is sent before the ready event. It may be generated multiple times to describe a region."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.1.stage = .capturing)
  effect c := {c.1 with resultDamage := c.2 :: c.1.resultDamage}

def frameTime : Clause (Frame × Nat × Nat × Nat) Frame where
  id := "ext_image_copy_capture_frame_v1.presentation_time.before_ready"
  xml := copyAnchor frameIface "event/presentation_time"
    "Hence, for valid timestamps tv_nsec must be in [0, 999999999]."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.stage == .capturing && c.2.2.2 < 1000000000)
  effect c := {c.1 with time := some c.2}

def frameReady : Clause Frame Frame where
  id := "ext_image_copy_capture_frame_v1.ready.after_metadata"
  xml := copyAnchor frameIface "description"
    "If the capture is successful, the compositor must send the frame metadata (transform, damage, presentation_time in any order) followed by the ready event."
  phase := .effect
  guard := Guard.ofBool (fun c => decide (c.stage = .capturing) && c.transform.isSome &&
    c.time.isSome && !c.knownSizeMismatch)
  effect c :=
    if live : c.stage = .capturing then
      {c with stage := .ready, capturedHasBuffer := fun _ =>
        c.capturedHasBuffer (by simp [live])}
    else c

def frameFailed : Clause (Frame × Nat) Frame where
  id := "ext_image_copy_capture_frame_v1.failed.terminal"
  xml := copyAnchor frameIface "description" "If the capture fails, the compositor must send the failed event."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.stage == .capturing && c.2 ≤ 2)
  effect c :=
    if live : c.1.stage = .capturing then
      {c.1 with stage := .failed, capturedHasBuffer := fun _ =>
        c.1.capturedHasBuffer (by simp [live])}
    else c.1

def observeFrame (frame : Frame) : FrameEvent → Observed Frame
  | .transform v => applyObserved (frame, v) frameTransform
  | .damage r => applyObserved (frame, r) frameDamage
  | .time hi lo ns => applyObserved (frame, hi, lo, ns) frameTime
  | .ready => applyObserved frame frameReady
  | .failed reason => applyObserved (frame, reason) frameFailed

def cursorEnter : Clause Cursor Cursor where
  id := "ext_image_copy_capture_cursor_session_v1.enter.crossing"
  xml := copyAnchor cursorIface "event/enter"
    "It shall be generated before the \"position\" and \"hotspot\" events when and only when a cursor enters the area."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.inside)
  effect c := {c with inside := true}

def cursorLeave : Clause Cursor Cursor where
  id := "ext_image_copy_capture_cursor_session_v1.leave.crossing"
  xml := copyAnchor cursorIface "event/leave" "Sent when a cursor leaves the captured area."
  phase := .effect
  guard := Guard.ofBool (fun c => c.inside)
  effect c := {c with inside := false, position := none}

def cursorPosition : Clause (Cursor × Int × Int) Cursor where
  id := "ext_image_copy_capture_cursor_session_v1.position.inside"
  xml := copyAnchor cursorIface "event/position"
    "Cursors outside the image capture source do not get captured and no event will be generated for them."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.inside)
  effect c := {c.1 with position := some c.2}

def cursorHotspot : Clause (Cursor × Int × Int) Cursor where
  id := "ext_image_copy_capture_cursor_session_v1.hotspot.defer"
  xml := copyAnchor cursorIface "event/hotspot"
    "the hotspot becomes effective when the next ext_image_copy_capture_frame_v1.ready event is received."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.inside)
  effect c := {c.1 with pendingHotspot := some c.2}

def observeCursor (cursor : Cursor) : CursorEvent → Observed Cursor
  | .enter => applyObserved cursor cursorEnter
  | .leave => applyObserved cursor cursorLeave
  | .position x y => applyObserved (cursor, x, y) cursorPosition
  | .hotspot x y => applyObserved (cursor, x, y) cursorHotspot

def advanceHotspot (w : CaptureWorld) (sessionId : Id) : CaptureWorld :=
  let current := w.data.cursors.find? (fun (_, c) => c.session == some sessionId)
  match current with
  | some (id, c) =>
    setCursor w id {c with hotspot := c.pendingHotspot.or c.hotspot, pendingHotspot := none}
  | none => w

end Wayland.ImageCopyCapture
