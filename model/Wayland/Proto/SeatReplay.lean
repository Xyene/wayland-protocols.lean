import Wayland.Proto.Seat
import Wayland.Replay

open Replay

namespace Wayland.Seat

private def decode (_ : SeatState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wl_seat", "release"
  | "wl_pointer", "release"
  | "wl_keyboard", "release"
  | "wl_touch", "release" => some .release
  | "wl_pointer", "set_cursor" =>
    some (.setCursor (num (m.arg 0)) (nullable (m.arg 1)) (integer (m.arg 2)) (integer (m.arg 3)))
  | _, _ => none

private def decodeChoices (s : SeatState) (m : Message) : List Op := Id.run do
  let child := num (m.arg 0)
  let candidate : Option (InputKind × (Bool → Op)) := match m.interface, m.name with
    | "wl_seat", "get_pointer" => some (.pointer, .getPointer child)
    | "wl_seat", "get_keyboard" => some (.keyboard, .getKeyboard child)
    | "wl_seat", "get_touch" => some (.touch, .getTouch child)
    | _, _ => none
  let some (kind, make) := candidate | return []
  let seen := (s.world.seatKey m.object).any fun key =>
    s.world.data.observedCapability key kind
  -- An absent bit in a seat snapshot establishes current absence. Capabilities
  -- before binding can still explain a successful constructor.
  return if seen then [make false] else [make false, make true]

private def signal (m : Message) : Signal :=
  let n i := num (m.arg i)
  let i k := integer (m.arg k)
  match m.interface, m.name with
  | "wl_keyboard", "enter" => .focus (.enter (n 1)) (n 0) (n 2 != 0)
  | "wl_pointer", "enter" => .focus (.enter (n 1)) (n 0)
  | "wl_keyboard", "leave" | "wl_pointer", "leave" => .focus (.leave (n 1)) (n 0)
  | "wl_pointer", "motion" => .pointerMotion
  | "wl_pointer", "warp" => .pointerWarp
  | "wl_pointer", "frame" => .pointerFrame
  | "wl_pointer", "axis_source" => .pointerSource
  | "wl_pointer", "axis_discrete" => .pointerDiscrete (n 0)
  | "wl_pointer", "axis_relative_direction" => .pointerRelative (n 0)
  | "wl_pointer", "axis" => .pointerAxis (n 1)
  | "wl_pointer", "axis_value120" => .pointerValue120 (i 1)
  | "wl_keyboard", "key" => .key (n 2) (n 3)
  | "wl_keyboard", "repeat_info" => .repeatInfo (i 0) (i 1)
  | "wl_touch", "down" => .touchDown (i 3) (n 2)
  | "wl_touch", "up" => .touchUp (i 2)
  | "wl_touch", "motion" => .touchMotion (i 1)
  | "wl_touch", "shape" => .touchShape (i 0)
  | "wl_touch", "orientation" => .touchOrientation (i 0)
  | "wl_touch", "frame" => .touchFrame
  | "wl_touch", "cancel" => .touchCancel
  | _, _ => .passive

private def eventSince (iface : String) : List Wayland.Wire.MessageInfo :=
  match iface with
  | "wl_seat" => Wayland.Wire.wl_seat.events
  | "wl_pointer" => Wayland.Wire.wl_pointer.events
  | "wl_keyboard" => Wayland.Wire.wl_keyboard.events
  | "wl_touch" => Wayland.Wire.wl_touch.events
  | _ => []

structure SeatName where
  world : World Data
  object : Id
  seat : SeatObject
  name : String

def nameOnceClause : Clause SeatName Unit where
  id := "wl_seat.name.once"
  xml := anchor "wl_seat" "event/name/description"
    "This event is only sent once per seat object, and the name does not change over the lifetime of the wl_seat global."
  phase := .state
  guard := Guard.ofBool (fun c => c.seat.announcedName.isNone)
  effect _ := ()

def nameIdentityClause : Clause SeatName (World Data) where
  id := "wl_seat.name.global_identity"
  xml := anchor "wl_seat" "event/name/description"
    "Each name is unique among all wl_seat globals."
  phase := .state
  guard := Guard.ofBool fun c =>
    !c.world.data.seats.any fun (_, other) =>
      !other.removed && other.announcedName.any fun name =>
        (c.seat.key == other.key) != (c.name == name)
  effect c :=
    let d := c.world.data
    c.world.withData {d with seats := put d.seats c.object {c.seat with announcedName := some c.name}}

structure SeatCapabilities where
  world : World Data
  seat : Id
  mask : Nat

def seatCapabilitiesClause : Clause SeatCapabilities (World Data) where
  id := "wl_seat.capabilities.replace"
  xml := anchor "wl_seat" "event/capabilities/description"
    "The argument is a capability enum containing the complete set of capabilities this seat has."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.mask ≤ 7)
  effect c := applyCursorMappings c.world (c.world.data.setCapabilities c.seat c.mask)

def axisDiscreteVersionClause : Clause Message Unit where
  id := "wl_pointer.axis_discrete.version"
  xml := anchor "wl_pointer" "event/axis_discrete/description"
    "This event is deprecated with wl_pointer version 8 - this event is not sent to clients supporting version 8 or later."
  phase := .receiver
  guard := Guard.ofBool (fun m => m.version.all (· < 8))
  effect _ := ()

private def observeMessage (w : World Data) (m : Message) : Observation (World Data) := do
  let tooEarly := (eventSince m.interface).any fun info =>
    info.name == m.name && m.version.any (· < info.since)
  if tooEarly then throw "input event unavailable at the resource version"
  let d := w.data
  match m.interface, m.name with
  | "wl_registry", "global_remove" =>
    return w.withData (d.observeGlobalRemoval (num (m.arg 0)))
  | "wl_seat", "name" =>
    let some seat := d.seats.lookup m.object | return w
    let context := ⟨w, m.object, seat, str (m.arg 0)⟩
    applyEventClause nameOnceClause context
    applyEventClause nameIdentityClause context
  | "wl_seat", "capabilities" =>
    let some seat := d.seats.lookup m.object | return w
    applyEventClause seatCapabilitiesClause ⟨w, seat.key, num (m.arg 0)⟩
  | "wl_pointer", "axis_discrete" =>
    applyEventClause axisDiscreteVersionClause m
    observeStream w m.object (signal m)
  | _, _ => observeStream w m.object (signal m)

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [seatInterface, interface .pointer, interface .keyboard, interface .touch]
  rules
  traceInterfaces := ["wl_registry"]
  decode
  decodeChoices
  afterRequest _ msg next :=
    if msg.interface == "wl_surface" then
      let d := next.world.data
      let d := match msg.name with
        -- set_cursor: “On wl_surface.offset requests ... hotspot_x and hotspot_y are decremented
        -- by the x and y parameters ... The offset must be applied by wl_surface.commit as usual.”
        | "offset" => d.surfaceOffset msg.object (integer (msg.arg 0)) (integer (msg.arg 1))
        | "commit" => d.surfaceCommit msg.object
        | "destroy" => d.surfaceDestroyed msg.object
        | _ => d
      let world := next.world.withData d
      let world := if msg.name == "commit" && d.usesCursor msg.object then
        updateCursorMapping world msg.object true
      else world
      {next with world}
    else next
  observe w m := (((observeMessage w m).run []).map Prod.fst).toOption.getD w
  observeClauses w m := (((observeMessage w m).run []).map Prod.snd).toOption.getD []
  validateEvent s m :=
    match (observeMessage s.world m).run [] with
    | .ok _ => none
    | .error reason => some reason

end Wayland.Seat
