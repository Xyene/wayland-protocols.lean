import Wayland.Proto.SecurityContext
import Wayland.Replay

namespace Wayland.SecurityContext

open Replay

private def setters : String → Option Field
  | "set_sandbox_engine" => some .sandboxEngine
  | "set_app_id" => some .appId
  | "set_instance_id" => some .instanceId
  | _ => none

private def choices (s : ContextState) (m : Message) : List Op := Id.run do
  if m.interface == manager && m.name == "create_listener" then
    let some child := nullable (m.arg 0) | return []
    let ordinary := [.create child false true, .create child false false]
    let nested := [.create child true true, .create child true false, .create child true false true]
    return match s.world.data.originSandboxed with
      | some false => ordinary
      | some true => nested
      | none => ordinary ++ nested
  if m.interface != contextInterface then return []
  if m.name == "commit" then return [.commit]
  let some field := setters m.name | return []
  let some value := (m.arg 0).getStr?.toOption | return []
  let ordinary := [.setMetadata field value]
  if (context s.world m.object).any (fun c => c.committed && (c.metadata.read field).isSome) then
    return ordinary ++ [.setMetadata field value true]
  return ordinary

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decodeChoices := choices

end Wayland.SecurityContext
