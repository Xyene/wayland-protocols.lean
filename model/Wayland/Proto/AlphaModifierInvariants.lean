import Wayland.Proto.AlphaModifierReplay
import Wayland.Proto.SubsurfaceReplay

namespace Wayland.AlphaModifier

inductive Reachable : AState → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s request = .ok next events → Reachable next

theorem uniqueAssociations (s : AState) :
    (s.world.data.associations.map Prod.fst).Nodup ∧
    (s.world.data.associations.map Prod.snd).Nodup :=
  ⟨s.world.data.distinctObjects, s.world.data.distinctSurfaces⟩

theorem constructorPartition (c : Construction) :
    (duplicate.Enabled c ∧ ¬ create.Enabled c) ∨
    (create.Enabled c ∧ ¬ duplicate.Enabled c) := by
  cases h : c.world.data.hasSurface c.surface <;>
    simp [duplicate, create, Clause.Enabled, Guard.ofBool, h]

theorem modifierPartition (c : ModifierContext) :
    (noSurface.Enabled c ∧ ¬ setMultiplier.Enabled c ∧ ¬ destroyModifier.Enabled c) ∨
    (setMultiplier.Enabled c ∧ ¬ noSurface.Enabled c ∧ ¬ destroyModifier.Enabled c) ∨
    (destroyModifier.Enabled c ∧ ¬ noSurface.Enabled c ∧ ¬ setMultiplier.Enabled c) := by
  rcases c with ⟨w, object, surface, op⟩
  cases h : w.surface surface <;> cases op <;>
    simp [noSurface, setMultiplier, destroyModifier, Clause.Enabled, Guard.ofBool, h]

theorem defaultForNewSurface (version : Nat) : effectiveMultiplier {version} = defaultMultiplier := rfl

theorem stagingPreservesEffective (wl : Surface) (value : Nat) :
    effectiveMultiplier (wl.setPendingProperty (.alphaMultiplier value)) = effectiveMultiplier wl := rfl

theorem stagingReplacesPending (wl : Surface) (value : Nat) :
    pendingMultiplier (wl.setPendingProperty (.alphaMultiplier value)) = some value := rfl

theorem commitAppliesStagedMultiplier (wl : Surface) (value : Nat) :
    effectiveMultiplier (wl.setPendingProperty (.alphaMultiplier value)).commit = value ∧
      pendingMultiplier (wl.setPendingProperty (.alphaMultiplier value)).commit = none := ⟨rfl, rfl⟩

theorem managerDestroyFramesModifiers (s : AState) (manager : Id) :
    ∃ next, rules s manager (.foreign managerInterface) (.core .destroy) =
      some (.accept next [] none [destroyManager.id]) ∧ next.data = s.world.data :=
  ⟨s.world.kill manager, rfl, rfl⟩

theorem privateRulesFrame {id : Id}
    (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

private def runRequests (s : AState) : List (Request Op) → Option AState
  | [] => some s
  | req :: requests => match Wayland.step rules s req with
    | .ok next _ => runRequests next requests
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
private def firstModifier : Id := 6
private def secondModifier : Id := 8
private def createModifier (manager object : Id) : Request Op :=
  ⟨manager, managerInterface, .protocol (.getSurface object surface)⟩
private def destroy (object : Id) (iface : String) : Request Op := ⟨object, iface, .core .destroy⟩
private def commit : Request Op := ⟨surface, "wl_surface", .core .commit⟩
private def change (object : Id) (value : UInt32) : Request Op :=
  ⟨object, modifierInterface, .protocol (.setMultiplier value)⟩

private def setup : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨4, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨7, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨3, "wl_compositor", .core (.createSurface surface)⟩,
   createModifier 4 firstModifier]

private def initial : AState := Wayland.initial {}
private def associated : AState := (runRequests initial setup).getD initial
private theorem associatedReachable : Reachable associated :=
  prefixReachable Reachable.initial (requests := setup) rfl

private def orphaned : AState :=
  (runRequests associated [destroy surface "wl_surface"]).getD initial

theorem orphanRejectsBothOperations :
    ∃ s, Reachable s ∧
      Wayland.step rules s (change firstModifier 5) = .protocolError ⟨firstModifier, modifierInterface, 0⟩ ∧
      Wayland.step rules s (destroy firstModifier modifierInterface) =
        .protocolError ⟨firstModifier, modifierInterface, 0⟩ :=
  ⟨orphaned, prefixReachable associatedReachable (requests := [destroy surface "wl_surface"]) rfl, rfl, rfl⟩

