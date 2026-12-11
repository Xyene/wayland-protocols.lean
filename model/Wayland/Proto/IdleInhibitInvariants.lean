import Wayland.Proto.IdleInhibitReplay

namespace Wayland.IdleInhibit

theorem rules_unowned {id : Id} (manager : obj.iface ≠ managerInterface)
    (inhibitor : obj.iface ≠ inhibitorInterface) : rules s id obj action = none := by
  unfold rules
  simp [manager, inhibitor]

theorem privateRulesFrame {id : Id} (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

theorem create_requiresFreshSurface
    (accepted : rules s manager (.foreign managerInterface) (.protocol (.create inhibitor surface)) =
      some (.accept next events role tags)) :
    s.world.fresh inhibitor = true ∧ (s.world.surface surface).isSome = true := by
  by_cases guard : createInhibitor.test ⟨s.world, inhibitor, surface⟩ = true
  · simpa [createInhibitor, Clause.test, Guard.ofBool, Bool.and_eq_true] using guard
  · unfold rules at accepted
    simp [Object.iface, guard, badObject, err] at accepted

theorem creationAssociates (c : Construction) :
    ∃ next, createInhibitor.effect c = .accept next ∧
      associatedSurface next c.inhibitor = some c.surface := by
  refine ⟨_, rfl, ?_⟩
  simp [associatedSurface, World.withData, World.get, World.put, Object.iface]

private theorem lookup_filterOther {id removed : Id} (entries : List (Id × α))
    (different : id ≠ removed) :
    (entries.filter (·.1 != removed)).lookup id = entries.lookup id := by
  induction entries with
  | nil => rfl
  | cons entry rest ih =>
    obtain ⟨key, value⟩ := entry
    by_cases keyIsRemoved : key = removed
    · subst key
      have unequal : (id == removed) = false := beq_eq_false_iff_ne.mpr different
      simpa [List.filter_cons, List.lookup_cons, unequal] using ih
    · have unequal : (key == removed) = false := beq_eq_false_iff_ne.mpr keyIsRemoved
      rw [List.filter_cons]
      simp only [bne, unequal, Bool.not_false, ite_true, List.lookup_cons]
      cases id == key
      · exact ih
      · rfl

theorem managerRetirement_preservesInhibitor (w : InhibitWorld) (different : inhibitor ≠ manager) :
    ∃ next, destroyManager.effect (w, manager) = .accept next ∧
      associatedSurface next inhibitor = associatedSurface w inhibitor := by
  refine ⟨_, rfl, ?_⟩
  simp [associatedSurface, World.get, World.kill, lookup_filterOther _ different]

theorem inhibitorRetirement_preservesOther (w : InhibitWorld) (different : other ≠ inhibitor) :
    ∃ next, destroyInhibitor.effect (w, inhibitor) = .accept next ∧
      associatedSurface next other = associatedSurface w other := by
  refine ⟨_, rfl, ?_⟩
  simp [associatedSurface, World.get, World.kill, World.withData,
    lookup_filterOther _ different]

theorem inhibitsIdle_condition (c : Inhibition) :
    inhibitsIdle c = (surfaceLive c.world c.inhibitor && c.visible && !c.waitsForDeidle) := by
  cases retired : surfaceRetired c.world c.inhibitor <;>
    cases live : surfaceLive c.world c.inhibitor <;>
    cases visible : c.visible <;>
    cases waiting : c.waitsForDeidle <;>
    simp only [inhibitsIdle, inhibitionClauses, Clause.effects, Clause.active, List.filter_cons,
      List.filter_nil, List.any_nil, Bool.not_false, Clause.test, Guard.ofBool, surfaceDestroyed,
      surfaceHidden, establishedWhileIdle, eligibleInhibits, retired, live, visible, waiting] <;> rfl

theorem effectOverlap_compatible {a b : Clause Inhibition Bool} (c : Inhibition)
    (first : a ∈ inhibitionClauses) (second : b ∈ inhibitionClauses)
    (firstEnabled : a.test c = true) (secondEnabled : b.test c = true) :
    a.effect c = b.effect c := by
  simp only [inhibitionClauses, List.mem_cons, List.not_mem_nil, or_false] at first second
  rcases first with rfl | rfl | rfl | rfl <;> rcases second with rfl | rfl | rfl | rfl <;>
    simp_all [Clause.test, Guard.ofBool, surfaceDestroyed, surfaceHidden, establishedWhileIdle,
      eligibleInhibits, surfaceRetired]

theorem retiredSurfaceCannotInhibit (c : Inhibition) (retired : surfaceRetired c.world c.inhibitor = true) :
    inhibitsIdle c = false := by
  have notLive : surfaceLive c.world c.inhibitor = false := by
    simpa using (Bool.and_eq_true_iff.mp retired).2
  simp [inhibitsIdle_condition, notLive]

theorem newlyVisibleSurfaceCanInhibit (c : Inhibition)
    (live : surfaceLive c.world c.inhibitor = true) (noWait : c.waitsForDeidle = false)
    (visible : c.visible = true) : inhibitsIdle c = true := by
  simp [inhibitsIdle_condition, live, visible, noWait]

theorem preexistingIdleDefers (c : Inhibition) (idle : c.environment.alreadyIdle c.inhibitor = true)
    (notYet : c.environment.deidledSinceCreation c.inhibitor = false) : inhibitsIdle c = false := by
  simp [inhibitsIdle_condition, Inhibition.waitsForDeidle, idle, notYet]

theorem deidleRestoresEligibleInhibition (c : Inhibition)
    (live : surfaceLive c.world c.inhibitor = true) (visible : c.visible = true) :
    inhibitsIdle {c with environment := {c.environment with deidledSinceCreation := fun _ => true}} =
      true := by
  rw [inhibitsIdle_condition]
  change (surfaceLive c.world c.inhibitor && c.visible &&
    !(c.environment.alreadyIdle c.inhibitor && !true)) = true
  simp [live, visible]

inductive Reachable : InhibitState → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → step s request = .ok next events → Reachable next

private def perform (s : InhibitState) (request : Request Op) : InhibitState :=
  match step s request with
  | .ok next _ => next
  | _ => s

private def compositor := 3
private def manager := 4
private def surface := 5
private def first := 6
private def second := 7
private def output := 8

private def bindCompositor : Request Op :=
  ⟨compositor, "wl_compositor", .core (.bind (.compositor 6) 6)⟩
private def bindInhibitManager : Request Op :=
  ⟨manager, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩
private def createSurface : Request Op := ⟨compositor, "wl_compositor", .core (.createSurface surface)⟩
private def addFirst : Request Op := ⟨manager, managerInterface, .protocol (.create first surface)⟩
private def addSecond : Request Op := ⟨manager, managerInterface, .protocol (.create second surface)⟩
private def dropManager : Request Op := ⟨manager, managerInterface, .core .destroy⟩
private def dropFirst : Request Op := ⟨first, inhibitorInterface, .core .destroy⟩
private def dropSecond : Request Op := ⟨second, inhibitorInterface, .core .destroy⟩
private def dropSurface : Request Op := ⟨surface, "wl_surface", .core .destroy⟩

private def start : InhibitState := Wayland.initial {}
private def withCompositor := perform start bindCompositor
private def withManager := perform withCompositor bindInhibitManager
private def withSurface := perform withManager createSurface
private def withFirst := perform withSurface addFirst
private def withBoth := perform withFirst addSecond
private def noManager := perform withBoth dropManager
private def oneLeft := perform noManager dropFirst
private def noSurface := perform oneLeft dropSurface
private def cleanedUp := perform noSurface dropSecond

private theorem withBoth_reachable : Reachable withBoth := by
  have compositorBound : Reachable withCompositor := .request .initial (request := bindCompositor) rfl
  have managerBound : Reachable withManager := .request compositorBound (request := bindInhibitManager) rfl
  have surfaceCreated : Reachable withSurface := .request managerBound (request := createSurface) rfl
  have firstCreated : Reachable withFirst := .request surfaceCreated (request := addFirst) rfl
  exact .request firstCreated (request := addSecond) rfl

private def visibleEnvironment : Environment :=
  ⟨fun s o => s == surface && o == output, fun _ => false, fun _ => false⟩

private def hiddenAndIdle : Inhibition :=
  ⟨withBoth.world, first, output, ⟨fun _ _ => false, fun _ => true, fun _ => false⟩⟩

theorem overlappingSuppressors_reachable : Reachable withBoth ∧
    surfaceHidden.test hiddenAndIdle = true ∧ establishedWhileIdle.test hiddenAndIdle = true ∧
    inhibitsIdle hiddenAndIdle = false := ⟨withBoth_reachable, rfl, rfl, rfl⟩

theorem inhibitorsOutliveManagerAndEachOther : Reachable oneLeft ∧
    associatedSurface oneLeft.world first = none ∧
    associatedSurface oneLeft.world second = some surface ∧
    outputInhibited oneLeft.world output visibleEnvironment = true := by
  have managerRetired : Reachable noManager := .request withBoth_reachable (request := dropManager) rfl
  exact ⟨.request managerRetired (request := dropFirst) rfl, rfl, rfl, rfl⟩

theorem inhibitorAfterSurfaceDestroy_reachable : Reachable noSurface ∧
    associatedSurface noSurface.world second = some surface ∧
    surfaceRetired noSurface.world second = true ∧
    outputInhibited noSurface.world output visibleEnvironment = false :=
  ⟨.request inhibitorsOutliveManagerAndEachOther.1 (request := dropSurface) rfl, rfl, rfl, rfl⟩

theorem orphanedInhibitorCanBeDestroyed : Reachable cleanedUp ∧
    cleanedUp.world.get second = none ∧ cleanedUp.world.data.surfaces = [] :=
  ⟨.request inhibitorAfterSurfaceDestroy_reachable.1 (request := dropSecond) rfl, rfl, rfl⟩

theorem duplicateIncarnationRejected :
    step withBoth addFirst = .protocolError ⟨1, "wl_display", 0⟩ := rfl

theorem managerIsNotASurface :
    step withBoth ⟨manager, managerInterface, .protocol (.create 9 manager)⟩ =
      .protocolError ⟨1, "wl_display", 0⟩ := rfl

#print axioms rules_unowned
#print axioms privateRulesFrame
#print axioms create_requiresFreshSurface
#print axioms creationAssociates
#print axioms managerRetirement_preservesInhibitor
#print axioms inhibitorRetirement_preservesOther
#print axioms inhibitsIdle_condition
#print axioms effectOverlap_compatible
#print axioms retiredSurfaceCannotInhibit
#print axioms newlyVisibleSurfaceCanInhibit
#print axioms preexistingIdleDefers
#print axioms deidleRestoresEligibleInhibition
#print axioms overlappingSuppressors_reachable
#print axioms inhibitorsOutliveManagerAndEachOther
#print axioms inhibitorAfterSurfaceDestroy_reachable
#print axioms orphanedInhibitorCanBeDestroyed
#print axioms duplicateIncarnationRejected
#print axioms managerIsNotASurface

end Wayland.IdleInhibit
