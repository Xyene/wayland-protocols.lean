import Wayland.Proto.SinglePixelBuffer
import Wayland.Replay

open Replay

namespace Wayland.SinglePixelBuffer

private def colorComponent (m : Message) (index : Nat) : Option UInt32 := do
  let value ← nullable (m.arg index)
  if value < UInt32.size then some (UInt32.ofNat value) else none

private def decode (_ : BufferState) (m : Message) (_ : List Message) : Option Op := do
  if m.interface == managerInterface && m.name == "create_u32_rgba_buffer" then
    let buffer ← nullable (m.arg 0)
    let red ← colorComponent m 1
    let green ← colorComponent m 2
    let blue ← colorComponent m 3
    let alpha ← colorComponent m 4
    return .create buffer ⟨red, green, blue, alpha⟩
  else none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [managerInterface]
  rules
  decode
  coverage m :=
    if m.interface == managerInterface && m.name == "create_u32_rgba_buffer" then
      some "single-pixel buffer ID or RGBA component unavailable"
    else none

end Wayland.SinglePixelBuffer
