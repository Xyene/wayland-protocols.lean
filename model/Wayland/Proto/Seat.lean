import Wayland.Core
import Wayland.Wire.Seat

namespace Wayland.Seat

open Wire

def seatInterface := "wl_seat"
def cursorRole := "wl_pointer.cursor"

def anchor (iface path quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", iface, path, quote⟩

def interface : InputKind → String
  | .pointer => "wl_pointer"
  | .keyboard => "wl_keyboard"
  | .touch => "wl_touch"

def capability : InputKind → Nat
  | .pointer => wl_seat.Enum_capability.pointer.value.toNat
  | .keyboard => wl_seat.Enum_capability.keyboard.value.toNat
  | .touch => wl_seat.Enum_capability.touch.value.toNat

structure SeatObject where
  key : Id
  version : Nat
  announcedName : Option String := none
  removed : Bool := false

structure Capabilities where
  current : Option Nat
  history : Nat

structure Focus where
  active : Option Id := none
  deriving Repr, DecidableEq

inductive FocusEvent where
  | enter (surface : Id)
  | leave (surface : Id)
  deriving Repr, DecidableEq

def Focus.advance (f : Focus) : FocusEvent → Option Focus
  -- wl_keyboard.enter: “must not send this event if the wl_keyboard already had an active
  -- surface”; wl_pointer.leave: “sent before the enter notification for the new focus.”
  | .enter surface => if f.active.isNone then some ⟨some surface⟩ else none
  -- wl_keyboard.leave: “must not send this event if the active surface ... was not equal
  -- to the surface argument”; wl_pointer.leave: “no longer focused on a certain surface.”
  | .leave surface => if f.active == some surface then some {} else none

structure PointerFrame where
  source : Bool := false
  axes : List Nat := []
  discrete : List Nat := []
  relative : List Nat := []
  enterOrMotion : Bool := false
  warp : Bool := false

structure Stream where
  seat : Id
  kind : InputKind
  version : Nat
  inactive : Bool := false
  focus : Focus := {}
  repeatRate : Option Int := none
  -- The trace provides the byte count of enter.keys. Its identities are unknown if nonempty.
  keys : List (Nat × Bool) := []
  keysComplete : Bool := true
  points : List (Int × Id) := []
  touchFrameOpen : Bool := false
  pointerFrame : PointerFrame := {}

structure Cursor where
  surface : Id
  hotspotX : Int
  hotspotY : Int

structure Data where
  seats : List (Id × SeatObject) := []
  capabilities : List (Id × Capabilities) := []
  streams : List (Id × Stream) := []
  latestPointerEnters : List (Id × Serial) := []
  cursors : List (Id × Cursor) := []
  offset : List (Id × (Int × Int)) := []

abbrev SeatState := State Data

def remove [BEq α] (xs : List (α × β)) (id : α) : List (α × β) :=
  xs.filter (·.1 != id)

def put [BEq α] (xs : List (α × β)) (id : α) (value : β) : List (α × β) :=
  (id, value) :: remove xs id

def Capabilities.has (mask : Nat) (kind : InputKind) : Bool :=
  (mask &&& capability kind) != 0

def Data.hasCapability (d : Data) (seat : Id) (kind : InputKind) : Bool :=
  ((d.capabilities.lookup seat).bind (·.current)).all fun mask => Capabilities.has mask kind

def Data.observedCapability (d : Data) (seat : Id) (kind : InputKind) : Bool :=
  (d.capabilities.lookup seat).any fun caps => Capabilities.has caps.history kind

def Data.rememberCapability (d : Data) (seat : Id) (kind : InputKind) : Data :=
  let caps := (d.capabilities.lookup seat).getD ⟨none, 0⟩
  {d with capabilities := put d.capabilities seat {caps with history := caps.history ||| capability kind}}

def Stream.deactivate (stream : Stream) : Stream :=
  {stream with
    inactive := true
    focus := {}
    keys := []
    keysComplete := true
    points := []
    touchFrameOpen := false
    pointerFrame := {}}

def Data.setCapabilities (d : Data) (seat : Id) (mask : Nat) : Data :=
  let history := mask ||| (d.capabilities.lookup seat).elim 0 (·.history)
  let streams := d.streams.map fun entry =>
    if entry.2.seat == seat && !Capabilities.has mask entry.2.kind then
      (entry.1, entry.2.deactivate)
    else entry
  let cursors := if Capabilities.has mask .pointer then d.cursors else remove d.cursors seat
  {d with capabilities := put d.capabilities seat ⟨some mask, history⟩, streams, cursors}

def Stream.maySend (d : Data) (stream : Stream) : Bool :=
  d.hasCapability stream.seat stream.kind && (!stream.inactive || stream.version <= 4)

def Data.putStream (d : Data) (id : Id) (stream : Stream) : Data :=
  {d with streams := put d.streams id stream}

inductive Op where
  | getPointer (child : Id) (priorCapability : Bool)
  | getKeyboard (child : Id) (priorCapability : Bool)
  | getTouch (child : Id) (priorCapability : Bool)
  | release
  | setCursor (serial : Serial) (surface : Option Id) (x y : Int)
  deriving Repr

structure DeviceConstruction where
  world : World Data
  object : Id
  seat : SeatObject
  child : Id
  kind : InputKind
  priorCapability : Bool

def DeviceConstruction.available (c : DeviceConstruction) : Bool :=
  c.priorCapability || c.world.data.observedCapability c.seat.key c.kind

private def createDevice (c : DeviceConstruction) : Decision Data :=
  let w := c.world
  let stream : Stream := {
    seat := c.seat.key
    kind := c.kind
    version := c.seat.version
    inactive := !w.data.hasCapability c.seat.key c.kind}
  let d := if c.priorCapability then w.data.rememberCapability c.seat.key c.kind else w.data
  .accept ((w.put c.child (.foreign (interface c.kind))).withData (d.putStream c.child stream))

private def missingCapability (c : DeviceConstruction) : Decision Data :=
  err c.object seatInterface wl_seat.Enum_error.missing_capability.value

def missingPointerClause : Clause DeviceConstruction (Decision Data) where
  id := "wl_seat.get_pointer.missing_capability"
  xml := anchor seatInterface "request/get_pointer/description"
    "It is a protocol violation to issue this request on a seat that has never had the pointer capability. The missing_capability error will be sent in this case."
  phase := .state
  guard := Guard.ofBool (fun c => !c.available)
  effect := missingCapability

def createPointerClause : Clause DeviceConstruction (Decision Data) where
  id := "wl_seat.get_pointer.initialize"
  xml := anchor seatInterface "request/get_pointer/description"
    "The ID provided will be initialized to the wl_pointer interface for this seat."
  phase := .effect
  guard := Guard.ofBool DeviceConstruction.available
  effect := createDevice

def missingKeyboardClause : Clause DeviceConstruction (Decision Data) where
  id := "wl_seat.get_keyboard.missing_capability"
  xml := anchor seatInterface "request/get_keyboard/description"
    "It is a protocol violation to issue this request on a seat that has never had the keyboard capability. The missing_capability error will be sent in this case."
  phase := .state
  guard := Guard.ofBool (fun c => !c.available)
  effect := missingCapability

def createKeyboardClause : Clause DeviceConstruction (Decision Data) where
  id := "wl_seat.get_keyboard.initialize"
  xml := anchor seatInterface "request/get_keyboard/description"
    "The ID provided will be initialized to the wl_keyboard interface for this seat."
  phase := .effect
  guard := Guard.ofBool DeviceConstruction.available
  effect := createDevice

def missingTouchClause : Clause DeviceConstruction (Decision Data) where
  id := "wl_seat.get_touch.missing_capability"
  xml := anchor seatInterface "request/get_touch/description"
    "It is a protocol violation to issue this request on a seat that has never had the touch capability. The missing_capability error will be sent in this case."
  phase := .state
  guard := Guard.ofBool (fun c => !c.available)
  effect := missingCapability

def createTouchClause : Clause DeviceConstruction (Decision Data) where
  id := "wl_seat.get_touch.initialize"
  xml := anchor seatInterface "request/get_touch/description"
    "The ID provided will be initialized to the wl_touch interface for this seat."
  phase := .effect
  guard := Guard.ofBool DeviceConstruction.available
  effect := createDevice

def removedSeatClause : Clause DeviceConstruction (Decision Data) where
  id := "wl_seat.get_device.removed_global"
  xml := anchor "wl_registry" "event/global_remove/description"
    "The object remains valid and requests to the object will be ignored until the client destroys it, to avoid races between the global going away and a client sending a request to it."
  phase := .receiver
  guard := Guard.ofBool (fun c => c.seat.removed)
  effect _ := .gap {name := "seat.ignoredConstructorAfterRemoval"}

def getDevice (c : DeviceConstruction) : Decision Data :=
  if removedSeatClause.test c then Decision.ofClause removedSeatClause c
  else if !c.world.fresh c.child then badObject
  else
    let (missing, create) := match c.kind with
      | .pointer => (missingPointerClause, createPointerClause)
      | .keyboard => (missingKeyboardClause, createKeyboardClause)
      | .touch => (missingTouchClause, createTouchClause)
    if missing.test c then Decision.ofClause missing c
    else Decision.ofClause create c

def Cursor.applyOffset (c : Cursor) (x y : Int) : Cursor :=
  {c with hotspotX := c.hotspotX - x, hotspotY := c.hotspotY - y}

def Data.surfaceOffset (d : Data) (surface : Id) (x y : Int) : Data :=
  {d with offset := put d.offset surface (x, y)}

def Data.surfaceCommit (d : Data) (surface : Id) : Data :=
  match d.offset.lookup surface with
  | none => d
  | some (x, y) =>
    let cursors := d.cursors.map fun (seat, c) =>
      (seat, if c.surface == surface then c.applyOffset x y else c)
    {d with cursors, offset := remove d.offset surface}

def Data.surfaceDestroyed (d : Data) (surface : Id) : Data :=
  -- Keep logical focus so a later leave must still match its enter.
  -- The shared active focus query discards destroyed or unmapped surfaces.
  {d with cursors := d.cursors.filter (·.2.surface != surface), offset := remove d.offset surface}

def Data.usesCursor (d : Data) (id : Id) : Bool :=
  d.cursors.any (fun (_, cursor) => cursor.surface == id)

def updateCursorMapping (w : World Data) (id : Id) (mapped : Bool) : World Data :=
  match w.surface id with
  | some surface => w.put id (.surface {surface with mapped := mapped && surface.buffer})
  | none => w

def applyCursorMappings (w : World Data) (d : Data) : World Data :=
  let unmapped := w.data.cursors.foldl (fun world (_, cursor) =>
    if d.usesCursor cursor.surface then world else updateCursorMapping world cursor.surface false) w
  d.cursors.foldl (fun world (_, cursor) => updateCursorMapping world cursor.surface true)
    (unmapped.withData d)

structure SetCursor where
  state : SeatState
  object : Id
  stream : Stream
  serial : Serial
  surface : Option Id
  x : Int
  y : Int

def SetCursor.conflict (c : SetCursor) : Bool :=
  c.surface.any (fun sid => c.state.roleConflicts sid cursorRole)

-- xdg_wm_base.get_xdg_surface: the surface "may only be assigned a role
-- extending xdg_surface". This is not "another role", so it is no role error.
def SetCursor.reserved (c : SetCursor) : Bool :=
  c.surface.any fun sid => ((c.state.world.surface sid).bind (·.roleReservation)).any
    (!·.allowed.contains cursorRole)

def SetCursor.validSerial (c : SetCursor) : Bool :=
  c.state.world.data.latestPointerEnters.lookup c.stream.seat == some c.serial

def cursorRoleClause : Clause SetCursor (Decision Data) where
  id := "wl_pointer.set_cursor.role"
  xml := anchor "wl_pointer" "request/set_cursor/description"
    "If the surface already has another role, it raises a protocol error."
  phase := .state
  guard := Guard.ofBool SetCursor.conflict
  effect c := err c.object (interface .pointer) wl_pointer.Enum_error.role.value

def cursorSerialClause : Clause SetCursor (Decision Data) where
  id := "wl_pointer.set_cursor.ignore_serial"
  xml := anchor "wl_pointer" "request/set_cursor/description"
    "The serial parameter must match the latest wl_pointer.enter serial number sent to the client. Otherwise the request will be ignored."
  phase := .state
  guard := Guard.ofBool (fun c => !c.validSerial)
  effect c := .accept c.state.world

private def cursorEffect (c : SetCursor) : Decision Data :=
  let w := c.state.world
  -- Several proxies can denote the same seat. Use any surviving logical
  -- pointer focus in this connection, with a live surface incarnation.
  let focus := w.data.streams.any fun (_, stream) =>
    stream.seat == c.stream.seat && stream.kind == .pointer &&
      stream.focus.active.any (fun sid => (w.surface sid).isSome)
  let current := (w.data.cursors.lookup c.stream.seat).map (·.surface)
  let d := if focus || (c.surface.isSome && c.surface == current) then
    let cursors := match c.surface with
      | none => remove w.data.cursors c.stream.seat
      | some sid => put w.data.cursors c.stream.seat ⟨sid, c.x, c.y⟩
    {w.data with cursors}
  else w.data
  .accept (applyCursorMappings w d) [] (c.surface.map (·, cursorRole))

def cursorAssignClause : Clause SetCursor (Decision Data) where
  id := "wl_pointer.set_cursor.assign"
  xml := anchor "wl_pointer" "request/set_cursor/description"
    "This request gives the surface the role of a cursor."
  phase := .effect
  guard := Guard.ofBool (fun c => c.validSerial && !c.conflict)
  effect := cursorEffect

def setCursor (c : SetCursor) : Decision Data :=
  if c.surface.any (fun sid => (c.state.world.surface sid).isNone) then badObject
  else
    match (Clause.active [cursorRoleClause, cursorSerialClause] .state [] c) with
    | [] => Decision.ofClause cursorAssignClause c
    | [rule] =>
      -- A stale serial on a surface reserved for xdg roles meets the same
      -- open precedence as a stale serial on a surface with another role.
      if rule.id == cursorSerialClause.id && c.reserved then
        (.gap {name := "seat.cursorRoleAndSerial"} : Decision Data).withClauses [rule.id]
      else Decision.ofClause rule c
    | rules => (.gap {name := "seat.cursorRoleAndSerial"} : Decision Data).withClauses (rules.map (·.id))

structure SeatBinding where
  world : World Data
  object : Id
  key : Id
  version : Nat

def bindSeatClause : Clause SeatBinding (Decision Data) where
  id := "wl_registry.bind.seat"
  xml := anchor "wl_registry" "request/bind/description"
    "Binds a new, client-created object to the server using the specified name as the identifier."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    .accept ((c.world.put c.object (.seat c.key)).withData
      {c.world.data with seats := put c.world.data.seats c.object {key := c.key, version := c.version}})

structure Release where
  world : World Data
  object : Id
  version : Nat

def releaseSeatClause : Clause Release (Decision Data) where
  id := "wl_seat.release.destroy"
  xml := anchor "wl_seat" "request/release"
    "<request name=\"release\" type=\"destructor\" since=\"5\">"
  phase := .effect
  guard := Guard.ofDecidable (fun c => 5 ≤ c.version)
  effect c := .accept ((c.world.kill c.object).withData
    {c.world.data with seats := remove c.world.data.seats c.object})

private def releaseStream (c : Release) : Decision Data :=
  .accept ((c.world.kill c.object).withData
    {c.world.data with streams := remove c.world.data.streams c.object})

def releasePointerClause : Clause Release (Decision Data) where
  id := "wl_pointer.release.destroy"
  xml := anchor "wl_pointer" "request/release"
    "<request name=\"release\" type=\"destructor\" since=\"3\">"
  phase := .effect
  guard := Guard.ofDecidable (fun c => 3 ≤ c.version)
  effect := releaseStream

def releaseKeyboardClause : Clause Release (Decision Data) where
  id := "wl_keyboard.release.destroy"
  xml := anchor "wl_keyboard" "request/release"
    "<request name=\"release\" type=\"destructor\" since=\"3\">"
  phase := .effect
  guard := Guard.ofDecidable (fun c => 3 ≤ c.version)
  effect := releaseStream

def releaseTouchClause : Clause Release (Decision Data) where
  id := "wl_touch.release.destroy"
  xml := anchor "wl_touch" "request/release"
    "<request name=\"release\" type=\"destructor\" since=\"3\">"
  phase := .effect
  guard := Guard.ofDecidable (fun c => 3 ≤ c.version)
  effect := releaseStream

private def releaseWith (clause : Clause Release (Decision Data)) (c : Release) : Decision Data :=
  if clause.test c then Decision.ofClause clause c else badMethod

def rules : Rules Data Op := fun s id object action => Id.run do
  let w := s.world
  match object, action with
  | .seat key, .core (.bind _ version) =>
    return some (Decision.ofClause bindSeatClause ⟨w, id, key, version⟩)
  | .seat _, .protocol op =>
    let some seat := w.data.seats.lookup id | return some badObject
    return some (match op with
      | .getPointer child prior => getDevice ⟨w, id, seat, child, .pointer, prior⟩
      | .getKeyboard child prior => getDevice ⟨w, id, seat, child, .keyboard, prior⟩
      | .getTouch child prior => getDevice ⟨w, id, seat, child, .touch, prior⟩
      | .release => releaseWith releaseSeatClause ⟨w, id, seat.version⟩
      | .setCursor .. => badMethod)
  | .foreign iface, .protocol op =>
    let some stream := w.data.streams.lookup id | return some badObject
    if iface != interface stream.kind then return some badMethod
    return some (match op with
      | .release =>
        releaseWith (match stream.kind with
          | .pointer => releasePointerClause
          | .keyboard => releaseKeyboardClause
          | .touch => releaseTouchClause) ⟨w, id, stream.version⟩
      | .setCursor serial surface x y =>
        if stream.kind == .pointer then setCursor ⟨s, id, stream, serial, surface, x, y⟩ else badMethod
      | _ => badMethod)
  | _, _ => return none

inductive Signal where
  | focus (event : FocusEvent) (serial : Serial) (hasKeys : Bool := false)
  | pointerMotion | pointerWarp | pointerFrame
  | pointerSource | pointerDiscrete (axis : Nat) | pointerRelative (axis : Nat)
  | pointerAxis (axis : Nat) | pointerValue120 (value : Int)
  | key (key state : Nat) | repeatInfo (rate delay : Int)
  | touchDown (id : Int) (surface : Id) | touchUp (id : Int)
  | touchMotion (id : Int) | touchShape (id : Int) | touchOrientation (id : Int)
  | touchFrame | touchCancel
  | passive

def Data.observeGlobalRemoval (d : Data) (key : Id) : Data :=
  {d with seats := d.seats.map fun (id, seat) =>
    (id, if seat.key == key then {seat with removed := true} else seat)}

abbrev Observation := StateT (List String) (Except String)

def applyEventClause (clause : Clause Context Effect) (context : Context) : Observation Effect := do
  if !clause.test context then throw clause.id
  modify (clause.id :: ·)
  return clause.effect context

structure FocusObservation where
  stream : Stream
  event : FocusEvent
  hasKeys : Bool

private def focusEffect (c : FocusObservation) : Stream :=
  let stream := c.stream
  let focus := (stream.focus.advance c.event).getD stream.focus
  match c.event with
  | .enter _ =>
    {stream with
      focus
      keys := []
      keysComplete := !c.hasKeys
      pointerFrame := if stream.kind == .pointer && stream.version >= 5 then
        {stream.pointerFrame with enterOrMotion := true} else stream.pointerFrame}
  | .leave _ => {stream with focus, keys := [], keysComplete := true}

private def focusGuard : Guard FocusObservation :=
  Guard.ofBool (fun c => (c.stream.focus.advance c.event).isSome)

def pointerEnterClause : Clause FocusObservation Stream where
  id := "wl_pointer.enter.assign_focus"
  xml := anchor "wl_pointer" "event/enter/description"
    "Notification that this seat's pointer is focused on a certain surface."
  phase := .state
  guard := focusGuard
  effect := focusEffect

def pointerLeaveClause : Clause FocusObservation Stream where
  id := "wl_pointer.leave.clear_focus"
  xml := anchor "wl_pointer" "event/leave/description"
    "The leave notification is sent before the enter notification for the new focus."
  phase := .state
  guard := focusGuard
  effect := focusEffect

def keyboardEnterClause : Clause FocusObservation Stream where
  id := "wl_keyboard.enter.assign_focus"
  xml := anchor "wl_keyboard" "event/enter/description"
    "The compositor must not send this event if the wl_keyboard already had an active surface immediately before this event."
  phase := .state
  guard := focusGuard
  effect := focusEffect

def keyboardLeaveClause : Clause FocusObservation Stream where
  id := "wl_keyboard.leave.clear_focus"
  xml := anchor "wl_keyboard" "event/leave/description"
    "The compositor must not send this event if the active surface of the wl_keyboard was not equal to the surface argument immediately before this event."
  phase := .state
  guard := focusGuard
  effect := focusEffect

def noWarpClause : Clause Stream Unit where
  id := "wl_pointer.warp.exclude_enter_or_motion"
  xml := anchor "wl_pointer" "event/warp/description"
    "This event must not occur in the same wl_pointer.frame as a wl_pointer.enter or wl_pointer.motion event."
  phase := .state
  guard := Guard.ofBool (fun stream => !stream.pointerFrame.warp)
  effect _ := ()

def pointerWarpClause : Clause Stream Stream where
  id := "wl_pointer.warp.mark_frame"
  xml := anchor "wl_pointer" "event/warp/description"
    "This event must not occur in the same wl_pointer.frame as a wl_pointer.enter or wl_pointer.motion event."
  phase := .state
  guard := Guard.ofBool (fun stream => !stream.pointerFrame.enterOrMotion)
  effect stream := {stream with pointerFrame := {stream.pointerFrame with warp := true}}

def pointerFrameClause : Clause Stream Stream where
  id := "wl_pointer.frame.close_axes"
  xml := anchor "wl_pointer" "event/axis_relative_direction/description"
    "The protocol guarantees that each axis_relative_direction event is always followed by exactly one axis event with the same axis number within the same wl_pointer.frame."
  phase := .state
  guard := Guard.ofBool (fun stream => stream.pointerFrame.discrete.isEmpty && stream.pointerFrame.relative.isEmpty)
  effect stream := {stream with pointerFrame := {}}

def pointerSourceClause : Clause Stream Stream where
  id := "wl_pointer.axis_source.one_per_frame"
  xml := anchor "wl_pointer" "event/axis_source/description"
    "Only one wl_pointer.axis_source event is permitted per frame."
  phase := .state
  guard := Guard.ofBool (fun stream => !stream.pointerFrame.source)
  effect stream := {stream with pointerFrame := {stream.pointerFrame with source := true}}

structure PointerAxis where
  stream : Stream
  axis : Nat

def pointerDiscreteClause : Clause PointerAxis Stream where
  id := "wl_pointer.axis_discrete.one_per_axis"
  xml := anchor "wl_pointer" "event/axis_discrete/description"
    "A wl_pointer.frame must not contain more than one axis_discrete event per axis type."
  phase := .state
  guard := Guard.ofBool (fun c => !c.stream.pointerFrame.axes.contains c.axis)
  effect c :=
    let frame := c.stream.pointerFrame
    {c.stream with pointerFrame := {frame with axes := c.axis :: frame.axes, discrete := c.axis :: frame.discrete}}

def pointerRelativeClause : Clause PointerAxis Stream where
  id := "wl_pointer.axis_relative_direction.expect_axis"
  xml := anchor "wl_pointer" "event/axis_relative_direction/description"
    "This event does not occur on its own, it is coupled with a wl_pointer.axis event that represents this axis value."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let frame := c.stream.pointerFrame
    {c.stream with pointerFrame := {frame with relative := c.axis :: frame.relative}}

def pointerAxisClause : Clause PointerAxis Stream where
  id := "wl_pointer.axis.satisfy_pairing"
  xml := anchor "wl_pointer" "event/axis_relative_direction/description"
    "The axis number is identical to the axis number in the associated axis event."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let frame := c.stream.pointerFrame
    {c.stream with pointerFrame := {frame with
      discrete := frame.discrete.filter (· != c.axis)
      relative := frame.relative.filter (· != c.axis)}}

def pointerValueClause : Clause (Stream × Int) Stream where
  id := "wl_pointer.axis_value120.nonzero"
  xml := anchor "wl_pointer" "event/axis_value120/description"
    "The value120 must not be zero."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2 ≠ 0)
  effect := Prod.fst

