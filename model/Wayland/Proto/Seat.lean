import Wayland.Core
import Wayland.Wire.Seat

namespace Wayland.Seat

open Wire

def seatInterface := "wl_seat"
def cursorRole := "wl_pointer.cursor"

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

structure Capabilities where
  current : Nat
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
  (d.capabilities.lookup seat).all fun caps => Capabilities.has caps.current kind

def Stream.deactivate (stream : Stream) : Stream :=
  {stream with inactive := true, focus := {}, keys := [], keysComplete := true,
    points := [], touchFrameOpen := false, pointerFrame := {}}

def Data.setCapabilities (d : Data) (seat : Id) (mask : Nat) : Data :=
  let history := mask ||| (d.capabilities.lookup seat).elim 0 (·.history)
  let streams := d.streams.map fun entry =>
    if entry.2.seat == seat && !Capabilities.has mask entry.2.kind then
      (entry.1, entry.2.deactivate)
    else entry
  let cursors := if Capabilities.has mask .pointer then d.cursors else remove d.cursors seat
  {d with capabilities := put d.capabilities seat ⟨mask, history⟩, streams, cursors}

def Stream.maySend (d : Data) (stream : Stream) : Bool :=
  d.hasCapability stream.seat stream.kind && (!stream.inactive || stream.version <= 4)

def Data.putStream (d : Data) (id : Id) (stream : Stream) : Data :=
  {d with streams := put d.streams id stream}

inductive Op where
  | getPointer (child : Id)
  | getKeyboard (child : Id)
  | getTouch (child : Id)
  | release
  | setCursor (serial : Serial) (surface : Option Id) (x y : Int)
  deriving Repr

private def getDevice (w : World Data) (id : Id) (seat : SeatObject)
    (kind : InputKind) (child : Id) : Decision Data :=
  if !w.fresh child then badObject
  else if (w.data.capabilities.lookup seat.key).any
      (fun caps => !Capabilities.has caps.history kind) then
    err id seatInterface wl_seat.Enum_error.missing_capability.value
  else
    let stream : Stream := {seat := seat.key, kind, version := seat.version,
      inactive := !w.data.hasCapability seat.key kind}
    .accept ((w.put child (.foreign (interface kind))).withData (w.data.putStream child stream))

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

def setCursor (s : SeatState) (id : Id) (stream : Stream) (serial : Serial)
    (surface : Option Id) (x y : Int) : Decision Data := Id.run do
  let w := s.world
  if surface.any (fun sid => (w.surface sid).isNone) then return badObject
  let conflict := surface.any (fun sid => s.roleConflicts sid cursorRole)
  let valid := w.data.latestPointerEnters.lookup stream.seat == some serial
  -- “If the surface already has another role, it raises a protocol error.”
  -- “The serial parameter must match the latest wl_pointer.enter serial number
  -- sent to the client. Otherwise the request will be ignored.”
  if conflict && !valid then return .gap {name := "seat.cursorRoleAndSerial"}
  if conflict then return err id (interface .pointer) wl_pointer.Enum_error.role.value
  if !valid then return .accept w
  -- “The cursor actually changes only if the pointer focus ... is one of
  -- the requesting client's surfaces or ... the current pointer surface.”
  let focus := (s.input.focused stream.seat .pointer).any (fun sid => (w.surface sid).isSome)
  let current := (w.data.cursors.lookup stream.seat).map (·.surface)
  let d := if focus || (surface.isSome && surface == current) then
    let cursors := match surface with
      | none => remove w.data.cursors stream.seat -- “If surface is NULL, the pointer image is hidden.”
      | some sid => put w.data.cursors stream.seat ⟨sid, x, y⟩
    {w.data with cursors}
  else w.data
  -- “This request gives the surface the role of a cursor.”
  return .accept (w.withData d) [] (surface.map (·, cursorRole))

