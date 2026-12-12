import Wayland.Proto.XdgActivation

namespace Wayland.XdgActivation

def step : AState → Request Op → Outcome Data := Wayland.step rules

inductive Reachable : AState → Prop where
  | initial : Reachable (Wayland.initial ({} : Data))
  | request : Reachable before → step before request = .ok after events → Reachable after
  | done {id : Id} : Reachable before → before.world.liveRecipient ⟨id, token, "done", []⟩ = true →
      observeDone before.world id handle = some world → Reachable {before with world}

variable {id : Id}

theorem foreignReceiverFrame {obj : Object}
    (notManager : obj.iface ≠ manager) (notToken : obj.iface ≠ token) :
    rules s id obj action = none := by
  simp [rules, notManager, notToken]

theorem commitRepeatDisjoint (fresh : commitToken.Enabled c) :
    ¬ repeatCommit.Enabled c := by
  have enabled := (commitToken.test_reflects c).mpr fresh
  intro late
  have rejected := (repeatCommit.test_reflects c).mpr late
  change editable c = true at enabled
  change (!editable c) = true at rejected
  simp [enabled] at rejected

theorem editLateDisjoint (editableGuard : editable c = true) :
    ¬ (lateSetter name).Enabled c := by
  intro late
  have enabled := ((lateSetter name).test_reflects c).mpr late
  change (!editable c) = true at enabled
  simp [editableGuard] at enabled

theorem doneAfterCommit (seen : observeDone world id handle = some next) :
    ∃ value, world.data.tokens id = some value ∧ value.stage = .awaitingDone ∧
      next.data.tokens id = some {value with stage := .done} ∧
      next.data.issued id = some ⟨handle, value.draft⟩ := by
  rw [observeDone, doneContext] at seen
  cases h : world.data.tokens id with
  | none => simp [h] at seen
  | some value =>
    simp only [h, Option.map_some] at seen
    split at seen
    · rename_i enabled
      change (value.stage == .awaitingDone && (world.data.issued id).isNone &&
        !(handle.any (fun name => world.data.exactHandles.contains name))) = true at enabled
      have waiting := (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp enabled).1).1
      cases seen
      have stage : value.stage = .awaitingDone := by
        cases hs : value.stage <;> rw [hs] at waiting <;> first | rfl | contradiction
      exact ⟨value, rfl, stage, by simp [receiveDone, putToken, World.withData],
        by simp [receiveDone, putToken, World.withData]⟩
    · contradiction

theorem doneKeepsExistingIssuance (recorded : world.data.issued id = some evidence)
    (seen : observeDone world recipient handle = some next) :
    next.data.issued id = some evidence := by
  rw [observeDone, doneContext] at seen
  cases h : world.data.tokens recipient with
  | none => simp [h] at seen
  | some value =>
    simp only [h, Option.map_some] at seen
    split at seen
    · rename_i enabled
      change (value.stage == .awaitingDone && (world.data.issued recipient).isNone &&
        !(handle.any (fun name => world.data.exactHandles.contains name))) = true at enabled
      have unused := (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp enabled).1).2
      have distinct : id ≠ recipient := by
        intro eq
        subst id
        simp [recorded] at unused
      cases seen
      simp [receiveDone, putToken, World.withData, distinct, recorded]
    · contradiction

theorem secondDoneUnavailable (recorded : world.data.issued id = some evidence) :
    observeDone world id handle = none := by
  unfold observeDone doneContext
  cases world.data.tokens id <;> simp [receiveDone, Clause.test, Guard.ofBool, recorded]

theorem duplicateExactHandleUnavailable (recorded : handle ∈ world.data.exactHandles) :
    observeDone world id (some handle) = none := by
  unfold observeDone doneContext
  cases world.data.tokens id <;> simp [receiveDone, Clause.test, Guard.ofBool, recorded]

theorem tokenRetirementPreservesIssuance (w : AWorld) (id : Id) :
    (retireToken w id).data.issued = w.data.issued := rfl

theorem managerRetirementPreservesChildren (w : AWorld) (id : Id) :
    (w.kill id).data.tokens = w.data.tokens := rfl

theorem activatePreservesPolicyProjection (c : Activation) :
    activateRequest.effect c = .accept c.world := rfl

theorem observedSerialHasSource (observed : observedSerial s seat value = true) :
    ∃ event ∈ s.input.serials, event.seat = seat ∧ event.serial = value := by
  unfold observedSerial at observed
  obtain ⟨event, seen, matching⟩ := List.any_eq_true.mp observed
  obtain ⟨sameSeat, sameSerial⟩ := Bool.and_eq_true_iff.mp matching
  exact ⟨event, seen, beq_iff_eq.mp sameSeat, beq_iff_eq.mp sameSerial⟩

theorem retiredIncarnationCannotCommence (dead : s.world.dead.contains request.object = true) :
    ∀ next events, step s request ≠ .ok next events :=
  Wayland.stepRejectsDead dead

private def bind : Request Op := ⟨3, manager, .core (.bind (.foreign manager) 1)⟩
private def start : Request Op := ⟨3, manager, .protocol (.getToken 4)⟩
private def commit : Request Op := ⟨4, token, .protocol .commit⟩

private def bound : AState :=
  let initial := Wayland.initial ({} : Data)
  {initial with world := initial.world.put 3 (.foreign manager)}
private def created : AState := {bound with world := createToken bound.world 4}
private def committed : AState :=
  {created with world := putToken created.world 4 (some {stage := .awaitingDone})}

theorem repeatedCommitReachable :
    Reachable committed ∧
    step committed commit = .unspecified {name := "xdgActivation.repeatCommit"} ∧
    step committed ⟨4, token, .protocol (.rejectLate "commit")⟩ = .protocolError ⟨4, token, 0⟩ := by
  have h₁ : Reachable bound := .request .initial (request := bind) rfl
  have h₂ : Reachable created := .request h₁ (request := start) rfl
  have h₃ : Reachable committed := .request h₂ (request := commit) rfl
  exact ⟨h₃, rfl, rfl⟩

#print axioms foreignReceiverFrame
#print axioms commitRepeatDisjoint
#print axioms editLateDisjoint
#print axioms doneAfterCommit
#print axioms doneKeepsExistingIssuance
#print axioms secondDoneUnavailable
#print axioms duplicateExactHandleUnavailable
#print axioms tokenRetirementPreservesIssuance
#print axioms managerRetirementPreservesChildren
#print axioms activatePreservesPolicyProjection
#print axioms observedSerialHasSource
#print axioms retiredIncarnationCannotCommence
#print axioms repeatedCommitReachable

end Wayland.XdgActivation