structure KeyboardRepeat where
  stream : Stream
  rate : Int
  delay : Int

def keyboardRepeatClause : Clause KeyboardRepeat Stream where
  id := "wl_keyboard.repeat_info.nonnegative"
  xml := anchor "wl_keyboard" "event/repeat_info/description"
    "Negative values for either rate or delay are illegal."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => 0 ≤ c.rate ∧ 0 ≤ c.delay)
  effect c := {c.stream with repeatRate := some c.rate}

structure KeyboardKey where
  stream : Stream
  key : Nat

def KeyboardKey.down (c : KeyboardKey) : Option Bool :=
  (c.stream.keys.lookup c.key).or (if c.stream.keysComplete then some false else none)

def keyboardFocusClause : Clause KeyboardKey Unit where
  id := "wl_keyboard.key.require_focus"
  xml := anchor "wl_keyboard" "event/key/description"
    "The compositor must not send this event if the wl_keyboard did not have an active surface immediately before this event."
  phase := .state
  guard := Guard.ofBool (fun c => c.stream.focus.active.isSome)
  effect _ := ()

private def keyChangeText :=
  "The compositor must not send this event if state is pressed (resp. released) and the key was already logically down (resp. was not logically down) immediately before this event."

private def setKey (c : KeyboardKey) (down : Bool) : Stream :=
  {c.stream with keys := put c.stream.keys c.key down}

