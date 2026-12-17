import Wayland.Proto.TabletV2
import Wayland.Replay

open Replay

namespace Wayland.TabletV2

private def decode (_ : TabletState) (m : Message) (_ : List Message) : Option Op :=
  let arg := m.arg
  if m.interface == managerIface && m.name == "get_tablet_seat" then
    some (.getSeat (num (arg 0)) (num (arg 1)))
  else if m.interface == toolIface && m.name == "set_cursor" then
    some (.setCursor (num (arg 0)) (nullable (arg 1)) (integer (arg 2)) (integer (arg 3)))
  else if m.interface == padIface && m.name == "set_feedback" then
    some (.padFeedback (num (arg 0)) (str (arg 1)) (num (arg 2)))
  else if [AxisKind.ring.iface, AxisKind.strip.iface, AxisKind.dial.iface].contains m.interface &&
      m.name == "set_feedback" then
    some (.axisFeedback (str (arg 0)) (num (arg 1)))
  else none

private def decodeTablet (m : Message) : Option Observation :=
  match m.name with
  | "name" | "id" | "path" | "bustype" => some (.staticDescription m.name 0)
  | "done" => some .done
  | "removed" => some .removed
  | _ => none

private def decodeTool (m : Message) : Option Observation :=
  let a := fun i => num (m.arg i)
  match m.name with
  | "type" | "hardware_serial" | "hardware_id_wacom" | "capability" =>
    some (.staticDescription m.name (a 0))
  | "done" => some .done
  | "removed" => some .removed
  | "proximity_in" => some (.proximityIn (a 0) (a 1) (a 2))
  | "proximity_out" => some .proximityOut
  | "down" => some .down
  | "up" => some .up
  | "motion" => some .motion
  | "button" => some (.toolButton (a 1) (a 2))
  | "tilt" | "pressure" | "distance" | "rotation" | "slider" | "wheel" =>
    some (.toolAxis m.name (integer (m.arg 0)))
  | "frame" => some .frame
  | _ => none

private def decodePad (m : Message) : Option Observation :=
  let a := fun i => num (m.arg i)
  match m.name with
  | "group" => some (.groupAdded (a 0))
  | "path" | "buttons" => some (.staticDescription m.name (a 0))
  | "done" => some .done
  | "removed" => some .removed
  | "enter" => some (.padEnter (a 1) (a 2))
  | "leave" => some (.padLeave (a 1))
  | "button" => some (.padButton (a 1) (a 2))
  | _ => none

private def decodeGroup (m : Message) : Option Observation :=
  let a := fun i => num (m.arg i)
  match m.name with
  | "buttons" | "modes" => some (.staticDescription m.name (a 0))
  | "ring" => some (.axisAdded (a 0) .ring)
  | "strip" => some (.axisAdded (a 0) .strip)
  | "dial" => some (.axisAdded (a 0) .dial)
  | "done" => some .done
  | "mode_switch" => some (.modeSwitch (a 1) (a 2))
  | _ => none

private def decodeObservation (m : Message) : Option Observation :=
  let a := fun i => num (m.arg i)
  if m.interface == seatIface then
    match m.name with
    | "tablet_added" => some (.deviceAdded (a 0) tabletIface)
    | "tool_added" => some (.deviceAdded (a 0) toolIface)
    | "pad_added" => some (.deviceAdded (a 0) padIface)
    | _ => none
  else if m.interface == tabletIface then decodeTablet m
  else if m.interface == toolIface then decodeTool m
  else if m.interface == padIface then decodePad m
  else if m.interface == groupIface then decodeGroup m
  else if [AxisKind.ring.iface, AxisKind.strip.iface, AxisKind.dial.iface].contains m.interface then
    match m.name with
    | "source" => some (.axisSource (a 0))
    | "angle" | "position" | "delta" => some (.axisValue (integer (m.arg 0)))
    | "stop" => some .axisStop
    | "frame" => some .frame
    | _ => none
  else none

