import Wayland.Combined

open Lean Wayland Replay

namespace Wayland.TextInput.ConformanceControls

private def manager := "zwp_text_input_manager_v3"
private def target := manager ++ ".destroy.retire_manager"

private def checkManagerTeardown : Option (List String × List Id) := do
  let p := Combined.protocol
  let connection : Message :=
    ⟨"connect", 0, 0, "", "", #[], none, none,
      Json.mkObj [("display", toJson (1 : Nat)), ("registry", toJson (2 : Nat))], none⟩
  let initial := Wayland.initial p.initial
  let start := {initial with world := observeConnect initial.world connection}
  let bind : Message := ⟨"bind", 1, 3, manager, "", #[], none, some 1, .null, none⟩
  let constructor := Action.core (.bind (globalObject bind) 1)
  let .ok next _ := applyRequest p start bind constructor | none
  let bound := finishRequest p start bind constructor next
  let destroy : Message := ⟨"request", 2, 3, manager, "destroy", #[], none, some 1, .null, none⟩
  let decision := requestDecision p bound destroy (.core .destroy)
  let .ok retired _ := resolve bound decision | none
  let final := finishRequest p bound destroy (.core .destroy) retired
  return (decision.clauses, final.world.live.map Prod.fst)

theorem managerTeardownHitsClause :
    checkManagerTeardown = some ([target], [2, 1]) := by decide

private def competingDecision : Option (List String × Option Id × Bool) := do
  let first : Id := 10
  let seat : Id := 3
  let app : App := {seat, version := 1, focus := some 13}
  let data : TextInput.Data := {
    apps := [(first, app), (11, app)]
    enabled := setOwner (fun _ => none) seat (some first)}
  let world := (Wayland.initial data).world
  let .accept next events _ clauses := appDecision ⟨world, 11, app⟩ (.appEnable true) | none
  return (clauses, next.data.enabled seat, events.isEmpty)

theorem competingEnableKeepsOwner :
    competingDecision = some ([competingEnable.id], some 10, true) := by decide

private def staleDecision : Option (List String × String) := do
  let method : Method := {seat := 3}
  let current := method.activate.finishEvents.finishEvents
  let .gap reason clauses := methodDecision ⟨Wayland.initial {}, 9, current⟩ (.methodCommit 1)
    | none
  return (clauses, reason.name)

theorem staleSerialHitsOpenResponse :
    staleDecision = some ([staleCommit.id], "textInput.staleMethodCommit") := by decide

#print axioms managerTeardownHitsClause
#print axioms competingEnableKeepsOwner
#print axioms staleSerialHitsOpenResponse

end Wayland.TextInput.ConformanceControls