def keyboardReleaseClause : Clause KeyboardKey Stream where
  id := "wl_keyboard.key.release"
  xml := anchor "wl_keyboard" "event/key/description" keyChangeText
  phase := .state
  guard := Guard.ofBool (fun c => c.down != some false)
  effect c := setKey c false

def keyboardPressClause : Clause KeyboardKey Stream where
  id := "wl_keyboard.key.press"
  xml := anchor "wl_keyboard" "event/key/description" keyChangeText
  phase := .state
  guard := Guard.ofBool (fun c => c.down != some true)
  effect c := setKey c true

def repeatBeforePressClause : Clause KeyboardKey Unit where
  id := "wl_keyboard.key.repeat_info_precedes_press"
  xml := anchor "wl_keyboard" "event/repeat_info/description"
    "This event is sent as soon as the wl_keyboard object has been created, and is guaranteed to be received by the client before any key press event."
  phase := .state
  guard := Guard.ofBool (fun c => c.stream.version < 4 || c.stream.repeatRate.isSome)
  effect _ := ()

def keyboardRepeatedClause : Clause KeyboardKey Stream where
  id := "wl_keyboard.key.repeat"
  xml := anchor "wl_keyboard" "event/key/description"
    "Since version 10, compositors may send key events with the \"repeated\" key state when a wl_keyboard.repeat_info event with a rate argument of 0 has been received."
  phase := .state
  guard := Guard.ofBool (fun c => c.stream.version >= 10 && c.stream.repeatRate == some 0 && c.down != some false)
  effect c := setKey c true