private def eventMetadata (iface : String) : List Wayland.Wire.MessageInfo :=
  if iface == seatIface then Wayland.Wire.zwp_tablet_seat_v2.events
  else if iface == tabletIface then Wayland.Wire.zwp_tablet_v2.events
  else if iface == toolIface then Wayland.Wire.zwp_tablet_tool_v2.events
  else if iface == padIface then Wayland.Wire.zwp_tablet_pad_v2.events
  else if iface == groupIface then Wayland.Wire.zwp_tablet_pad_group_v2.events
  else if iface == AxisKind.ring.iface then Wayland.Wire.zwp_tablet_pad_ring_v2.events
  else if iface == AxisKind.strip.iface then Wayland.Wire.zwp_tablet_pad_strip_v2.events
  else if iface == AxisKind.dial.iface then Wayland.Wire.zwp_tablet_pad_dial_v2.events
  else []

private def observeMessage (w : TabletWorld) (m : Message) : Except String (TabletWorld × List String) :=
  if (eventMetadata m.interface).any (fun e => e.name == m.name && m.version.any (· < e.since)) then
    .error "tablet event is newer than the negotiated version"
  else
    match decodeObservation m with
    | some e => (observeWithClause w m.object e).map fun (next, id) => (next, [id])
    | none => .ok (w, [])

private def refuteToolEvent (w : TabletWorld) (id : Id) (event : Observation) : Bool :=
  match resource w id with
  | some (.tool t) =>
    t.phase == .removed || match event with
    | .removed => t.focus.isSome
    | _ => false
  | _ => false

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decode
  observe w m := ((observeMessage w m).map Prod.fst).toOption.getD w
  observeClauses w m := ((observeMessage w m).map Prod.snd).toOption.getD []
  refuteEvent s m := (decodeObservation m).any (refuteToolEvent s.world m.object)
  validateEvent s m :=
    match observeMessage s.world m with
    | .ok _ => none
    | .error problem => some problem
  coverage m :=
    if interfaces.contains m.interface then
      some "tablet request outside the modeled protocol"
    else none

private def dialAnnouncement (version : Nat) : Message :=
  ⟨"event", 0, 5, groupIface, "dial", #[Lean.toJson (6 : Nat)], none, some version, .null, none⟩

private def describingGroup : TabletWorld :=
  add (Wayland.initial ({} : Data)).world 5 (.group {pad := 4})

-- An accepted event contributes its clause. An unsupported version or an
-- already allocated child cannot contribute the same evidence.
#guard protocol.observeClauses describingGroup (dialAnnouncement 2) ==
  ["zwp_tablet_pad_group_v2.event/dial.initial_axis"]
#guard protocol.observeClauses describingGroup (dialAnnouncement 1) == []
#guard protocol.observeClauses (protocol.observe describingGroup (dialAnnouncement 2))
  (dialAnnouncement 2) == []

private def toolEvent (name : String) : Message :=
  ⟨"event", 0, 9, toolIface, name, #[], none, some 1, .null, none⟩

private def focusedToolState : TabletState :=
  let init := Wayland.initial ({} : Data)
  {init with world := add init.world 9 (.tool {seat := 1, phase := .ready, focus := some (8, 5)})}

private def unfocusedToolState : TabletState :=
  let init := Wayland.initial ({} : Data)
  {init with world := add init.world 9 (.tool {seat := 1, phase := .ready, focus := none})}

private def removedToolState : TabletState :=
  let init := Wayland.initial ({} : Data)
  {init with world := add init.world 9 (.tool {seat := 1, phase := .removed})}

#guard protocol.refuteEvent focusedToolState (toolEvent "removed") == true
#guard protocol.refuteEvent unfocusedToolState (toolEvent "removed") == false
#guard protocol.refuteEvent removedToolState (toolEvent "frame") == true

end Wayland.TabletV2
