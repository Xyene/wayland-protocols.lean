import Wayland.Proto.OutputPower
import Wayland.Replay

open Replay

namespace Wayland.OutputPower

def choices (s : PowerState) (m : Message) : List Op := Id.run do
  if m.interface == managerIface && m.name == "get_output_power" then
    let some child := nullable (m.arg 0) | return []
    let some output := nullable (m.arg 1) | return []
    if s.world.outputRemoved output then return [.getControl child output false]
    return [.getControl child output true, .getControl child output false]
  if m.interface == controlIface && m.name == "set_mode" then
    let some raw := nullable (m.arg 0) | return []
    let some control := s.world.data.controls m.object | return [.setMode raw true]
    let valid := (modeOf raw).isSome
    let active := control.status == .active
    if active && !valid then return [.setMode raw true]
    if !active && valid then return [.setMode raw false]
    if active && s.world.outputRemoved control.output then return [.setMode raw false]
    if active then return [.setMode raw true true, .setMode raw true, .setMode raw false]
    return [.setMode raw true, .setMode raw false]
  return []

private def signal (m : Message) : Option Signal :=
  match m.name with
  | "mode" => ((nullable (m.arg 0)).bind modeOf).map Signal.mode
  | "failed" => some .failed
  | _ => none

private def observeNotice (w : PowerWorld) (m : Message) : Except String (PowerWorld × List String) := do
  if m.interface != controlIface then return (w, [])
  let some notice := signal m | throw "outputPower.unknownNotice"
  let (next, id) ← observe w m.object notice
  return (next, [id])

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_output", "wl_registry"]
  rules
  decodeChoices := choices
  observe w m := ((observeNotice w m).toOption.map Prod.fst).getD w
  observeClauses w m := ((observeNotice w m).toOption.map Prod.snd).getD []
  validateEvent s m := match observeNotice s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.OutputPower
