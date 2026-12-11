import Wayland.Proto.AlphaModifier
import Wayland.Replay

open Replay

namespace Wayland.AlphaModifier

private def decode (_ : AState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wp_alpha_modifier_v1", "get_surface" => do
    let object ← nullable (m.arg 0)
    let surface ← nullable (m.arg 1)
    return .getSurface object surface
  | "wp_alpha_modifier_surface_v1", "set_multiplier" => do
    let value ← nullable (m.arg 0)
    if value ≤ defaultMultiplier then some (.setMultiplier (UInt32.ofNat value)) else none
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := interfaces
  rules
  decode

end Wayland.AlphaModifier
