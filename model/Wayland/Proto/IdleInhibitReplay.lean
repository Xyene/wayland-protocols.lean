import Wayland.Proto.IdleInhibit
import Wayland.Replay

open Replay

namespace Wayland.IdleInhibit

private def decode (_ : InhibitState) (m : Message) (_ : List Message) : Option Op := do
  if m.interface == managerInterface && m.name == "create_inhibitor" then
    return .create (← nullable (m.arg 0)) (← nullable (m.arg 1))
  else none

private def requestClauses (w : InhibitWorld) (m : Message) : List String :=
  if m.interface == "wl_surface" && m.name == "destroy" &&
      w.data.surfaces.any (fun entry => entry.2 == m.object && surfaceRetired w entry.1) then
    [surfaceDestroyed.id]
  else []

def protocol : Protocol Data Op where
  initial := {}
  interfaces := IdleInhibit.interfaces
  rules
  decode
  observeRequestClauses := requestClauses
  coverage m :=
    if m.interface == managerInterface && m.name == "create_inhibitor" then
      some "idle inhibitor ID or surface incarnation unavailable"
    else none

end Wayland.IdleInhibit