structure TouchPoint where
  stream : Stream
  id : Int

def touchDownClause : Clause (TouchPoint × Id) Stream where
  id := "wl_touch.down.allocate_contact"
  xml := anchor "wl_touch" "event/down/description"
    "A new touch point has appeared on the surface. This touch point is assigned a unique ID."
  phase := .state
  guard := Guard.ofBool (fun c => (c.1.stream.points.lookup c.1.id).isNone)
  effect c := {c.1.stream with points := put c.1.stream.points c.1.id c.2, touchFrameOpen := true}

def touchUpClause : Clause TouchPoint Stream where
  id := "wl_touch.up.release_contact"
  xml := anchor "wl_touch" "event/up/description"
    "No further events will be sent for this touch point and the touch point's ID is released and may be reused in a future touch down event."
  phase := .state
  guard := Guard.ofBool (fun c => (c.stream.points.lookup c.id).isSome)
  effect c := {c.stream with points := remove c.stream.points c.id, touchFrameOpen := true}

private def activeTouch : Guard TouchPoint :=
  Guard.ofBool (fun c => (c.stream.points.lookup c.id).isSome)

private def openTouchFrame (c : TouchPoint) : Stream :=
  {c.stream with touchFrameOpen := true}

def touchMotionClause : Clause TouchPoint Stream where
  id := "wl_touch.motion.require_contact"
  xml := anchor "wl_touch" "description"
    "For each contact, a series of events is generated, starting with a down event, followed by zero or more motion events, and ending with an up event."
  phase := .state
  guard := activeTouch
  effect := openTouchFrame

