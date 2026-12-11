import Wayland.Proto.FractionalScale
import Wayland.Replay

open Lean Replay

namespace Wayland.FractionalScale

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op := do
  if m.interface == managerInterface && m.name == "get_fractional_scale" then
    let object ← nullable (m.arg 0)
    let surface ← nullable (m.arg 1)
    return .get object surface
  else none

private def preference (w : World Data) (m : Message) : Option Preference := do
  if m.interface == scaleInterface && m.name == "preferred_scale" then
    let numerator ← nullable (m.arg 0)
    return ⟨w, m.object, numerator⟩
  else none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := interfaces
  rules
  decode
  observe w m := ((preference w m).bind observePreferred).getD w
  observeClauses w m :=
    if (preference w m).any preferredScale.test then [preferredScale.id] else []
  validateEvent s m :=
    if m.interface == scaleInterface && m.name == "preferred_scale" &&
        !((preference s.world m).any preferredScale.test) then
      some "fractional-scale suggestion without a known live surface association"
    else none

end Wayland.FractionalScale
