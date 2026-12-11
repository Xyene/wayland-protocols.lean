import Wayland.Proto.Viewporter
import Wayland.Replay

open Replay

namespace Wayland.Viewporter

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op :=
  let a i := integer (m.arg i)
  match m.interface, m.name with
  | "wp_viewporter", "get_viewport" => some (.getViewport (num (m.arg 0)) (num (m.arg 1)))
  | "wp_viewport", "set_source" => some (.setSource ⟨a 0, a 1, a 2, a 3⟩)
  | "wp_viewport", "set_destination" => some (.setDestination ⟨a 0, a 1⟩)
  | _, _ => none

private def appliesCrop (w : World Data) (surface : Id) : Bool :=
  !usesSubsurface w surface && (w.data.surfaces.lookup surface).isSome

private def acceptedRequest (w : World Data) (m : Message) : World Data :=
  let d := w.data
  let id := m.object
  let a i := integer (m.arg i)
  let next := match m.interface, m.name with
    | "wl_shm_pool", "create_buffer" =>
      if a 2 > 0 && a 3 > 0 then
        {d with sizes := store d.sizes (num (m.arg 0)) ⟨a 2, a 3⟩}
      else d
    | "wp_single_pixel_buffer_manager_v1", "create_u32_rgba_buffer" =>
      {d with sizes := store d.sizes (num (m.arg 0)) ⟨1, 1⟩}
    | "wl_surface", "set_buffer_scale" =>
      {d with transforms := store d.transforms id {(d.transform id) with scale := a 0}}
    | "wl_surface", "set_buffer_transform" =>
      {d with transforms := store d.transforms id {(d.transform id) with transform := a 0}}
    | "wl_surface", "commit" =>
      if appliesCrop w id then afterCommit d id else d
    | "wl_surface", "destroy" =>
      {d with transforms := d.transforms.filter (·.1 != id)}
    | _, _ => d
  w.withData next

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [manager, viewport]
  traceInterfaces := ["wl_shm_pool", "wp_single_pixel_buffer_manager_v1"]
  rules
  decode
  beforeRequest s m :=
    if m.interface == "wl_surface" && m.name == "commit" then beforeCommit s m.object
    else none
  observeRequest := acceptedRequest
  observeRequestClauses w m :=
    if m.interface == "wl_surface" && m.name == "commit" && appliesCrop w m.object then
      [applyCrop.id]
    else []

end Wayland.Viewporter
