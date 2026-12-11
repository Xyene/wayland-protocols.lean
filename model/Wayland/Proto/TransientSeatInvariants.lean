import Wayland.Proto.TransientSeatReplay

namespace Wayland.TransientSeat

theorem authorizationExclusive (c : Create) : ¬ (createAllowed.Enabled c ∧ createDenied.Enabled c) := by
  intro ⟨allowed, denied⟩
  change c.world.fresh c.newId = true ∧ c.allowed = true at allowed
  change c.world.fresh c.newId = true ∧ c.allowed = false at denied
  exact Bool.noConfusion (allowed.2.symm.trans denied.2)

theorem authorizationComplete (c : Create) (fresh : c.world.fresh c.newId = true) :
    createAllowed.Enabled c ∨ createDenied.Enabled c := by
  change (_ ∧ c.allowed = true) ∨ (_ ∧ c.allowed = false)
  cases allowed : c.allowed
  · exact Or.inr ⟨fresh, rfl⟩
  · exact Or.inl ⟨fresh, rfl⟩

theorem removalClausesExclusive (w : TWorld) (name : Nat) :
    ¬ (removeSeat.Enabled (w, name) ∧ forgetSeat.Enabled (w, name)) := by
  intro ⟨early, later⟩
  change liveClaim w name = true at early
  change name ∈ w.data.advertised ∧ liveClaim w name = false at later
  exact Bool.noConfusion (early.symm.trans later.2)

theorem managerDestroyFramesHandles (w : TWorld) (id : Id) :
    ∃ next, destroyManager.effect (w, id) = .accept next ∧ next.data = w.data :=
  ⟨w.kill id, rfl, rfl⟩

theorem readyNeedsNewAdvertisement (c : Ready) (enabled : readyClause.Enabled c) :
    c.name ∈ c.world.data.advertised ∧ c.name ∉ c.alreadyAdvertised :=
  ⟨enabled.2.2.1, enabled.2.2.2.1⟩

theorem readyOwns (c : Ready) : ownsSeat (readyClause.effect c) c.object c.name := by
  simp [ownsSeat, readyClause, readyWorld, setHandle, setClaim, World.withData]

theorem distinctSeatOwners (w : TWorld) (xs : ownsSeat w x name) (ys : ownsSeat w y name) : x = y :=
  Option.some.inj (xs.2.symm.trans ys.2)

theorem readyPreservesOtherClaims (w : TWorld) (different : name ≠ key) :
    (readyWorld w object name).data.claims key = w.data.claims key := by
  simp [readyWorld, setHandle, setClaim, World.withData, Ne.symm different]

theorem readyOnlyOnce (c : Ready) (later : UInt32) :
    observe (readyClause.effect c) (.notice c.object (.ready later)) = .error "transientSeat.readyPhase" := by
  simp [observe, readyClause, readyWorld, setHandle, setClaim, World.withData] <;> rfl

theorem deniedOnlyOnce (w : TWorld) (id : Id) :
    observe (deniedClause.effect (w, id)) (.notice id .denied) = .error "transientSeat.deniedPhase" := by
  simp [observe, deniedClause, selectObservation, Clause.test, Guard.ofDecidable, setHandle, World.withData] <;> rfl

theorem deniedCannotBecomeReady (w : TWorld) (id : Id) (name : UInt32) :
    observe (deniedClause.effect (w, id)) (.notice id (.ready name)) = .error "transientSeat.readyPhase" := by
  simp [observe, deniedClause, setHandle, World.withData] <;> rfl

theorem observedOutcomeCannotRepeat (c : Ready) (w : TWorld) (id : Id) (name : UInt32) :
    refutes (readyClause.effect c) (.notice c.object (.ready name)) = true ∧
    refutes (readyClause.effect c) (.notice c.object .denied) = true ∧
    refutes (deniedClause.effect (w, id)) (.notice id (.ready name)) = true ∧
    refutes (deniedClause.effect (w, id)) (.notice id .denied) = true := by
  simp [refutes, readyClause, readyWorld, deniedClause, setHandle, setClaim, World.withData]

