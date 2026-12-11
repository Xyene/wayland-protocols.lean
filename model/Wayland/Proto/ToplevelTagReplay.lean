import Wayland.Proto.ToplevelTag
import Wayland.Replay

open Replay

namespace Wayland.ToplevelTag

def decode (_ : TagState) (m : Message) (_ : List Message) : Option Op := do
  if m.interface != managerInterface then none else do
    let field ← match m.name with
      | "set_toplevel_tag" => some Field.tag
      | "set_toplevel_description" => some Field.description
      | _ => none
    return .set field (← nullable (m.arg 0)) (← (m.arg 1).getStr?.toOption)

def afterRequest (before : TagState) (m : Message) (after : TagState) : TagState :=
  if m.interface == toplevelInterface && m.name == "destroy" then
    {after with world := retireMetadata before.world after.world m.object}
  else after

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [managerInterface]
  traceInterfaces := [toplevelInterface]
  rules
  decode
  afterRequest
  coverage m :=
    if m.interface == managerInterface &&
        ["set_toplevel_tag", "set_toplevel_description"].contains m.name then
      some "toplevelTag.targetOrTextEvidence"
    else none

end Wayland.ToplevelTag
