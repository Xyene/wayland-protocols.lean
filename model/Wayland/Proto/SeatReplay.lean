import Wayland.Proto.Seat
import Wayland.Replay

open Replay Wire

namespace Wayland.Seat

private def decode (_ : SeatState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wl_seat", "get_pointer" => some (.getPointer (num (m.arg 0)))
  | "wl_seat", "get_keyboard" => some (.getKeyboard (num (m.arg 0)))
  | "wl_seat", "get_touch" => some (.getTouch (num (m.arg 0)))
  | "wl_seat", "release"
  | "wl_pointer", "release"
  | "wl_keyboard", "release"
  | "wl_touch", "release" => some .release
  | "wl_pointer", "set_cursor" =>
    some (.setCursor (num (m.arg 0)) (nullable (m.arg 1)) (integer (m.arg 2)) (integer (m.arg 3)))
  | _, _ => none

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
  | "wl_touch", "motion" => .touchUpdate (i 1)
  | "wl_touch", "shape" | "wl_touch", "orientation" => .touchUpdate (i 0)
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

private def seatNamesConflict (d : Data) (seat : SeatObject) (name : String) : Bool :=
  d.seats.any fun (_, other) => other.announcedName.any fun otherName =>
    (seat.key == other.key) != (name == otherName)

private def observeMessage (w : World Data) (m : Message) : Except String (World Data) := do
  let tooEarly := (eventSince m.interface).any fun meta =>
    meta.name == m.name && m.version.any (· < meta.since)
  if tooEarly then throw "input event unavailable at the resource version"
  let d := w.data
  match m.interface, m.name with
  | "wl_seat", "name" =>
    let some seat := d.seats.lookup m.object | return w
    let name := str (m.arg 0)
    -- “Each name is unique among all wl_seat globals” and “only sent once per seat object”.
    if seat.announcedName.isSome then throw "wl_seat.name repeated on the same object"
    if seatNamesConflict d seat name then throw "wl_seat name inconsistent across seat globals"
    return w.withData {d with seats := put d.seats m.object {seat with announcedName := some name}}
  | "wl_seat", "capabilities" =>
    let some seat := d.seats.lookup m.object | return w
    -- “The argument ... [contains] the complete set of capabilities this seat has.”
    let mask := num (m.arg 0)
    if mask > 7 then throw "unknown seat capability"
    return w.withData (d.setCapabilities seat.key mask)
  | "wl_pointer", "axis_discrete" =>
    -- “this event is not sent to clients supporting version 8 or later.”
    if m.version.any (· >= 8) then throw "axis_discrete on pointer version 8 or later"
    observe w m.object (signal m)
  | _, _ => observe w m.object (signal m)

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [seatInterface, interface .pointer, interface .keyboard, interface .touch]
  rules
  decode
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
      next.withData d
    else next
  observe w m := (observeMessage w m).toOption.getD w
  validateEvent s m :=
    match observeMessage s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.Seat
