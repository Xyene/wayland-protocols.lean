import Wayland.Proto.IdleNotifyReplay

namespace Wayland.IdleNotify

inductive Reachable : State Data → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → step s req = .ok next outputs → Reachable next
  | environment : Reachable s → c.world = s.world → fire c = some (clause, emitted) →
      Reachable {s with world := emitted.next}

theorem bindPartition (c : Binding) :
    (bindManager.Enabled c ∧ ¬ invalidBindVersion.Enabled c) ∨
    (invalidBindVersion.Enabled c ∧ ¬ bindManager.Enabled c) := by
  by_cases h : c.valid <;>
    simp [bindManager, invalidBindVersion, Clause.Enabled, Guard.ofDecidable, h]

theorem constructorModesDisjoint (c : Construction) :
    ¬ (createOrdinary.Enabled c ∧ createInput.Enabled c) := by
  cases h : c.mode <;>
    simp [createOrdinary, createInput, Clause.Enabled, Guard.ofDecidable, h]

theorem invalidArgumentsExcludeCreation (c : Construction) :
    invalidConstructor.Enabled c → ¬ createOrdinary.Enabled c ∧ ¬ createInput.Enabled c := by
  cases h : c.validArguments <;>
    simp [invalidConstructor, createOrdinary, createInput, Clause.Enabled, Guard.ofBool,
      Guard.ofDecidable, h]

theorem unavailableMethodExcludesCreation (c : Construction) :
    invalidInputVersion.Enabled c → ¬ createInput.Enabled c := by
  intro tooEarly available
  exact (Nat.not_le_of_gt tooEarly.2) available.2.1

theorem creationStartsActive {c : Construction} (seatKnown : c.world.seatKey c.seatObject = some seat) :
    ∃ next, c.allocate = .accept next [] none [] ∧
      next.data.notifications c.notification = some ⟨c.mode, seat, c.timeoutMs, false⟩ ∧
      ∀ other, other ≠ c.notification → next.data.notifications other = c.world.data.notifications other := by
  simp [Construction.allocate, seatKnown, setNotification, World.withData, World.put]
  intro other different
  simp [different]

theorem managerDestroyPreservesNotifications (c : Retirement) :
    ∃ next, destroyManager.effect c = .accept next [] none [] ∧
      next.data.notifications = c.world.data.notifications := ⟨_, rfl, rfl⟩

theorem notificationDestroyRetiresOnlyTarget (c : Retirement) :
    ∃ next, destroyNotification.effect c = .accept next [] none [] ∧
      next.dead.contains c.object = true ∧ next.data.notifications c.object = none ∧
      (∀ other, other ≠ c.object → next.data.notifications other = c.world.data.notifications other) ∧
      next.data.managers = c.world.data.managers := by
  refine ⟨_, rfl, ?_, ?_, ?_, rfl⟩
  · simp [setNotification, World.withData, World.kill]
  · simp [setNotification, World.withData, World.kill]
  · intro other different
    simp [setNotification, World.withData, World.kill, different]

theorem environmentPhasesDisjoint (c : Stimulus)
    (first second : Clause Stimulus Emission) (hfirst : first ∈ environmentClauses)
    (hsecond : second ∈ environmentClauses) (firstOn : first.Enabled c)
    (secondOn : second.Enabled c) : first.id = second.id := by
  simp only [environmentClauses, List.mem_cons, List.not_mem_nil, or_false] at hfirst hsecond
  rcases hfirst with rfl | rfl | rfl | rfl <;>
    rcases hsecond with rfl | rfl | rfl | rfl
  all_goals try rfl
  all_goals
    cases h : c.environment <;>
      simp_all [Clause.Enabled, Guard.ofDecidable, idledOrdinary, idledInput,
        resumedActivity, resumedInhibition, Stimulus.qualifyingActivity, Stimulus.newInhibitor,
        Stimulus.quietEnough]

theorem ordinaryCannotIdleUnderInhibition {c : Stimulus}
    (quiet : c.environment = .quiet seat ms true) : ¬ idledOrdinary.Enabled c := by
  simp [idledOrdinary, Clause.Enabled, Guard.ofDecidable, Stimulus.quietEnough, quiet]

theorem inputIdlingIgnoresInhibition {w : IdleWorld} {object : Id} {n : Notification}
    {seat : Id} {ms : Nat} :
    idledInput.Enabled ⟨w, object, n, .quiet seat ms true, .keepPhase⟩ ↔
      idledInput.Enabled ⟨w, object, n, .quiet seat ms false, .keepPhase⟩ := by
  simp [idledInput, Clause.Enabled, Guard.ofDecidable, Stimulus.quietEnough, Stimulus.live]