theorem anotherManagerCannotDuplicate :
    ∃ s, Reachable s ∧ Wayland.step rules s (createModifier 7 secondModifier) =
      .protocolError ⟨7, managerInterface, 0⟩ :=
  ⟨associated, associatedReachable, rfl⟩

private def current (s : AState) : Option Nat := (s.world.surface surface).map effectiveMultiplier
private def pending (s : AState) : Option Nat := (s.world.surface surface).bind pendingMultiplier

private def batch : List (Request Op) := [destroy 4 managerInterface, change firstModifier 19, commit]
private def afterCommit : AState := (runRequests associated batch).getD initial
private def reset : List (Request Op) := [destroy firstModifier modifierInterface, createModifier 7 secondModifier]
private def afterReplacement : AState := (runRequests afterCommit reset).getD initial
private def afterResetCommit : AState := (runRequests afterReplacement [commit]).getD initial

theorem lifetimeAndResetReachable :
    Reachable afterCommit ∧ Reachable afterReplacement ∧ Reachable afterResetCommit ∧
      current afterCommit = some 19 ∧ current afterReplacement = some 19 ∧
      pending afterReplacement = some defaultMultiplier ∧ current afterResetCommit = some defaultMultiplier ∧
      afterReplacement.world.data.surfaceOf firstModifier = none ∧
      afterReplacement.world.data.surfaceOf secondModifier = some surface := by
  have committed := prefixReachable associatedReachable (requests := batch) (next := afterCommit) rfl
  have replaced := prefixReachable committed (requests := reset) (next := afterReplacement) rfl
  exact ⟨committed, replaced, prefixReachable replaced (requests := [commit]) rfl,
    rfl, rfl, rfl, rfl, rfl, rfl⟩

private def withSubsurface :=
  (Subsurface.protocol.scoped fun s _ wl =>
    wl.roleObject.any fun id => (s.world.get id).any (·.iface == "wl_subsurface")).product protocol.scoped

private abbrev SharedOp := Sum Subsurface.Op Op
private abbrev SharedState := State (Subsurface.Data × Data)

private def runShared (s : SharedState) : List (Request SharedOp) → Option SharedState
  | [] => some s
  | r :: rest => match Wayland.step withSubsurface.rules s r with
    | .ok next _ =>
      let name := match r.action with | .core .commit => "commit" | _ => ""
      let message : Replay.Message := ⟨"request", 0, r.object, r.interface, name, #[], none, none, .null, none⟩
      runShared (withSubsurface.afterRequest s message next) rest
    | _ => none

private def liftRequest (r : Request Op) : Request SharedOp :=
  let action := match r.action with
    | .core op => .core op
    | .protocol op => .protocol (.inr op)
  {r with action}

private def sharedPrefix : List (Request SharedOp) :=
  setup.map liftRequest ++
    [⟨10, "wl_subcompositor", .core (.bind (.foreign "wl_subcompositor") 1)⟩,
     ⟨3, "wl_compositor", .core (.createSurface 11)⟩,
     ⟨10, "wl_subcompositor", .protocol (.inl (.getSubsurface 12 surface 11))⟩,
     liftRequest (change firstModifier 17), liftRequest commit,
     liftRequest (change firstModifier 23)]

private def sharedInitial := Wayland.initial withSubsurface.initial
private def queued := (runShared sharedInitial sharedPrefix).getD sharedInitial
private def activated := (runShared queued [⟨11, "wl_surface", .core .commit⟩]).getD sharedInitial

theorem synchronizedCommitSnapshotsMultiplier :
    runShared sharedInitial sharedPrefix = some queued ∧
    runShared queued [⟨11, "wl_surface", .core .commit⟩] = some activated ∧
    (queued.world.surface surface).map effectiveMultiplier = some defaultMultiplier ∧
    (queued.world.surface surface).bind pendingMultiplier = some 23 ∧
    (activated.world.surface surface).map effectiveMultiplier = some 17 ∧
    (activated.world.surface surface).bind pendingMultiplier = some 23 :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩

#print axioms uniqueAssociations
#print axioms constructorPartition
#print axioms modifierPartition
#print axioms defaultForNewSurface
#print axioms stagingPreservesEffective
#print axioms stagingReplacesPending
#print axioms commitAppliesStagedMultiplier
#print axioms managerDestroyFramesModifiers
#print axioms privateRulesFrame
#print axioms orphanRejectsBothOperations
#print axioms anotherManagerCannotDuplicate
#print axioms lifetimeAndResetReachable
#print axioms synchronizedCommitSnapshotsMultiplier

end Wayland.AlphaModifier
