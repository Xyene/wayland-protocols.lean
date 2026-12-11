import Wayland.Proto.ContentType
import Wayland.Replay

open Replay

namespace Wayland.ContentType

private def decode (_ : CState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wp_content_type_manager_v1", "get_surface_content_type" =>
    return .getContentType (← nullable (m.arg 0)) (← nullable (m.arg 1))
  | "wp_content_type_v1", "set_content_type" => do
    let value ← nullable (m.arg 0)
    if value ≤ 4294967295 then some (.setContentType (UInt32.ofNat value)) else none
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := interfaces
  rules
  decode

end Wayland.ContentType
