import Wayland.Proto.PresentationReplay

namespace Wayland.Presentation

variable {id : Id}

theorem rules_unowned (outside : obj.iface ≠ manager) : rules s id obj action = none := by
  simp [rules, outside]

theorem destroyManager_preservesFeedback (w : PWorld) (id : Id) :
    ∃ next, retireManager.effect (w, id) = .accept next ∧
      next.data.feedbacks = w.data.feedbacks ∧ next.data.completions = w.data.completions :=
  ⟨_, rfl, rfl, rfl⟩

private theorem lookupAssociate (xs : List (Id × Feedback)) (id surface : Id)
    (association : Association) :
    (xs.map (fun (key, r) => (key, if r.pendingFor surface then {r with association} else r))).lookup id =
      (xs.lookup id).map (fun r => if r.pendingFor surface then {r with association} else r) := by
  induction xs with
  | nil => rfl
  | cons entry rest ih =>
    obtain ⟨key, r⟩ := entry
    by_cases hit : id == key
    · simp [List.lookup_cons, hit]
    · simp [List.lookup_cons, hit, ih]

theorem commit_assigns_pending {d : Data}
    (lookup : d.feedbacks.lookup id = some r) (pending : r.pendingFor surface = true) :
    (commit d surface).feedbacks.lookup id = some {r with association := .submitted d.nextSubmission} := by
  obtain ⟨before, after, entries, _⟩ := List.lookup_eq_some_iff.mp lookup
  have member : (id, r) ∈ d.feedbacks := by simp [entries]
  have active : onCommit.test (d, surface) = true :=
    List.any_eq_true.mpr ⟨(id, r), member, pending⟩
  unfold commit
  rw [if_pos active]
  simp only [onCommit, Data.associate]
  rw [lookupAssociate, lookup]
  simp [pending]

theorem commit_leaves_other {d : Data}
    (lookup : d.feedbacks.lookup id = some r) (outside : r.pendingFor surface = false) :
    (commit d surface).feedbacks.lookup id = some r := by
  unfold commit
  split
  · simp only [onCommit, Data.associate]
    rw [lookupAssociate, lookup]
    simp [outside]
  · exact lookup

theorem retireFeedback_isDead (c : Finish) :
    (retireFeedback.effect c).dead.contains c.id = true := by
  simp [retireFeedback, World.kill, World.withData]

theorem retireFeedback_removesPayload (c : Finish) :
    (retireFeedback.effect c).data.feedbacks.lookup c.id = none := by
  apply List.lookup_eq_none_iff.mpr
  intro entry present
  have survives := (List.mem_filter.mp present).2
  have different : entry.1 ≠ c.id := by simpa using survives
  simpa [ne_comm] using different

theorem syncOutput_sameKnownGlobal (c : SyncOutput)
    (old : c.resource.outputKey = some previous) (fresh : c.key = some key)
    (enabled : syncOutput.test c = true) : key = previous := by
  change (!c.resource.outputs.contains c.output &&
    c.resource.outputKey.all (fun before => c.key.all (· == before))) = true at enabled
  simpa [old, fresh] using (Bool.and_eq_true_iff.mp enabled).2

theorem clockDomain_preserves (c : Clock) (old : c.world.data.clock = some value)
    (enabled : clockDomain.test c = true) : (clockDomain.effect c).data.clock = some value := by
  change c.world.data.clock.all (· == c.value) = true at enabled
  have eq : value = c.value := by simpa [old] using enabled
  simp [clockDomain, World.withData, eq]

theorem sameSubmission_requiresCompatible (c : Finish) (n : Nat)
    (associated : c.number = some n) (earlier : (n, outcome) ∈ c.world.data.completions)
    (enabled : sameSubmission.test c = true) : outcome.compatible c.completion = true := by
  change c.number.all (fun number =>
    c.world.data.completions.all (fun (other, result) => other != number || result.compatible c.completion)) = true at enabled
  rw [associated] at enabled
  have checked := List.all_eq_true.mp enabled (n, outcome) earlier
  simpa using checked

