import Wayland.Proto.SessionLock
import Wayland.Replay

open Replay

namespace Wayland.SessionLock

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op :=
  let n i := num (m.arg i)
  match m.interface, m.name with
  | "ext_session_lock_manager_v1", "lock" => some (.lock (n 0))
  | "ext_session_lock_manager_v1", "destroy" => some .destroyManager
  | "ext_session_lock_v1", "get_lock_surface" => some (.getSurface (n 0) (n 1) (n 2))
  | "ext_session_lock_v1", "destroy" | "ext_session_lock_v1", "unlock_and_destroy" =>
    some (.retire (m.name == "unlock_and_destroy"))
  | "ext_session_lock_surface_v1", "destroy" => some .destroySurface
  | "ext_session_lock_surface_v1", "ack_configure" => some (.ack (n 0))
  | _, _ => none

private def decodeChoices (s : State Data) (m : Message) : List Op :=
  if m.interface == lockInterface && ["destroy", "unlock_and_destroy"].contains m.name &&
      s.world.data.locks.lookup m.object == some .awaiting then
    -- The request tests server send, which can precede client dispatch.
    let unlock := m.name == "unlock_and_destroy"
    [.retire unlock false, .retire unlock true]
  else []

private def decodeEvent (m : Message) : Option ServerEvent :=
  match m.interface, m.name with
  | "ext_session_lock_v1", "locked" => some (.locked m.object)
  | "ext_session_lock_v1", "finished" => some (.finished m.object)
  | "ext_session_lock_surface_v1", "configure" =>
    some (.configure m.object ⟨num (m.arg 0), (num (m.arg 1), num (m.arg 2))⟩)
  | _, _ => none

private def inspectOutputRemoval (w : World Data) (key : OutputKey) : World Data :=
  let next := w.withData {w.data with outputsRemoved := key :: w.data.outputsRemoved}
  -- The lock children persist as protocol objects. They cease to be used
  -- when their output disappears, regardless of the lock's phase.
  w.data.children.foldl
    (fun world (slot, child) => if slot.2 == key then setMapped world child false else world) next

private def observeEvent (w : World Data) (m : Message) : World Data :=
  if m.interface == "wl_registry" && m.name == "global_remove" then
    inspectOutputRemoval w (.registry (num (m.arg 0)))
  else
    (decodeEvent m).elim w fun e => (SessionLock.observe w e).toOption.getD w

private def updateViewport (d : Data) (viewport : Id) (f : Geometry → Geometry) : Data :=
  (d.viewports.lookup viewport).elim d fun surface => d.setGeometry surface f

private def sourceRectangle (m : Message) (g : Geometry) : Geometry :=
  let i n := integer (m.arg n)
  let (x, y, width, height) := (i 0, i 1, i 2, i 3)
  -- Fixed-point values arrive as signed integers in units of 1/256.
  if x == -256 && y == -256 && width == -256 && height == -256 then
    {g with viewportSource := none, sourceIsFractional := false}
  else if x < 0 || y < 0 || width <= 0 || height <= 0 then g
  else if width % 256 != 0 || height % 256 != 0 then
    {g with viewportSource := none, sourceIsFractional := true}
  else
    {g with viewportSource := some (width.toNat / 256, height.toNat / 256), sourceIsFractional := false}

private def destinationSize (m : Message) (g : Geometry) : Geometry :=
  let width := integer (m.arg 0)
  let height := integer (m.arg 1)
  if width == -1 && height == -1 then {g with viewportDestination := none}
  else if width > 0 && height > 0 then {g with viewportDestination := some (width.toNat, height.toNat)}
  else g

private def inspectRequest (w : World Data) (m : Message) : World Data :=
  let d := w.data
  let id := m.object
  let n i := num (m.arg i)
  let i j := integer (m.arg j)
  let next := match m.tag, m.interface, m.name with
    | "bind", "wl_output", _ =>
      m.globalKey.elim d fun key => {d with outputKeys := store d.outputKeys id (.registry key)}
    | "request", "wl_shm_pool", "create_buffer" =>
      if i 2 > 0 && i 3 > 0 then {d with sizes := store d.sizes (n 0) ((i 2).toNat, (i 3).toNat)}
      else d
    | "request", "wl_surface", "set_buffer_scale" =>
      if i 0 > 0 then d.setGeometry id fun g => {g with scale := (i 0).toNat} else d
    | "request", "wl_surface", "set_buffer_transform" =>
      if i 0 >= 0 && i 0 <= 7 then d.setGeometry id fun g => {g with transform := (i 0).toNat}
      else d
    | "request", "wl_surface", "destroy" =>
      {d with geometries := d.geometries.filter (·.1 != id)}
    | "request", "wp_viewporter", "get_viewport" =>
      {d with viewports := store d.viewports (n 0) (n 1)}
    | "request", "wp_viewport", "set_source" => updateViewport d id (sourceRectangle m)
    | "request", "wp_viewport", "set_destination" => updateViewport d id (destinationSize m)
    | "request", "wp_viewport", "destroy" =>
      let next := updateViewport d id fun g =>
        {g with viewportDestination := none, viewportSource := none, sourceIsFractional := false}
      {next with viewports := next.viewports.filter (·.1 != id)}
    | _, _, _ => d
  w.withData next

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [managerInterface, lockInterface, surfaceInterface]
  traceInterfaces := ["wl_registry", "wl_output", "wl_shm_pool", "wp_viewporter", "wp_viewport"]
  rules
  decode
  decodeChoices
  observeRequest := inspectRequest
  observe := observeEvent
  validateEvent s m := do
    let e ← decodeEvent m
    match SessionLock.observe s.world e with
    | .ok _ => none
    | .error reason => some reason

end Wayland.SessionLock
