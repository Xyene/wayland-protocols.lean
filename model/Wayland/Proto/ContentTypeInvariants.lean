import Wayland.Proto.ContentTypeReplay
import Wayland.Proto.SubsurfaceReplay

namespace Wayland.ContentType

inductive Reachable : CState → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s request = .ok next events → Reachable next

theorem uniqueAssociations (s : CState) :
    (s.world.data.associations.map Prod.fst).Nodup ∧
      (s.world.data.associations.map Prod.snd).Nodup :=
  ⟨s.world.data.uniqueObjects, s.world.data.uniqueSurfaces⟩

theorem bindingPartition (c : Binding) :
    (bindManager.Enabled c ∧ ¬ unsupportedBind.Enabled c) ∨
      (unsupportedBind.Enabled c ∧ ¬ bindManager.Enabled c) := by
  by_cases h : c.version = Wire.wp_content_type_manager_v1.version <;>
    simp [bindManager, unsupportedBind, Clause.Enabled, Guard.ofDecidable, h]

theorem constructorPartition (c : Construction) :
    (duplicate.Enabled c ∧ ¬ construct.Enabled c) ∨
      (construct.Enabled c ∧ ¬ duplicate.Enabled c) := by
  cases h : c.world.data.hasSurface c.surface <;>
    simp [duplicate, construct, Clause.Enabled, Guard.ofBool, h]

theorem exactlyOneChildClause (c : ChildContext) :
    (Clause.active childClauses .effect [] c).length = 1 := by
  have effectPhase : (Phase.effect == Phase.effect) = true := rfl
  rcases c with ⟨w, child, surface, request⟩
  cases present : w.surface surface <;> cases request
  all_goals simp [Clause.active, Clause.test, childClauses, ChildContext.setValue, List.filter_cons,
    stageType, unknownType, resetType, ignoreInert, destroyInert, Guard.ofBool, present, effectPhase]
  case some.setType value => cases known : knownType value <;> simp [known]

theorem setTypePreservesCurrent (wl : Surface) (value : Nat) :
    currentContentType (wl.setPendingProperty (.contentType value)) = currentContentType wl := rfl

theorem setTypeReplacesPending (wl : Surface) (value : Nat) :
    pendingContentType (wl.setPendingProperty (.contentType value)) = some value := rfl

theorem commitAppliesStagedType (wl : Surface) (value : Nat) :
    currentContentType (wl.setPendingProperty (.contentType value)).commit = value ∧
      pendingContentType (wl.setPendingProperty (.contentType value)).commit = none := ⟨rfl, rfl⟩

theorem managerDestroyFramesChildren (s : CState) (manager : Id) :
    ∃ next, rules s manager (.foreign managerInterface) (.core .destroy) =
      some (.accept next [] none [destroyManager.id]) ∧ next.data = s.world.data :=
  ⟨s.world.kill manager, rfl, rfl⟩

theorem privateRulesFrame {id : Id}
    (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

private def runRequests (s : CState) : List (Request Op) → Option CState
  | [] => some s
  | req :: rest => match Wayland.step rules s req with
    | .ok next _ => runRequests next rest
    | _ => none

private theorem prefixReachable (start : Reachable s) (accepted : runRequests s requests = some next) :
    Reachable next := by
  induction requests generalizing s with
  | nil => cases accepted; exact start
  | cons _ _ ih =>
    simp only [runRequests] at accepted
    split at accepted
    · rename_i _ _ step
      exact ih (.request start step) accepted
    all_goals contradiction

private def surface : Id := 5
private def child : Id := 6
private def replacement : Id := 8
private def create (manager object : Id) : Request Op :=
  ⟨manager, managerInterface, .protocol (.getContentType object surface)⟩
private def destroy (object : Id) (iface : String) : Request Op := ⟨object, iface, .core .destroy⟩
private def commit (object : Id) : Request Op := ⟨object, "wl_surface", .core .commit⟩
private def change (object : Id) (value : UInt32) : Request Op :=
  ⟨object, contentInterface, .protocol (.setContentType value)⟩

private def setup : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨4, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨7, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨3, "wl_compositor", .core (.createSurface surface)⟩,
   create 4 child]

private def initial : CState := Wayland.initial {}
private def associated : CState := (runRequests initial setup).getD initial
private theorem associatedReachable : Reachable associated :=
  prefixReachable Reachable.initial (requests := setup) rfl

theorem duplicateAcrossManagers :
    ∃ s, Reachable s ∧ Wayland.step rules s (create 7 replacement) =
      .protocolError ⟨7, managerInterface, 0⟩ :=
  ⟨associated, associatedReachable, rfl⟩

theorem unlistedTypeReachable :
    ∃ s, Reachable s ∧ Wayland.step rules s (change child 4) =
      .unspecified {name := "contentType.unlistedType"} :=
  ⟨associated, associatedReachable, rfl⟩

