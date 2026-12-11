import Wayland.Proto.XdgForeign
import Wayland.Replay

open Replay

namespace Wayland.XdgForeign

private def decode (_ : ForeignState) (m : Message) (_ : List Message) : Option Op := do
  let (v, kind) ← findResource m.interface
  match kind with
  | .exporter =>
    if m.name == v.exportRequest then
      some (.exportSurface (num (m.arg 0)) (num (m.arg 1)) .currentBase)
    else none
  | .imported =>
    if m.name == "set_parent_of" then some (.setParentOf (num (m.arg 0))) else none
  | _ => none

private def decodeChoices (s : ForeignState) (m : Message) : List Op := Id.run do
  let some (v, kind) := findResource m.interface | return []
  let newId := num (m.arg 0)
  match kind with
  | .exporter =>
    if m.name != v.exportRequest then return []
    let surface := num (m.arg 1)
    let some wl := s.world.surface surface | return []
    if legacyExportScopeOpen v (surfaceClass s surface wl) then
      return [.exportSurface newId surface .currentBase, .exportSurface newId surface .legacyRole]
    return []
  | .importer =>
    if m.name != v.importRequest then return []
    let .ok handle := (m.arg 1).getStr? | return []
    return (s.world.data.allowedOrigins v handle).map (Op.importHandle newId handle)
  | _ => return []

private def decodeEvent (m : Message) : Option ServerEvent := do
  let (v, kind) ← findResource m.interface
  match kind, m.name with
  | .exported, "handle" => (m.arg 0).getStr?.toOption.map (.handle v m.object)
  | .imported, "destroyed" => some (.destroyed v m.object)
  | _, _ => none

private def observeEvent (w : ForeignWorld) (m : Message) : Except String (Data × List String) := do
  let some e := decodeEvent m | return (w.data, [])
  let (next, clause) ← observe w.data e
  return (next, [clause])

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["xdg_wm_base", "xdg_surface", "xdg_toplevel"]
  rules
  decode
  decodeChoices
  afterRequest _ m after :=
    if m.name == "destroy" && ["wl_surface", "xdg_toplevel", "xdg_popup"].contains m.interface then
      after.withData (after.world.data.retire m.object)
    else after
  observe w m := (observeEvent w m).toOption.elim w (fun (data, _) => w.withData data)
  observeClauses w m := (observeEvent w m).toOption.elim [] (·.2)
  validateEvent s m := match observeEvent s.world m with
    | .ok _ => none
    | .error reason => some reason
  cancelOn m e :=
    m.name == "handle" && revisions.any (·.exported == m.interface) && subject e == some m.object

end Wayland.XdgForeign
