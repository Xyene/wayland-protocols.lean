import Wayland.Proto.KeyboardShortcutsInhibitReplay

namespace Wayland.KeyboardShortcutsInhibit

inductive Reachable : State Data → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | notice : Reachable s → observeNotice ⟨s.world, inhibitor, signal⟩ = some next →
      Reachable {s with world := next}

theorem uniqueAssociations (s : State Data) :
    (s.world.data.associations.map Prod.fst).Nodup ∧
    (s.world.data.associations.map Prod.snd).Nodup :=
  ⟨s.world.data.distinctObjects, s.world.data.distinctPairs⟩

theorem constructorPartition (c : Construction) :
    (duplicateInhibitor.Enabled c ∧ ¬ createInhibitor.Enabled c) ∨
    (createInhibitor.Enabled c ∧ ¬ duplicateInhibitor.Enabled c) := by
  cases h : c.world.data.hasPair c.pair <;>
    simp [duplicateInhibitor, createInhibitor, Clause.Enabled, Guard.ofBool, h]

theorem noticesPartition (c : Observation) :
    (grant.Enabled c ∧ ¬ withdraw.Enabled c) ∨
    (withdraw.Enabled c ∧ ¬ grant.Enabled c) ↔ c.liveAssociation = true := by
  cases signal : c.notice <;>
    simp [grant, withdraw, Observation.isActive, Clause.Enabled, Guard.ofBool, signal]

theorem managerDestroyFramesInhibitors (s : State Data) (manager : Id) :
    ∃ next, rules s manager (.foreign managerInterface) (.core .destroy) =
      some (.accept next [] none [destroyManager.id]) ∧ next.data = s.world.data :=
  ⟨s.world.kill manager, rfl, rfl⟩

private theorem acceptedNotice (accepted : observeNotice c = some next) :
    (noticeClause c.notice).test c = true ∧ (noticeClause c.notice).effect c = next := by
  by_cases enabled : (noticeClause c.notice).test c = true
  · exact ⟨enabled, by simpa [observeNotice, observationClause, enabled] using accepted⟩
  · simp [observeNotice, observationClause, enabled] at accepted

theorem noticeFrame (accepted : observeNotice c = some next) :
    next.live = c.world.live ∧ next.dead = c.world.dead ∧
    next.data.associations = c.world.data.associations ∧
    (∀ other, other ≠ c.inhibitor →
      next.data.authorization other = c.world.data.authorization other) := by
  have effect := (acceptedNotice accepted).2
  cases signal : c.notice <;> simp only [signal, noticeClause] at effect <;> subst next
  · exact ⟨rfl, rfl, rfl, fun other different => by
      simp [grant, World.withData, Data.authorize, different]⟩
  · exact ⟨rfl, rfl, rfl, fun other different => by
      simp [withdraw, World.withData, Data.authorize, different]⟩

theorem noticeRequiresLiveAssociation (accepted : observeNotice c = some next) :
    c.liveAssociation = true := by
  have enabled := (acceptedNotice accepted).1
  cases signal : c.notice <;>
    simpa [signal, noticeClause, grant, withdraw, Observation.isActive, Clause.test, Guard.ofBool]
      using enabled

theorem noticeChoice (accepted : observeNotice c = some next) :
    next.data.authorization c.inhibitor =
      match c.notice with
      | .active => some .granted
      | .inactive => some .withdrawn := by
  have effect := (acceptedNotice accepted).2
  cases signal : c.notice <;> simp only [signal, noticeClause] at effect <;> subst next <;>
    simp [grant, withdraw, World.withData, Data.authorize]

theorem confirmedEffectiveRequiresFocus (s : State Data) (inhibitor : Id)
    (h : confirmedEffective s inhibitor = true) :
    ∃ pair, s.world.data.pairOf inhibitor = some pair ∧
      s.world.focusable pair.surface = true ∧
      s.input.focused pair.seat .keyboard = some pair.surface := by
  cases assoc : s.world.data.pairOf inhibitor with
  | none => simp [confirmedEffective, assoc] at h
  | some pair =>
    exact ⟨pair, rfl, by simpa [confirmedEffective, assoc, Bool.and_eq_true] using
      (Bool.and_eq_true_iff.mp h).2⟩

theorem destroyedSurfaceIrrelevant (assoc : s.world.data.pairOf inhibitor = some pair)
    (retired : s.world.surface pair.surface = none) :
    confirmedEffective s inhibitor = false := by
  simp [confirmedEffective, assoc, World.focusable, retired]

theorem unmappedSurfaceIrrelevant (assoc : s.world.data.pairOf inhibitor = some pair)
    (surface : s.world.surface pair.surface = some wl) (unmapped : wl.mapped = false) :
    confirmedEffective s inhibitor = false := by
  simp [confirmedEffective, assoc, World.focusable, surface, unmapped]

theorem unfocusedSurfaceIrrelevant (assoc : s.world.data.pairOf inhibitor = some pair)
    (focus : s.input.focused pair.seat .keyboard ≠ some pair.surface) :
    confirmedEffective s inhibitor = false := by
  simp [confirmedEffective, assoc, focus]