def rules : Rules Data Op := fun s id object action => Id.run do
  let w := s.world
  match object, action with
  | .seat key, .core (.bind _ version) =>
    -- wl_registry.bind: “Binds a new, client-created object to the server”
    return some (.accept ((w.put id object).withData {w.data with seats := put w.data.seats id ⟨key, version, none⟩}))
  | .seat _, .protocol op =>
    let some seat := w.data.seats.lookup id | return some badObject
    return some (match op with
      -- “It is a protocol violation to issue this request on a seat that has never had the
      -- [pointer, keyboard, touch] capability. The missing_capability error will be sent”.
      | .getPointer child => getDevice w id seat .pointer child
      | .getKeyboard child => getDevice w id seat .keyboard child
      | .getTouch child => getDevice w id seat .touch child
      -- wl_seat.release since 5: “it is not going to use the seat object anymore.”
      | .release =>
        if seat.version < 5 then badMethod
        else .accept ((w.kill id).withData {w.data with seats := remove w.data.seats id})
      | .setCursor .. => badMethod)
  | .foreign iface, .protocol op =>
    let some stream := w.data.streams.lookup id | return some badObject
    if iface != interface stream.kind then return some badMethod
    return some (match op with
      -- wl_pointer, wl_keyboard and wl_touch release requests, type=destructor since=3.
      | .release =>
        if stream.version < 3 then badMethod
        else .accept ((w.kill id).withData {w.data with streams := remove w.data.streams id})
      | .setCursor serial surface x y =>
        if stream.kind == .pointer then setCursor s id stream serial surface x y else badMethod
      | _ => badMethod)
  | _, _ => return none

inductive Signal where
  | focus (event : FocusEvent) (serial : Serial) (hasKeys : Bool := false)
  | pointerMotion | pointerWarp | pointerFrame
  | pointerSource | pointerDiscrete (axis : Nat) | pointerRelative (axis : Nat)
  | pointerAxis (axis : Nat) | pointerValue120 (value : Int)
  | key (key state : Nat) | repeatInfo (rate delay : Int)
  | touchDown (id : Int) (surface : Id) | touchUp (id : Int) | touchUpdate (id : Int)
  | touchFrame | touchCancel
  | passive

private def require (ok : Bool) (reason : String) : Except String Unit :=
  if ok then .ok () else .error reason

