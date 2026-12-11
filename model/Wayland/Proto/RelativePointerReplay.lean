import Wayland.Proto.RelativePointer
import Wayland.Replay

open Replay

namespace Wayland.RelativePointer

private def decode (_ : RelativeState) (m : Message) (_ : List Message) : Option Op :=
  if m.interface == managerIface && m.name == "get_relative_pointer" then
    some (.getRelativePointer (num (m.arg 0)) (num (m.arg 1)))
  else none

private def motion (m : Message) : Option Motion :=
  if m.interface == pointerIface && m.name == "relative_motion" then
    some (.relative_motion (UInt32.ofNat (num (m.arg 0))) (UInt32.ofNat (num (m.arg 1)))
      (Int32.ofInt (integer (m.arg 2))) (Int32.ofInt (integer (m.arg 3)))
      (Int32.ofInt (integer (m.arg 4))) (Int32.ofInt (integer (m.arg 5))))
  else none

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_seat", "wl_pointer"]
  rules
  decode
  observeRequest w m :=
    match m.interface, m.name with
    | "wl_seat", "get_pointer" => learnPointer w m.object (num (m.arg 0))
    | "wl_pointer", "release" => forgetPointer w m.object
    | _, _ => w
  validateEvent s m :=
    match motion m with
    | some e =>
      match observeMotion s m.object e with
      | .ok _ => none
      | .error reason => some reason
    | none => none
  observeClauses _ m :=
    -- Replay consults clause coverage after the stateful event validator succeeds.
    if (motion m).isSome then [focusedMotionClause.id] else []

end Wayland.RelativePointer