theorem readyRefutationSound (w : TWorld) (id : Id) (name : UInt32)
    (refused : refutes w (.notice id (.ready name)) = true) :
    ∀ next clauses, observe w (.notice id (.ready name)) ≠ .ok (next, clauses) := by
  intro next clauses accepted
  cases status : w.data.handles id with
  | none => simp [refutes, status] at refused
  | some phase =>
    cases phase
    case awaitReady earlier =>
      have known : earlier.contains name.toNat = true ∨ liveClaim w name.toNat = true := by
        simpa [refutes, status] using refused
      let c : Ready := ⟨w, id, name.toNat, earlier⟩
      have disabled : ¬ readyClause.Enabled c := by
        intro enabled
        have ⟨_, _, _, newer, unclaimed⟩ := enabled
        cases known with
        | inl old => exact newer (List.contains_iff_mem.mp old)
        | inr claimed =>
          change w.data.claims name.toNat = none at unclaimed
          simp [liveClaim, unclaimed] at claimed
      have testOff : readyClause.test c = false := by
        cases test : readyClause.test c
        · rfl
        · exact False.elim (disabled ((readyClause.test_reflects c).mp test))
      simp [observe, status, selectObservation, ← show c = ⟨w, id, name.toNat, earlier⟩ from rfl,
        testOff] at accepted
      change Except.error "transientSeat.readyNeedsNewAdvertisement" = Except.ok (next, clauses) at accepted
      cases accepted
    all_goals simp [observe, status, throw, MonadExcept.throw] at accepted

theorem removalMakesInert (w : TWorld) (owns : ownsSeat w object name) :
    (removeGlobal w name).data.handles object = some (.inert name) ∧
    (removeGlobal w name).data.claims name = none := by
  simp [removeGlobal, owns.1, owns.2, setHandle, setClaim, World.withData]

theorem inertHandleSurvivesRemoval (w : TWorld) (owns : ownsSeat w object name) :
    (removeGlobal w name).get object = w.get object := by
  simp [removeGlobal, owns.1, owns.2, setHandle, setClaim, World.withData, World.get]

theorem retiredHandleCannotOwn (w : TWorld) (id : Id) (name : Nat) :
    ¬ ownsSeat (retireHandle w id) id name := by
  simp [ownsSeat, retireHandle, setHandle, World.withData]

theorem requiredReplyHasLiveRecipient (accepted : step s request = .ok next events) :
    ∀ event ∈ events, ∀ message ∈ event.messages, next.world.liveRecipient message = true :=
  stepRequiresLiveRecipients accepted

theorem privateRulesFrame {id : Id} (h : protocol.owns shared s id obj = false) :
    (protocol.scoped shared).rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol h

inductive Reachable : TState → Prop where
  | initial : Reachable (Wayland.initial ({} : Data))
  | request : Reachable s → step s request = .ok next events → Reachable next
  | observation : Reachable s → observe s.world seen = .ok (world, clauses) → Reachable {s with world}

private def initial : TState := Wayland.initial {}

private def bound : TState :=
  match step initial ⟨3, manager, .core (.bind (.foreign manager) 1)⟩ with
  | .ok state _ => state
  | _ => initial

private def waiting : TState :=
  match step bound ⟨3, manager, .protocol (.create 4 true)⟩ with
  | .ok state _ => state
  | _ => initial

private def advertised : TState :=
  {waiting with world := advertiseSeat.effect (waiting.world, 56)}

private def granted : TState :=
  {advertised with world := readyWorld advertised.world 4 56}

private theorem waitingReachable : Reachable waiting :=
  .request (.request .initial (request := ⟨3, manager, .core (.bind (.foreign manager) 1)⟩) rfl)
    (request := ⟨3, manager, .protocol (.create 4 true)⟩) rfl

private theorem grantedReachable : Reachable granted :=
  .observation (.observation waitingReachable (seen := .advertised 56) rfl)
    (seen := .notice 4 (.ready 56)) rfl

theorem earlyRemovalReachable : ∃ s : TState, Reachable s ∧ ownsSeat s.world 4 56 ∧
    ∃ next, observe s.world (.removed 56) = .ok (next, [removeSeat.id]) ∧
      next.data.handles 4 = some (.inert 56) ∧
      ∃ ended events, step {s with world := next} ⟨4, handle, .core .destroy⟩ = .ok ended events :=
  ⟨granted, grantedReachable, ⟨rfl, rfl⟩, _, rfl, rfl, _, _, rfl⟩

theorem noAdvertisementWitness : ∃ s : TState, Reachable s ∧
    observe s.world (.notice 4 (.ready 56)) = .error "transientSeat.readyNeedsNewAdvertisement" :=
  ⟨waiting, waitingReachable, rfl⟩

#print axioms authorizationExclusive
#print axioms authorizationComplete
#print axioms removalClausesExclusive
#print axioms managerDestroyFramesHandles
#print axioms readyNeedsNewAdvertisement
#print axioms readyOwns
#print axioms distinctSeatOwners
#print axioms readyPreservesOtherClaims
#print axioms readyOnlyOnce
#print axioms deniedOnlyOnce
#print axioms deniedCannotBecomeReady
#print axioms observedOutcomeCannotRepeat
#print axioms readyRefutationSound
#print axioms removalMakesInert
#print axioms inertHandleSurvivesRemoval
#print axioms retiredHandleCannotOwn
#print axioms requiredReplyHasLiveRecipient
#print axioms privateRulesFrame
#print axioms earlyRemovalReachable
#print axioms noAdvertisementWitness

end Wayland.TransientSeat
