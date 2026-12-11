import Wayland.Proto.Screencopy
import Wayland.Replay

open Lean Replay

namespace Wayland.Screencopy

private def copyArgs (m : Message) : Option (Id × Bool) := do
  if m.interface != frameInterface || !["copy", "copy_with_damage"].contains m.name then none
  else
    let buffer ← nullable (m.arg 0)
    return (buffer, m.name == "copy_with_damage")

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op := do
  if m.interface == managerInterface && ["capture_output", "capture_output_region"].contains m.name then
    let frame ← nullable (m.arg 0)
    let overlay ← (m.arg 1).getInt?.toOption
    let output ← nullable (m.arg 2)
    if m.name == "capture_output_region" then
      let x ← (m.arg 3).getInt?.toOption
      let y ← (m.arg 4).getInt?.toOption
      let width ← (m.arg 5).getInt?.toOption
      let height ← (m.arg 6).getInt?.toOption
      return .capture frame overlay output (some ⟨x, y, width, height⟩)
    else return .capture frame overlay output none
  else
    let (buffer, damaged) ← copyArgs m
    return .copy buffer damaged false

private def choices (s : State Data) (m : Message) : List Op := Id.run do
  let some (buffer, damaged) := copyArgs m | return []
  let some frame := s.world.data.frames.lookup m.object | return []
  if damaged && frame.version < 2 then return []
  if !((frame.phase == .offered || frame.phase.used) &&
      compatibility s.world frame buffer != .compatible) then return []
  return [.copy buffer damaged false, .copy buffer damaged true]

private def signal (m : Message) : Option Signal := do
  let arg n := nullable (m.arg n)
  match m.name with
  | "buffer" => return .shm ⟨← arg 0, ← arg 1, ← arg 2, ← arg 3⟩
  | "linux_dmabuf" => return .dma ⟨← arg 0, ← arg 1, ← arg 2⟩
  | "buffer_done" => return .bufferDone
  | "flags" => return .flags (← arg 0)
  | "damage" =>
    if (List.range 4).all (fun n => (arg n).isSome) then some .damage else none
  | "ready" => return .ready ⟨← arg 0, ← arg 1, ← arg 2⟩
  | "failed" => return .failed
  | _ => none

private def observeFrame (w : World Data) (m : Message) :
    Except String (World Data × String) := do
  let some event := signal m | throw "screencopy.incompleteFrameEvent"
  Screencopy.observe w m.object event

private def bufferEvidence (w : World Data) (m : Message) : World Data := Id.run do
  if m.interface == "wl_shm_pool" && m.name == "create_buffer" then
    let some object := nullable (m.arg 0) | return w
    let some width := nullable (m.arg 2) | return w
    let some height := nullable (m.arg 3) | return w
    let some stride := nullable (m.arg 4) | return w
    let some format := nullable (m.arg 5) | return w
    if width == 0 || height == 0 || stride == 0 then return w
    return w.withData (w.data.observeShmBuffer object ⟨format, width, height, stride⟩)
  if m.interface == "wl_buffer" && m.name == "destroy" then
    return w.withData (w.data.forgetBuffer m.object)
  return w

def protocol : Protocol Data Op where
  initial := {}
  interfaces := interfaces
  traceInterfaces := ["wl_output", "wl_shm_pool", "wl_buffer"]
  rules
  decode
  decodeChoices := choices
  observeRequest := bufferEvidence
  observe w m :=
    if m.interface != frameInterface then w
    else ((observeFrame w m).toOption.map Prod.fst).getD w
  observeClauses w m :=
    if m.interface != frameInterface then []
    else ((observeFrame w m).toOption.map Prod.snd).toList
  validateEvent s m :=
    if m.interface != frameInterface then none
    else match observeFrame s.world m with
      | .ok _ => none
      | .error reason => some reason

end Wayland.Screencopy