def Stream.apply (stream : Stream) (signal : Signal) : Except String Stream := do
  let frame := stream.pointerFrame
  match signal with
  | .focus event _ hasKeys =>
    let some focus := stream.focus.advance event | throw s!"{interface stream.kind} enter/leave does not match active surface"
    match event with
    | .enter _ =>
      -- wl_pointer.warp: “must not occur in the same wl_pointer.frame as a ... enter or ... motion”.
      require (!frame.warp) "pointer.enter in a warp frame"
      return {stream with focus, keys := [], keysComplete := !hasKeys,
        pointerFrame := if stream.kind == .pointer && stream.version >= 5 then
          {frame with enterOrMotion := true} else frame}
    | .leave _ =>
      return {stream with focus, keys := [], keysComplete := true}
  | .pointerMotion =>
    require (!frame.warp) "pointer.motion in a warp frame"
    return if stream.version >= 5 then {stream with pointerFrame := {frame with enterOrMotion := true}} else stream
  | .pointerWarp =>
    require (!frame.enterOrMotion) "pointer.warp in an enter or motion frame"
    return {stream with pointerFrame := {frame with warp := true}}
  | .pointerFrame =>
    -- axis_discrete and axis_relative_direction each promise an axis event in the same frame.
    require (frame.discrete.isEmpty && frame.relative.isEmpty) "pointer.frame closed without the paired axis"
    return {stream with pointerFrame := {}}
  | .pointerSource =>
    -- “Only one wl_pointer.axis_source event is permitted per frame.”
    require (!frame.source) "duplicate pointer.axis_source in frame"
    return {stream with pointerFrame := {frame with source := true}}
  | .pointerDiscrete axis =>
    -- “A wl_pointer.frame must not contain more than one axis_discrete event per axis type.”
    require (!frame.axes.contains axis) "duplicate pointer.axis_discrete in frame"
    return {stream with pointerFrame := {frame with axes := axis :: frame.axes, discrete := axis :: frame.discrete}}
  | .pointerRelative axis =>
    return {stream with pointerFrame := {frame with relative := axis :: frame.relative}}
  | .pointerAxis axis =>
    return {stream with pointerFrame := {frame with
      discrete := frame.discrete.filter (· != axis), relative := frame.relative.filter (· != axis)}}
  | .pointerValue120 value =>
    -- “The value120 must not be zero.”
    require (value != 0) "pointer.axis_value120 carried zero"
    return stream
  | .repeatInfo rate delay =>
    -- “Negative values for either rate or delay are illegal.”
    require (rate >= 0 && delay >= 0) "negative keyboard repeat rate or delay"
    return {stream with repeatRate := some rate}
  | .key key state =>
    -- “must not send this event if the wl_keyboard did not have an active surface”
    require stream.focus.active.isSome "keyboard.key without a focused surface"
    let down := (stream.keys.lookup key).or (if stream.keysComplete then some false else none)
    -- “must not send ... pressed ... and the key was already logically down”
    -- “must not send ... released ... and the key ... was not logically down”
    match state with
    | 0 =>
      require (down != some false) "keyboard released a key that was not logically down"
      return {stream with keys := put stream.keys key false}
    | 1 =>
      require (down != some true) "keyboard pressed a key that was already logically down"
      require (stream.version < 4 || stream.repeatRate.isSome) "keyboard pressed a key before repeat_info"
      return {stream with keys := put stream.keys key true}
    | 2 =>
      -- “Since version 10 ... 'repeated' ... when ... repeat_info ... rate ... 0”
      require (stream.version >= 10 && stream.repeatRate == some 0 && down != some false)
        "keyboard repeated an ineligible key"
      return {stream with keys := put stream.keys key true}
    | _ => throw "unknown wl_keyboard.key_state"
  | .touchDown id surface =>
    -- “A new touch point ... is assigned a unique ID.”
    require ((stream.points.lookup id).isNone) "touch.down reused an active contact ID"
    return {stream with points := put stream.points id surface, touchFrameOpen := true}
  | .touchUp id =>
    -- “No further events will be sent for this touch point and the ... ID is released”.
    require ((stream.points.lookup id).isSome) "touch.up without an active contact"
    return {stream with points := remove stream.points id, touchFrameOpen := true}
  | .touchUpdate id =>
    -- “wl_touch.down ... guaranteed to occur before the first ... shape [or orientation] event”.
    require ((stream.points.lookup id).isSome) "touch update without an active contact"
    return {stream with touchFrameOpen := true}
  | .touchFrame =>
    -- “A wl_touch.frame terminates at least one event”.
    require stream.touchFrameOpen "empty touch.frame"
    return {stream with touchFrameOpen := false}
  | .touchCancel =>
    -- “No further events ... from that particular gesture.” A frame is optional after cancel.
    return {stream with points := [], touchFrameOpen := true}
  | .passive => return stream

def observe (w : World Data) (id : Id) (signal : Signal) : Except String (World Data) := do
  let some stream := w.data.streams.lookup id | return w
  require ((w.get id).any (fun object => object.iface == interface stream.kind))
    "input event targeted a retired stream"
  require (stream.maySend w.data) "input event on a resource retired by capability removal"
  let next ← stream.apply signal
  let d := w.data.putStream id next
  let d := match stream.kind, signal with
    | .pointer, .focus (.enter _) serial _ =>
      {d with latestPointerEnters := put d.latestPointerEnters stream.seat serial}
    | _, _ => d
  return w.withData d

end Wayland.Seat