def touchShapeClause : Clause TouchPoint Stream where
  id := "wl_touch.shape.require_contact"
  xml := anchor "wl_touch" "event/shape/description"
    "A wl_touch.down event is guaranteed to occur before the first wl_touch.shape event for this touch ID but both events may occur within the same wl_touch.frame."
  phase := .state
  guard := activeTouch
  effect := openTouchFrame

def touchOrientationClause : Clause TouchPoint Stream where
  id := "wl_touch.orientation.require_contact"
  xml := anchor "wl_touch" "event/orientation/description"
    "A wl_touch.down event is guaranteed to occur before the first wl_touch.orientation event for this touch ID but both events may occur within the same wl_touch.frame."
  phase := .state
  guard := activeTouch
  effect := openTouchFrame

def touchFrameClause : Clause Stream Stream where
  id := "wl_touch.frame.nonempty"
  xml := anchor "wl_touch" "event/frame/description"
    "A wl_touch.frame terminates at least one event but otherwise no guarantee is provided about the set of events within a frame."
  phase := .state
  guard := Guard.ofBool Stream.touchFrameOpen
  effect stream := {stream with touchFrameOpen := false}

def touchCancelClause : Clause Stream Stream where
  id := "wl_touch.cancel.release_contacts"
  xml := anchor "wl_touch" "event/cancel/description"
    "Touch cancellation applies to all touch points currently active on this client's surface."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect stream := {stream with points := [], touchFrameOpen := true}