theorem idleRequiresMinimumQuiet {c : Stimulus} (quiet : c.environment = .quiet seat ms inhibited)
    (enabled : idledOrdinary.Enabled c ∨ idledInput.Enabled c) :
    c.notification.timeoutMs ≤ ms := by
  rcases enabled with ordinary | input
  · simp [idledOrdinary, Clause.Enabled, Guard.ofDecidable, Stimulus.quietEnough, quiet] at ordinary
    exact ordinary.2.2.2.2.1
  · simp [idledInput, Clause.Enabled, Guard.ofDecidable, Stimulus.quietEnough, quiet] at input
    exact input.2.2.2.2

theorem inputOnlyNeverResumesForOtherActivity {c : Stimulus}
    (inputOnly : c.notification.mode = .inputOnly) (activity : c.environment = .activity seat .other) :
    ¬ resumedActivity.Enabled c := by
  simp [resumedActivity, Clause.Enabled, Guard.ofDecidable, Stimulus.qualifyingActivity, inputOnly,
    activity]

private theorem acceptedRule (h : fire c = some (clauseId, emitted)) :
    ∃ rule ∈ environmentClauses, rule.Enabled c ∧ clauseId = rule.id ∧ emitted = rule.effect c := by
  unfold fire at h
  generalize selected : (Clause.active environmentClauses .effect [] c).head? = clause at h
  cases clause with
  | none => cases h
  | some rule =>
    have active : rule ∈ Clause.active environmentClauses .effect [] c := by
      cases listed : Clause.active environmentClauses .effect [] c with
      | nil => simp [listed] at selected
      | cons first rest =>
        simp only [listed, List.head?_cons, Option.some.injEq] at selected
        simp [selected]
    have present := (List.mem_filter.mp (List.mem_filter.mp active).1).1
    cases h
    exact ⟨rule, present, Clause.mem_active_enabled active, rfl, rfl⟩

theorem emittedToLiveObject (h : fire c = some (clauseId, emitted)) :
    c.world.liveRecipient ⟨c.object, notificationIface, "", []⟩ = true := by
  obtain ⟨rule, member, enabled, _, _⟩ := acceptedRule h
  simp only [environmentClauses, List.mem_cons, List.not_mem_nil, or_false] at member
  have live : c.live = true := by
    rcases member with rfl | rfl | rfl | rfl <;> exact enabled.1
  exact (Bool.and_eq_true_iff.mp live).1

theorem emissionFramesSiblings (h : fire c = some (clauseId, emitted)) :
    emitted.next.live = c.world.live ∧ emitted.next.dead = c.world.dead ∧
    emitted.next.data.managers = c.world.data.managers ∧
    ∀ other, other ≠ c.object →
      emitted.next.data.notifications other = c.world.data.notifications other := by
  obtain ⟨rule, member, _, _, rfl⟩ := acceptedRule h
  simp only [environmentClauses, List.mem_cons, List.not_mem_nil, or_false] at member
  rcases member with rfl | rfl | rfl | rfl <;>
    simp [idledOrdinary, idledInput, resumedActivity, resumedInhibition, Stimulus.becomeIdle,
      Stimulus.resume, setNotification, World.withData]
  all_goals
    intro other different
    simp [different]

theorem emittedState (h : fire c = some (clauseId, emitted)) :
    emitted.next.data.notifications c.object =
      some {c.notification with idle := emitted.output.idleAfter} ∧
    c.notification.idle = !emitted.output.idleAfter := by
  obtain ⟨rule, member, enabled, _, rfl⟩ := acceptedRule h
  simp only [environmentClauses, List.mem_cons, List.not_mem_nil, or_false] at member
  rcases member with rfl | rfl | rfl | rfl
  · exact ⟨by simp [idledOrdinary, Stimulus.becomeIdle, setNotification, World.withData, Output.idleAfter], enabled.2.2.1⟩
  · exact ⟨by simp [idledInput, Stimulus.becomeIdle, setNotification, World.withData, Output.idleAfter], enabled.2.2.1⟩
  · exact ⟨by simp [resumedActivity, Stimulus.resume, setNotification, World.withData, Output.idleAfter], enabled.2.1⟩
  · exact ⟨by simp [resumedInhibition, Stimulus.resume, setNotification, World.withData, Output.idleAfter], enabled.2.1⟩

theorem observedHasSemanticWitness (h : explainOutput w object output = some (clauseId, emitted)) :
    ∃ notification environment, w.data.notifications object = some notification ∧
      fire ⟨w, object, notification, environment, .keepPhase⟩ = some (clauseId, emitted) ∧ emitted.output = output := by
  cases known : w.data.notifications object with
  | none => simp [explainOutput, known] at h
  | some notification =>
    let environment := match output with
      | .idled => Environment.quiet notification.seat notification.timeoutMs false
      | .resumed => Environment.activity notification.seat .input
    simp only [explainOutput, known] at h
    change (do
      let (clause, transition) ← fire ⟨w, object, notification, environment, .keepPhase⟩
      if transition.output == output then some (clause, transition) else none) = _ at h
    cases step : fire ⟨w, object, notification, environment, .keepPhase⟩ with
    | none => simp [step] at h
    | some result =>
      obtain ⟨clause, transition⟩ := result
      rw [step] at h
      change (if transition.output == output then some (clause, transition) else none) = _ at h
      split at h
      · rename_i matchesOutput
        cases h
        have eq : emitted.output = output := by
          cases selected : emitted.output <;> cases output
          all_goals first | rfl | (rw [selected] at matchesOutput; cases matchesOutput)
        exact ⟨notification, environment, rfl, step, eq⟩
      · contradiction

