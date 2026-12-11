import Wayland.Proto.ColorRepresentation
import Wayland.Replay

open Replay

namespace Wayland.ColorRepresentation

private def decode (_ : ColorState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wp_color_representation_manager_v1", "get_surface" =>
    return .getSurface (← nullable (m.arg 0)) (← nullable (m.arg 1))
  | "wp_color_representation_surface_v1", "set_alpha_mode" =>
    return .set (.alpha (← nullable (m.arg 0)))
  | "wp_color_representation_surface_v1", "set_coefficients_and_range" =>
    return .set (.coefficients (← nullable (m.arg 0)) (← nullable (m.arg 1)))
  | "wp_color_representation_surface_v1", "set_chroma_location" =>
    return .set (.chroma (← nullable (m.arg 0)))
  | _, _ => none

private def notice (m : Message) : Option Notices :=
  match m.name with
  | "supported_alpha_mode" => return .alpha (← nullable (m.arg 0))
  | "supported_coefficients_and_ranges" =>
    return .coefficients (← nullable (m.arg 0)) (← nullable (m.arg 1))
  | "done" => some .done
  | _ => none

private def observeMessage (w : ColorWorld) (m : Message) : Option (ColorWorld × String) := do
  if m.interface != managerInterface then none
  else observe w m.object (← notice m)

def protocol : Protocol Data Op where
  initial := {}
  interfaces := interfaces
  rules
  decode
  beforeRequest s m :=
    if m.interface == "wl_surface" && m.name == "commit" then commitConstraint s m.object
    else none
  observe w m := ((observeMessage w m).map Prod.fst).getD w
  observeClauses w m := ((observeMessage w m).map fun result => [result.2]).getD []
  refuteEvent s m :=
    m.interface == managerInterface && (notice m).isSome &&
      (s.world.data.capabilities m.object).isSome && (observeMessage s.world m).isNone
  validateEvent _ m :=
    if m.interface == managerInterface && (notice m).isNone then
      some "colorRepresentation.advertisementEvidence" else none

end Wayland.ColorRepresentation
