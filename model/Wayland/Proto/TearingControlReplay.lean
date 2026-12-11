import Wayland.Proto.TearingControl
import Wayland.Replay

open Replay

namespace Wayland.TearingControl

private def decode (_ : TState) (message : Message) (_ : List Message) : Option Op :=
  match message.interface, message.name with
  | "wp_tearing_control_manager_v1", "get_tearing_control" => do
    let control ← nullable (message.arg 0)
    let surface ← nullable (message.arg 1)
    return .getControl control surface
  | "wp_tearing_control_v1", "set_presentation_hint" =>
    (nullable (message.arg 0)).map Op.setHint
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decode

end Wayland.TearingControl
