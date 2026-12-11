import Wayland.Proto.Workspace
import Wayland.Replay

open Replay

namespace Wayland.Workspace

private def decode (_ : WState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "ext_workspace_manager_v1", "commit" => some .commit
  | "ext_workspace_manager_v1", "stop" => some .stop
  | "ext_workspace_group_handle_v1", "create_workspace" => some (.create (str (m.arg 0)))
  | "ext_workspace_handle_v1", "activate" => some .activate
  | "ext_workspace_handle_v1", "deactivate" => some .deactivate
  | "ext_workspace_handle_v1", "assign" => (nullable (m.arg 0)).map .assign
  | "ext_workspace_handle_v1", "remove" => some .remove
  | _, _ => none

private def exactString (m : Message) : Option String := do
  let flags ← (field (field m.raw "known") "args").getArr?.toOption
  let arg ← flags[0]?
  if arg.getBool?.toOption == some true then (m.arg 0).getStr?.toOption else none

private def countCoordinates (m : Message) : Option Coordinates := do
  let bytes ← (m.arg 0).getStr?.toOption
  if !bytes.startsWith "array[" || !bytes.endsWith "]" then none else do
    let length ← ((bytes.drop 6).dropEnd 1).toString.toNat?
    if length % 4 == 0 then some (.dimensions (length / 4)) else none

def decodeEvent (m : Message) : Option Seen :=
  let id := m.object
  let reference := nullable (m.arg 0)
  match m.interface, m.name with
  | "ext_workspace_manager_v1", "workspace_group" => reference.map (.announceGroup id)
  | "ext_workspace_manager_v1", "workspace" => reference.map (.announceWorkspace id)
  | "ext_workspace_manager_v1", "done" => some (.done id)
  | "ext_workspace_manager_v1", "finished" => some (.finished id)
  | "ext_workspace_group_handle_v1", "capabilities" => reference.map (.groupCapabilities id)
  | "ext_workspace_group_handle_v1", "output_enter" => reference.map (.outputEnter id)
  | "ext_workspace_group_handle_v1", "output_leave" => reference.map (.outputLeave id)
  | "ext_workspace_group_handle_v1", "workspace_enter" => reference.map (.workspaceEnter id)
  | "ext_workspace_group_handle_v1", "workspace_leave" => reference.map (.workspaceLeave id)
  | "ext_workspace_group_handle_v1", "removed" => some (.groupRemoved id)
  | "ext_workspace_handle_v1", "id" => some (.stableId id (exactString m))
  | "ext_workspace_handle_v1", "name" => (m.arg 0).getStr?.toOption.map (.name id)
  | "ext_workspace_handle_v1", "coordinates" => (countCoordinates m).map (.coordinates id)
  | "ext_workspace_handle_v1", "state" => reference.map (.state id)
  | "ext_workspace_handle_v1", "capabilities" => reference.map (.workspaceCapabilities id)
  | "ext_workspace_handle_v1", "removed" => some (.workspaceRemoved id)
  | _, _ => none

def observeMessage (w : WWorld) (m : Message) : Except String (WWorld × List String) := do
  if !interfaces.contains m.interface then return (w, [])
  let some event := decodeEvent m | throw s!"workspace.unresolvedEvent.{m.name}"
  let (after, id) ← observe w event
  return (after, [id])

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decode
  observe w m := (observeMessage w m).toOption.map Prod.fst |>.getD w
  observeClauses w m := (observeMessage w m).toOption.map Prod.snd |>.getD []
  validateEvent s m :=
    match observeMessage s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.Workspace
