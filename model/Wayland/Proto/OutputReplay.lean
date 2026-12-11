import Wayland.Proto.Output
import Wayland.Replay

open Replay

namespace Wayland.Output

private def decode (_ : OutputState) (m : Message) (_ : List Message) : Option Op := do
  if m.interface == managerIface && m.name == "get_xdg_output" then
    return .getLogical (← nullable (m.arg 0)) (← nullable (m.arg 1))
  else none

private def word (m : Message) (i : Nat) : Int32 := Int32.ofInt (integer (m.arg i))

private def exactString (m : Message) : Bool :=
  let fields := (field (field m.raw "known") "args").getArr?.toOption
  ((fields.bind (·[0]?)).bind (·.getBool?.toOption)).getD true

private def coreEvent (m : Message) : Option Wire.wl_output.Event :=
  match m.name with
  | "geometry" => some (.geometry (word m 0) (word m 1) (word m 2) (word m 3) (word m 4)
      (str (m.arg 5)) (str (m.arg 6)) (word m 7))
  | "mode" => some (.mode (UInt32.ofNat (num (m.arg 0))) (word m 1) (word m 2) (word m 3))
  | "scale" => some (.scale (word m 0))
  | "name" => some (.name (str (m.arg 0)))
  | "description" => some (.description (str (m.arg 0)))
  | "done" => some .done
  | _ => none

private def logicalEvent (m : Message) : Option Wire.zxdg_output_v1.Event :=
  match m.name with
  | "logical_position" => some (.logical_position (word m 0) (word m 1))
  | "logical_size" => some (.logical_size (word m 0) (word m 1))
  | "name" => some (.name (str (m.arg 0)))
  | "description" => some (.description (str (m.arg 0)))
  | "done" => some .done
  | _ => none

private def observeCore (w : OutputWorld) (m : Message) : Except String (OutputWorld × List String) := do
  let some binding := w.data.outputs.lookup m.object |
    throw "output.unknownCoreBinding"
  let some evt := coreEvent m | throw "output.unknownCoreEvent"
  let c : CoreSeen := ⟨w, m.object, binding, evt, exactString m⟩
  let some clause := coreClauses.find? (fun clause => clause.test c) |
    throw s!"output.invalidCoreEvent.{m.name}"
  let extra := if m.name == "done" &&
      w.data.logical.any (fun (_, child) => publishLogicalV3.test (m.object, child)) then
    [publishLogicalV3.id] else []
  return (clause.effect c, clause.id :: extra)

private def observeLogical (w : OutputWorld) (m : Message) : Except String (OutputWorld × List String) := do
  let some binding := w.data.logical.lookup m.object |
    throw "output.unknownLogicalBinding"
  let some evt := logicalEvent m | throw "output.unknownLogicalEvent"
  let c : LogicalSeen := ⟨w, m.object, binding, evt, exactString m⟩
  let some clause := logicalClauses.find? (fun clause => clause.test c) |
    throw s!"output.invalidLogicalEvent.{m.name}"
  return (clause.effect c, [clause.id])

private def observeMessage (w : OutputWorld) (m : Message) : Except String (OutputWorld × List String) :=
  if m.interface == outputIface then observeCore w m
  else if m.interface == logicalIface then observeLogical w m
  else if m.interface == "wl_registry" && m.name == "global_remove" then
    let name := num (m.arg 0)
    let ids := if globalRemoved.test (w, name) then [globalRemoved.id] else []
    .ok (globalRemoved.effect (w, name), ids)
  else .ok (w, [])

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_registry"]
  rules
  decode
  observeRequest w m :=
    if m.tag == "bind" && m.interface == outputIface then
      m.globalKey.elim w (learnGlobal w m.object)
    else w
  observe w m := (observeMessage w m).toOption.map Prod.fst |>.getD w
  observeClauses w m := (observeMessage w m).toOption.map Prod.snd |>.getD []
  validateEvent s m := match observeMessage s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.Output
