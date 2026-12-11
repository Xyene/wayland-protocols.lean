import Wayland.Proto.VirtualPointer
import Wayland.Replay

open Replay

namespace Wayland.VirtualPointer

private def binding (m : Message) (index : Nat) : Binding :=
  match m.args[index]? with
  | some .null => .omitted
  | some value => (value.getNat?.toOption.map Binding.object).getD .opaque
  | none => .opaque

private def decodePointer (m : Message) : Option PointerRequest := do
  let u index := UInt32.ofNat (num (m.arg index))
  let i index := Int32.ofInt (integer (m.arg index))
  match m.name with
  | "motion" => some (.motion (u 0) (i 1) (i 2))
  | "motion_absolute" => some (.motion_absolute (u 0) (u 1) (u 2) (u 3) (u 4))
  | "button" => some (.button (u 0) (u 1) (u 2))
  | "axis" => some (.axis (u 0) (u 1) (i 2))
  | "frame" => some .frame
  | "axis_source" => some (.axis_source (u 0))
  | "axis_stop" => some (.axis_stop (u 0) (u 1))
  | "axis_discrete" => some (.axis_discrete (u 0) (u 1) (i 2) (i 3))
  | _ => none

private def decode (_ : VPState) (m : Message) (_ : List Message) : Option Op :=
  if m.interface == managerIface then
    match m.name with
    | "create_virtual_pointer" => some (.create (binding m 0) (num (m.arg 1)))
    | "create_virtual_pointer_with_output" =>
      some (.createWithOutput (binding m 0) (binding m 1) (num (m.arg 2)))
    | _ => none
  else if m.interface == pointerIface then (decodePointer m).map .pointer
  else none

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_seat", "wl_output"]
  rules
  decode

end Wayland.VirtualPointer
