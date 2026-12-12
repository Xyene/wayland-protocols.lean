import Wayland.Proto.VirtualKeyboard
import Wayland.Replay

namespace Wayland.VirtualKeyboard

open Replay

private def knownArg (m : Message) (i : Nat) : Option Nat := do
  let known := (field (field m.raw "known") "args").getArr?.toOption
  let exact := (known.bind fun args => args[i]?).bind (·.getBool?.toOption)
  if exact == some false then none else nullable (m.arg i)

private def uintArg (m : Message) (i : Nat) : Option UInt32 := do
  let n ← knownArg m i
  if n < UInt32.size then some (UInt32.ofNat n) else none

private def decode (_ : KeyboardState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "zwp_virtual_keyboard_manager_v1", "create_virtual_keyboard" => do
    return .create (← knownArg m 0) (← knownArg m 1) .allowed
  | "zwp_virtual_keyboard_v1", "keymap" => do
    return .keymap (← uintArg m 0) .loaded
  | "zwp_virtual_keyboard_v1", "key" => do
    return .key (← uintArg m 0) (← uintArg m 1) (← uintArg m 2)
  | "zwp_virtual_keyboard_v1", "modifiers" => do
    return .modifiers ⟨← uintArg m 0, ← uintArg m 1, ← uintArg m 2, ← uintArg m 3⟩
  | _, _ => none

private def choices (s : KeyboardState) (m : Message) : List Op :=
  match decode s m [] with
  | some (op@(.create seat id _)) => [op, .create seat id .unauthorized]
  | some (op@(.keymap format _)) =>
    -- The harness keymap is a known xkb_v1 description with its exact size.
    if format.toNat == xkb && (field m.raw "keymap").getStr?.toOption != some "harness" then
      [op, .keymap format .fileUnverified]
    else []
  | _ => []

def protocol : Protocol Data Op where
  initial := {}
  interfaces := interfaces
  rules
  decode
  decodeChoices := choices

end Wayland.VirtualKeyboard