theorem observationsAlternate (h : explainOutput w object output = some (clauseId, emitted)) :
    explainOutput emitted.next object output = none := by
  obtain ⟨n, env, initial, accepts, outputEq⟩ := observedHasSemanticWitness h
  have next := (emittedState accepts).1
  cases other : explainOutput emitted.next object output with
  | none => rfl
  | some result =>
    obtain ⟨otherId, otherEmission⟩ := result
    obtain ⟨nextN, nextEnv, lookup, transition, eqOutput⟩ := observedHasSemanticWitness other
    have changes := (emittedState transition).2
    have same : nextN = {n with idle := emitted.output.idleAfter} :=
      Option.some.inj (lookup.symm.trans next)
    rw [same, outputEq, eqOutput] at changes
    cases output <;> cases changes

theorem scopedFrame {id : Id} (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

private def runRequests (state : State Data) : List (Request Op) → Option (State Data)
  | [] => some state
  | req :: tail => match step state req with
    | .ok next _ => runRequests next tail
    | _ => none

private theorem runRequestsReachable (start : Reachable state)
    (accepted : runRequests state requests = some next) : Reachable next := by
  induction requests generalizing state next with
  | nil =>
    have same : state = next := Option.some.inj accepted
    simpa [← same] using start
  | cons req tail ih =>
    simp only [runRequests] at accepted
    split at accepted
    · rename_i result outputs step
      exact ih (.request start step) accepted
    all_goals contradiction

private def childRequests : List (Request Op) :=
  [⟨3, "wl_seat", .core (.bind (.seat 50) 9)⟩,
   ⟨4, managerIface, .core (.bind (.foreign managerIface) 2)⟩,
   ⟨4, managerIface, .protocol (.create .ordinary 5 0 3)⟩,
   ⟨4, managerIface, .protocol (.create .inputOnly 6 20 3)⟩,
   ⟨4, managerIface, .core .destroy⟩]

private def children : State Data :=
  (runRequests (Wayland.initial {}) childRequests).getD (Wayland.initial {})

theorem zeroTimeoutAndIndependentChildrenReachable :
    Reachable children ∧ children.world.get 4 = none ∧
    explainOutput children.world 5 .resumed = none ∧
    (explainOutput children.world 5 .idled).isSome = true ∧
    (explainOutput children.world 6 .idled).isSome = true :=
  ⟨runRequestsReachable .initial (requests := childRequests) rfl, rfl, rfl, rfl, rfl⟩

private def versionOne : State Data :=
  (runRequests (Wayland.initial {})
    [⟨4, managerIface, .core (.bind (.foreign managerIface) 1)⟩]).getD (Wayland.initial {})

theorem versionOneMalformedOverlapReachable :
    Reachable versionOne ∧
    let c : Construction := ⟨versionOne.world, 1, .inputOnly, 5, 0, 99⟩
    invalidInputVersion.Enabled c ∧ invalidConstructor.Enabled c ∧
      step versionOne ⟨4, managerIface, .protocol (.create .inputOnly 5 0 99)⟩ =
        .protocolError ⟨1, "wl_display", 1⟩ :=
  ⟨runRequestsReachable .initial (requests := [⟨4, managerIface, .core (.bind (.foreign managerIface) 1)⟩]) rfl,
    ⟨rfl, by decide⟩, rfl, rfl⟩

#print axioms bindPartition
#print axioms constructorModesDisjoint
#print axioms invalidArgumentsExcludeCreation
#print axioms unavailableMethodExcludesCreation
#print axioms creationStartsActive
#print axioms managerDestroyPreservesNotifications
#print axioms notificationDestroyRetiresOnlyTarget
#print axioms environmentPhasesDisjoint
#print axioms ordinaryCannotIdleUnderInhibition
#print axioms inputIdlingIgnoresInhibition
#print axioms idleRequiresMinimumQuiet
#print axioms inputOnlyNeverResumesForOtherActivity
#print axioms emittedToLiveObject
#print axioms emissionFramesSiblings
#print axioms emittedState
#print axioms observedHasSemanticWitness
#print axioms observationsAlternate
#print axioms scopedFrame
#print axioms zeroTimeoutAndIndependentChildrenReachable
#print axioms versionOneMalformedOverlapReachable

end Wayland.IdleNotify