private def orphan : CState :=
  (runRequests associated [destroy surface "wl_surface"]).getD initial
private def retired : CState :=
  (runRequests orphan [destroy child contentInterface]).getD initial

theorem surfaceRetirementMakesChildInert :
    Reachable orphan ∧ Reachable retired ∧
      orphan.world.surface surface = none ∧
      (orphan.world.get child).map Object.iface = some contentInterface ∧
      Wayland.step rules orphan (change child 4) = .ok orphan [] ∧
      retired.world.get child = none ∧ retired.world.data.surfaceOf child = none := by
  have removed := prefixReachable associatedReachable
    (requests := [destroy surface "wl_surface"]) (next := orphan) rfl
  exact ⟨removed, prefixReachable removed (requests := [destroy child contentInterface]) rfl,
    rfl, rfl, rfl, rfl, rfl⟩

private def current (s : CState) : Option Nat := (s.world.surface surface).map currentContentType
private def pending (s : CState) : Option Nat := (s.world.surface surface).bind pendingContentType
private def managerDestroyed : List (Request Op) := [destroy 4 managerInterface, change child 2, commit surface]
private def changed : CState := (runRequests associated managerDestroyed).getD initial
private def recreate : List (Request Op) := [destroy child contentInterface, create 7 replacement]
private def recreated : CState := (runRequests changed recreate).getD initial
private def reset : CState := (runRequests recreated [commit surface]).getD initial

theorem destructionStagesResetThroughReplacement :
    Reachable changed ∧ Reachable recreated ∧ Reachable reset ∧ current changed = some 2 ∧
      current recreated = some 2 ∧ pending recreated = some defaultContentType ∧
      current reset = some defaultContentType ∧
      recreated.world.data.surfaceOf child = none ∧
      recreated.world.data.surfaceOf replacement = some surface ∧
      recreated.roles surface = none := by
  have changedReachable := prefixReachable associatedReachable
    (requests := managerDestroyed) (next := changed) rfl
  have recreatedReachable := prefixReachable changedReachable (requests := recreate) (next := recreated) rfl
  exact ⟨changedReachable, recreatedReachable,
    prefixReachable recreatedReachable (requests := [commit surface]) rfl,
    rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

private def shared := (Subsurface.protocol.scoped fun s _ wl =>
  wl.roleObject.any fun id => (s.world.get id).any (·.iface == "wl_subsurface")).product protocol.scoped

private abbrev SharedOp := Sum Subsurface.Op Op
private abbrev SharedState := State (Subsurface.Data × Data)

private def liftRequest (r : Request Op) : Request SharedOp :=
  let action := match r.action with
    | .core op => .core op
    | .protocol op => .protocol (.inr op)
  {r with action}

private def runShared (s : SharedState) : List (Request SharedOp) → Option SharedState
  | [] => some s
  | r :: rest => match Wayland.step shared.rules s r with
    | .ok next _ =>
      let name := match r.action with | .core .commit => "commit" | _ => ""
      let msg : Replay.Message := ⟨"request", 0, r.object, r.interface, name, #[], none, none, .null, none⟩
      runShared (shared.afterRequest s msg next) rest
    | _ => none

private def sharedPrefix : List (Request SharedOp) :=
  setup.map liftRequest ++
    [⟨10, "wl_subcompositor", .core (.bind (.foreign "wl_subcompositor") 1)⟩,
     ⟨3, "wl_compositor", .core (.createSurface 11)⟩,
     ⟨10, "wl_subcompositor", .protocol (.inl (.getSubsurface 12 surface 11))⟩,
     liftRequest (change child 1), liftRequest (commit surface), liftRequest (change child 2)]

private def sharedInitial := Wayland.initial shared.initial
private def cached := (runShared sharedInitial sharedPrefix).getD sharedInitial
private def applied := (runShared cached [liftRequest (commit 11)]).getD sharedInitial

theorem synchronizedCommitSnapshotsContentType :
    runShared sharedInitial sharedPrefix = some cached ∧
      runShared cached [liftRequest (commit 11)] = some applied ∧
      (cached.world.surface surface).map currentContentType = some defaultContentType ∧
      (cached.world.surface surface).bind pendingContentType = some 2 ∧
      (applied.world.surface surface).map currentContentType = some 1 ∧
      (applied.world.surface surface).bind pendingContentType = some 2 :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩

#print axioms uniqueAssociations
#print axioms bindingPartition
#print axioms constructorPartition
#print axioms exactlyOneChildClause
#print axioms setTypePreservesCurrent
#print axioms setTypeReplacesPending
#print axioms commitAppliesStagedType
#print axioms managerDestroyFramesChildren
#print axioms privateRulesFrame
#print axioms duplicateAcrossManagers
#print axioms unlistedTypeReachable
#print axioms surfaceRetirementMakesChildInert
#print axioms destructionStagesResetThroughReplacement
#print axioms synchronizedCommitSnapshotsContentType

end Wayland.ContentType
