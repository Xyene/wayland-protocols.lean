import Wayland.ComposedTestGen

open Lean Replay Wayland.Conformance Wayland.ConformanceReplay

namespace Wayland.Output.ConformanceControls

private def connect : Message := {
  tag := "connect", op := 0, object := 0, interface := "", name := "", args := #[],
  seat := none, version := none,
  raw := Json.mkObj [("display", toJson (1 : Nat)), ("registry", toJson (2 : Nat))]
}

private def bind (op id : Nat) (iface : String) (version : Nat) : Message :=
  ⟨"bind", op, id, iface, "", #[], none, some version, .null, none⟩

private def request (op id : Nat) (iface name : String) (version : Nat)
    (args : Array Json := #[]) : Message :=
  ⟨"request", op, id, iface, name, args, none, some version, .null, none⟩

private def event (op id : Nat) (iface name : String) (args : Array Json := #[]) : Message :=
  ⟨"event", op, id, iface, name, args, none, none, .null, none⟩

private def sync (op : Nat) : Message :=
  ⟨"sync", op, 0, "", "", #[], none, none, .null, none⟩

private def coreDone : Message := event 5 3 outputIface "done"

private def plan (legacyDone : Bool) : List Message :=
  let name := toJson "HEADLESS-1"
  let initial := [connect, bind 1 3 outputIface 4, bind 2 4 managerIface 3,
    event 3 3 outputIface "geometry"
      #[toJson (0 : Int), toJson (0 : Int), toJson (0 : Int), toJson (0 : Int),
        toJson (0 : Int), toJson "headless", toJson "headless", toJson (0 : Int)],
    event 3 3 outputIface "mode" #[toJson (1 : Nat), toJson (1280 : Int),
      toJson (800 : Int), toJson (60000 : Int)],
    event 3 3 outputIface "name" #[name], {coreDone with op := 3}, sync 3,
    request 4 4 managerIface "get_xdg_output" 3 #[toJson (5 : Nat), toJson (3 : Nat)],
    event 5 5 logicalIface "logical_position" #[toJson (0 : Int), toJson (0 : Int)],
    event 5 5 logicalIface "logical_size" #[toJson (1280 : Int), toJson (800 : Int)],
    event 5 5 logicalIface "name" #[name]]
  let optional := if legacyDone then [event 5 5 logicalIface "done"] else []
  initial ++ optional ++ [coreDone, sync 5, request 6 5 logicalIface "destroy" 3,
    request 7 4 managerIface "destroy" 3, request 8 3 outputIface "release" 4, sync 9]

private def covers (legacyDone : Bool) (clause : String) : Bool :=
  (frontierAfter (machine Combined.protocol) 128 (plan legacyDone)).edges.any fun (path, finish) =>
    finish.state.world.live.map Prod.fst == [2, 1] &&
      path.any fun segment => segment.moves.any fun
        | .observe 5 _ clauses => clauses.contains clause
        | _ => false

set_option maxRecDepth 4096 in
set_option maxHeartbeats 1000000 in
theorem sourceDonePublishes :
    covers false "zxdg_output_v1.wl_output_done.publish" = true := by
  decide

set_option maxRecDepth 4096 in
set_option maxHeartbeats 1000000 in
theorem deprecatedDoneIsAllowed :
    covers true "zxdg_output_v1.done.accept_deprecated" = true := by
  decide

#print axioms sourceDonePublishes
#print axioms deprecatedDoneIsAllowed

end Wayland.Output.ConformanceControls