def Stream.apply (stream : Stream) (signal : Signal) : Observation Stream := do
  match signal with
  | .focus event _ hasKeys =>
    let c := ⟨stream, event, hasKeys⟩
    match stream.kind, event with
    | .pointer, .enter _ =>
      applyEventClause noWarpClause stream
      applyEventClause pointerEnterClause c
    | .pointer, .leave _ => applyEventClause pointerLeaveClause c
    | .keyboard, .enter _ => applyEventClause keyboardEnterClause c
    | .keyboard, .leave _ => applyEventClause keyboardLeaveClause c
    | .touch, _ => throw "seat.focus.wrong_resource"
  | .pointerMotion =>
    applyEventClause noWarpClause stream
    return if stream.version >= 5 then
      {stream with pointerFrame := {stream.pointerFrame with enterOrMotion := true}}
    else stream
  | .pointerWarp => applyEventClause pointerWarpClause stream
  | .pointerFrame => applyEventClause pointerFrameClause stream
  | .pointerSource => applyEventClause pointerSourceClause stream
  | .pointerDiscrete axis => applyEventClause pointerDiscreteClause ⟨stream, axis⟩
  | .pointerRelative axis => applyEventClause pointerRelativeClause ⟨stream, axis⟩
  | .pointerAxis axis => applyEventClause pointerAxisClause ⟨stream, axis⟩
  | .pointerValue120 value => applyEventClause pointerValueClause (stream, value)
  | .repeatInfo rate delay => applyEventClause keyboardRepeatClause ⟨stream, rate, delay⟩
  | .key key state =>
    let c := ⟨stream, key⟩
    applyEventClause keyboardFocusClause c
    match state with
    | 0 => applyEventClause keyboardReleaseClause c
    | 1 =>
      applyEventClause repeatBeforePressClause c
      applyEventClause keyboardPressClause c
    | 2 => applyEventClause keyboardRepeatedClause c
    | _ => throw "wl_keyboard.key.unknown_state"
  | .touchDown id surface => applyEventClause touchDownClause (⟨stream, id⟩, surface)
  | .touchUp id => applyEventClause touchUpClause ⟨stream, id⟩
  | .touchMotion id => applyEventClause touchMotionClause ⟨stream, id⟩
  | .touchShape id => applyEventClause touchShapeClause ⟨stream, id⟩
  | .touchOrientation id => applyEventClause touchOrientationClause ⟨stream, id⟩
  | .touchFrame => applyEventClause touchFrameClause stream
  | .touchCancel => applyEventClause touchCancelClause stream
  | .passive => return stream

def observeStream (w : World Data) (id : Id) (signal : Signal) : Observation (World Data) := do
  let some stream := w.data.streams.lookup id | return w
  if !(w.get id).any (fun object => object.iface == interface stream.kind) then
    throw "seat.event.retired_stream"
  if !stream.maySend w.data then
    throw "seat.event.capability_removed"
  let next ← stream.apply signal
  let d := w.data.putStream id next
  let d := match stream.kind, signal with
    | .pointer, .focus (.enter _) serial _ =>
      {d with latestPointerEnters := put d.latestPointerEnters stream.seat serial}
    | _, _ => d
  return w.withData d

def observe (w : World Data) (id : Id) (signal : Signal) : Except String (World Data) :=
  ((observeStream w id signal).run []).map Prod.fst

end Wayland.Seat