theorem discardedConflictsWithPresented (report : Presented) :
    Completion.compatible .discarded (.presented report) = false := rfl

theorem destroySurface_neverReassignsSubmitted {d : Data} (known : d.feedbacks.lookup id = some r)
    (submitted : r.association = .submitted n) :
    (destroySurface d surface).feedbacks.lookup id = some r := by
  unfold destroySurface
  split
  · simp only [onDestroy, Data.associate]
    rw [lookupAssociate, known]
    have notPending : (Association.submitted n == .pending) = false := rfl
    simp [Feedback.pendingFor, submitted, notPending]
  · exact known

private def requestState (s : State Data) (r : Request Op) : Option (State Data) :=
  match Wayland.step rules s r with
  | .ok next _ =>
    let data := match r.action with
      | .core .commit => commit next.world.data r.object
      | .core .destroy =>
        if r.interface == "wl_surface" then destroySurface next.world.data r.object else next.world.data
      | _ => next.world.data
    some (next.withData data)
  | _ => none

private def runRequests (s : State Data) : List (Request Op) → Option (State Data)
  | [] => some s
  | r :: rest => (requestState s r).bind (fun next => runRequests next rest)

inductive Reachable : State Data → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → requestState s r = some next → Reachable next
  | discarded {id : Id} {outcome : Observation} : Reachable s →
      observeDiscarded s.world id = .ok outcome → Reachable {s with world := outcome.world}

private theorem runRequests_reachable (start : Reachable s)
    (h : runRequests s requests = some next) : Reachable next := by
  induction requests generalizing s with
  | nil =>
    have same : s = next := by simpa [runRequests] using h
    exact same ▸ start
  | cons req rest ih =>
    simp only [runRequests] at h
    cases accepted : requestState s req with
    | none => simp [accepted] at h
    | some middle =>
      exact ih (s := middle) (.request start accepted) (by simpa [accepted] using h)

private def pairRequests : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨3, "wl_compositor", .core (.createSurface 4)⟩,
   ⟨5, manager, .core (.bind (.foreign manager) 2)⟩,
   ⟨5, manager, .protocol (.createFeedback 4 6)⟩,
   ⟨5, manager, .protocol (.createFeedback 4 7)⟩,
   ⟨4, "wl_surface", .core .commit⟩]

private def pairState : State Data :=
  (runRequests (Wayland.initial {}) pairRequests).getD (Wayland.initial {})

private theorem pairState_reachable : Reachable pairState :=
  runRequests_reachable .initial (requests := pairRequests) rfl

private def firstCompletion : Observation :=
  match observeDiscarded pairState.world 6 with
  | .ok observation => observation
  | .error _ => ⟨pairState.world, []⟩

theorem mixedOutcome_reachableConflict :
    ∃ s : State Data, Reachable s ∧
      (s.world.data.feedbacks.lookup 7).map (·.association) = some (.submitted 0) ∧
      (s.world.data.completions.lookup 0).isSome = true ∧
      observePresented s.world 7 ⟨0, 1, 2, 0, 0, 0, 1⟩ = .error sameSubmission.id :=
  ⟨{pairState with world := firstCompletion.world}, .discarded (id := 6) pairState_reachable rfl, rfl, rfl, rfl⟩

#print axioms rules_unowned
#print axioms destroyManager_preservesFeedback
#print axioms commit_assigns_pending
#print axioms commit_leaves_other
#print axioms retireFeedback_isDead
#print axioms retireFeedback_removesPayload
#print axioms syncOutput_sameKnownGlobal
#print axioms clockDomain_preserves
#print axioms sameSubmission_requiresCompatible
#print axioms discardedConflictsWithPresented
#print axioms destroySurface_neverReassignsSubmitted
#print axioms mixedOutcome_reachableConflict

end Wayland.Presentation
