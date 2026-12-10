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
  | "button" => some (.toolButton (a 2))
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

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decode
  observe w m :=
    match decodeObservation m with
    | some e => (TabletV2.observe w m.object e).toOption.getD w
    | none => w
  validateEvent s m :=
    if m.version.any (· < 2) &&
        ((m.interface == tabletIface && m.name == "bustype") ||
         (m.interface == groupIface && m.name == "dial")) then
      -- Both events are marked since="2" in the stable tablet XML.
      some "tablet event is newer than the negotiated version"
    else
      match decodeObservation m with
      | some e =>
        match TabletV2.observe s.world m.object e with
        | .ok _ => none
        | .error problem => some problem
      | none => none
  coverage m :=
    if interfaces.contains m.interface then
      some "tablet request outside the modeled protocol"
    else none

end Wayland.TabletV2