theorem withdrawalDisables (h : s.world.data.authorization inhibitor = some .withdrawn) :
    confirmedEffective s inhibitor = false := by
  simp [confirmedEffective, h]

theorem privateRulesFrame {id : Id} (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

private def runRequests (state : State Data) : List (Request Op) → Option (State Data)
  | [] => some state
  | req :: rest => match Wayland.step rules state req with
    | .ok next _ => runRequests next rest
    | _ => none

private theorem runRequestsReachable (start : Reachable state)
    (success : runRequests state requests = some next) : Reachable next := by
  induction requests generalizing state next with
  | nil =>
    have same : state = next := Option.some.inj success
    simpa [← same] using start
  | cons req tail ih =>
    simp only [runRequests] at success
    split at success
    · rename_i result events step
      exact ih (.request start step) success
    all_goals contradiction

private def bindManager (id : Id) : Request Op :=
  ⟨id, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩

private def bindSeat (id key : Id) : Request Op :=
  ⟨id, "wl_seat", .core (.bind (.seat key) 9)⟩

private def setupRequests : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨3, "wl_compositor", .core (.createSurface 4)⟩,
   ⟨3, "wl_compositor", .core (.createSurface 5)⟩,
   bindManager 6, bindManager 7, bindSeat 8 40, bindSeat 9 40, bindSeat 10 41,
   ⟨6, managerInterface, .protocol (.inhibit 11 4 8)⟩]

private def associated : State Data :=
  (runRequests (Wayland.initial {}) setupRequests).getD (Wayland.initial {})

private theorem associatedReachable : Reachable associated :=
  runRequestsReachable .initial (requests := setupRequests) rfl

theorem duplicateAcrossBindings :
    Reachable associated ∧
    Wayland.step rules associated ⟨7, managerInterface, .protocol (.inhibit 12 4 9)⟩ =
      .protocolError ⟨7, managerInterface, 0⟩ :=
  ⟨associatedReachable, rfl⟩

private def separatePairs : List (Request Op) :=
  [⟨7, managerInterface, .protocol (.inhibit 12 4 10)⟩,
   ⟨7, managerInterface, .protocol (.inhibit 13 5 9)⟩]

theorem separatePairsCanCoexist :
    ∃ next, runRequests associated separatePairs = some next ∧ Reachable next ∧
      next.world.data.pairOf 11 = some ⟨4, 40⟩ ∧
      next.world.data.pairOf 12 = some ⟨4, 41⟩ ∧
      next.world.data.pairOf 13 = some ⟨5, 40⟩ :=
  ⟨_, rfl, runRequestsReachable associatedReachable (requests := separatePairs) rfl, rfl, rfl, rfl⟩

private def retireDependencies : List (Request Op) :=
  [⟨6, managerInterface, .core .destroy⟩, ⟨8, "wl_seat", .core .destroy⟩,
   ⟨4, "wl_surface", .core .destroy⟩]

private def orphan : State Data :=
  (runRequests associated retireDependencies).getD (Wayland.initial {})

theorem orphanCanBeDestroyed :
    Reachable orphan ∧ orphan.world.data.pairOf 11 = some ⟨4, 40⟩ ∧
    observeNotice ⟨orphan.world, 11, .inactive⟩ = none ∧
    ∃ next, Wayland.step rules orphan ⟨11, inhibitorInterface, .core .destroy⟩ = .ok next [] ∧
      next.world.data.pairOf 11 = none ∧ next.world.dead.contains 11 = true :=
  ⟨runRequestsReachable associatedReachable (requests := retireDependencies) rfl,
    rfl, rfl, _, rfl, rfl, rfl⟩

private def replaceChild : List (Request Op) :=
  [⟨11, inhibitorInterface, .core .destroy⟩,
   ⟨7, managerInterface, .protocol (.inhibit 12 4 9)⟩]

theorem childDestroyReleasesPair :
    ∃ next, runRequests associated replaceChild = some next ∧ Reachable next ∧
      next.world.data.pairOf 11 = none ∧ next.world.data.pairOf 12 = some ⟨4, 40⟩ :=
  ⟨_, rfl, runRequestsReachable associatedReachable (requests := replaceChild) rfl, rfl, rfl⟩

#print axioms uniqueAssociations
#print axioms constructorPartition
#print axioms noticesPartition
#print axioms managerDestroyFramesInhibitors
#print axioms noticeFrame
#print axioms noticeRequiresLiveAssociation
#print axioms noticeChoice
#print axioms confirmedEffectiveRequiresFocus
#print axioms destroyedSurfaceIrrelevant
#print axioms unmappedSurfaceIrrelevant
#print axioms unfocusedSurfaceIrrelevant
#print axioms withdrawalDisables
#print axioms privateRulesFrame
#print axioms duplicateAcrossBindings
#print axioms separatePairsCanCoexist
#print axioms orphanCanBeDestroyed
#print axioms childDestroyReleasesPair

end Wayland.KeyboardShortcutsInhibit
