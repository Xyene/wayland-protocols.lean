import Wayland.Proto.KeyboardShortcutsInhibit
import Wayland.Replay

open Replay

namespace Wayland.KeyboardShortcutsInhibit

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op := do
  if m.interface == managerInterface && m.name == "inhibit_shortcuts" then
    return .inhibit (← nullable (m.arg 0)) (← nullable (m.arg 1)) (← nullable (m.arg 2))
  else none

private def notice (m : Message) : Option Notice :=
  if m.interface != inhibitorInterface then none
  else match m.name with
    | "active" => some .active
    | "inactive" => some .inactive
    | _ => none

private def observation (w : World Data) (m : Message) : Option Observation :=
  (notice m).map (fun signal => ⟨w, m.object, signal⟩)

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_seat", "wl_keyboard"]
  rules
  decode
  observe w m := ((observation w m).bind observeNotice).getD w
  observeClauses w m := ((observation w m).bind observationClause).toList.map (·.id)
  validateEvent s m :=
    if let some c := observation s.world m then
      if (observationClause c).isNone then some "shortcut inhibitor notice without a known live association"
      else none
    else none

end Wayland.KeyboardShortcutsInhibit
