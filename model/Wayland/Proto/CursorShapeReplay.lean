import Wayland.Proto.CursorShape
import Wayland.Replay

open Replay

namespace Wayland.CursorShape

private def decode (_ : ShapeState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wp_cursor_shape_manager_v1", "get_pointer" => some (.getPointer (num (m.arg 0)) (num (m.arg 1)))
  | "wp_cursor_shape_manager_v1", "get_tablet_tool_v2" => some (.getTablet (num (m.arg 0)) (num (m.arg 1)))
  | "wp_cursor_shape_device_v1", "set_shape" => some (.setShape (num (m.arg 0)) (num (m.arg 1)))
  | _, _ => none

private def capability (w : ShapeWorld) (m : Message) : Option Capability := do
  let seat ← w.seatKey m.object
  return ⟨w, seat, (num (m.arg 0)).testBit 0⟩

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_seat", "wl_pointer", "zwp_tablet_tool_v2"]
  rules
  decode
  observeRequest w m :=
    if m.interface == "wl_seat" && m.name == "get_pointer" then learnPointer w m.object (num (m.arg 0))
    else w
  afterRequest _ m next :=
    match m.interface, m.name with
    | "wl_pointer", "set_cursor" =>
      observeCursorSurface next (.pointer m.object (next.world.data.pointerSeats.lookup m.object))
        (num (m.arg 0)) (nullable (m.arg 1))
    | "zwp_tablet_tool_v2", "set_cursor" =>
      observeCursorSurface next (.tablet m.object) (num (m.arg 0)) (nullable (m.arg 1))
    | _, _ => next
  observe w m :=
    match m.interface, m.name with
    | "wl_seat", "capabilities" => (capability w m).elim w observeCapability
    | "zwp_tablet_tool_v2", "proximity_in" =>
      observeProximity w m.object ((nullable (m.arg 2)).map (num (m.arg 0), ·))
    | "zwp_tablet_tool_v2", "proximity_out" => observeProximity w m.object none
    | "zwp_tablet_tool_v2", "removed" => observeToolRemoval ⟨w, m.object⟩
    | _, _ => w
  observeClauses w m :=
    match m.interface, m.name with
    | "wl_seat", "capabilities" =>
      if (capability w m).any capabilityRemoval.test then [capabilityRemoval.id] else []
    | "zwp_tablet_tool_v2", "removed" =>
      if tabletRemoval.test ⟨w, m.object⟩ then [tabletRemoval.id] else []
    | _, _ => []

end Wayland.CursorShape
