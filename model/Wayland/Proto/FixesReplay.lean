import Wayland.Proto.Fixes
import Wayland.Replay

open Replay

namespace Wayland.Fixes

private def registryRemoval (m : Message) : Option Nat :=
  if m.interface == registryInterface && m.name == "global_remove" then nullable (m.arg 0)
  else none

private def decode (_ : FState) (m : Message) (_ : List Message) : Option Op := do
  if m.interface != interface || m.name != "destroy_registry" then none else
    let notice := do
      let display ← nullable (field m.raw "display")
      let wire ← nullable (field m.raw "registry_wire")
      some (display, wire)
    some (.destroyRegistry (nullable (m.arg 0)) notice)

private def decodeChoices (s : FState) (m : Message) : List Op :=
  if m.interface != interface || m.name != "ack_global_remove" then [] else
    let registry := nullable (m.arg 0)
    let name := num (m.arg 1)
    let invalid := Op.acknowledge registry name false
    let context : Acknowledgment := ⟨s.world, m.object, registry, name, false⟩
    -- The server can remove a global before delivering the notification.
    -- The complete removal of a global visible to other clients is unobserved.
    if ackSupported context && liveRegistry s.world registry then
      [invalid, .acknowledge registry name true]
    else [invalid]

private def validateBind (m : Message) : Option (Decision Data) := do
  if m.tag != "bind" || m.interface != interface then none else
    let version ← m.version
    let offered ← nullable (field m.raw "advertised_version")
    let context := (version, offered)
    if bindVersionUnsupported.test context then some (Decision.ofClause bindVersionUnsupported context)
    else none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [interface]
  traceInterfaces := [registryInterface, displayInterface]
  rules
  decode
  decodeChoices
  beforeRequest _ m := validateBind m
  observe w m := (registryRemoval m).elim w (fun name => removal.effect (w, name))
  observeClauses w m := if (registryRemoval m).isSome && w.data.versions.any (·.2 ≥ 2) then [removal.id] else []

end Wayland.Fixes
