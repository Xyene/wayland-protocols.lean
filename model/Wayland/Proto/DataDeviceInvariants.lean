import Wayland.Proto.DataDeviceReplay

namespace Wayland.DataDevice

inductive Reachable : DState → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | observe : Reachable s → Reachable
      {s with world := observeMessage s.world msg, input := Replay.inputEvent s.input msg}

inductive Continues : DState → DState → Prop
  | refl : Continues s s
  | request : Continues first s → Wayland.step rules s r = .ok next events → Continues first next
  | observe : Continues first s → Continues first
      {s with world := observeMessage s.world msg, input := Replay.inputEvent s.input msg}

theorem dragIconPermanent (later : Continues first last)
    (assigned : first.roles surface = some dragIcon) : last.roles surface = some dragIcon := by
  induction later with
  | refl => exact assigned
  | request _ step keeps => exact stepKeepsRole step keeps
  | observe _ keeps => exact keeps

theorem destroyedNeverOK (_ : Reachable s) (dead : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead dead

theorem finishNeedsDropAndNegotiation (h : finishFault o = none) :
    o.phase = .dropped ∧ o.accepted.isSome = true ∧ o.action ≠ 0 ∧ o.action ≠ 4 := by
  unfold finishFault at h
  split at h
  · contradiction
  split at h
  · contradiction
  split at h
  · contradiction
  split at h
  · contradiction
  · rename_i valid
    refine ⟨?_, ?_, fun eq => valid (.inr (.inr (.inl eq))), ?_⟩
    · by_contra phase
      exact valid (.inl phase)
    · cases mime : o.accepted with
      | none => exact False.elim (valid (.inr (.inl mime)))
      | some => rfl
    · exact fun eq => valid (.inr (.inr (.inr eq)))

theorem invalidatedTouchCannotGrab
    (absent : ∀ entry ∈ s.contacts, entry.1.1 ≠ seat) :
    activeTouchGrab s seat origin serial = false := by
  unfold activeTouchGrab
  apply List.any_eq_false.mpr
  intro entry present
  obtain ⟨⟨key, contact⟩, target⟩ := entry
  have unequal : key ≠ seat := absent _ present
  simp [unequal]

theorem repeatSourceActionsRequiresError {srcId : Id} (valid : validMask mask = true)
    (previous : src.actions.isSome = true) :
    sourceActionsRule w srcId src mask = gap "sourceActionsTiming" true := by
  simp [sourceActionsRule, valid, previous]

theorem sourceUseCannotBeRepeated {srcId : Id} (present : w.data.sources.lookup srcId = some src)
    (used : src.used.isSome = true) :
    selectionRule w (some srcId) = gap "usedSource" := by
  simp [selectionRule, present, used, Id.run, pure]

#print axioms dragIconPermanent
#print axioms destroyedNeverOK
#print axioms finishNeedsDropAndNegotiation
#print axioms invalidatedTouchCannotGrab
#print axioms repeatSourceActionsRequiresError
#print axioms sourceUseCannotBeRepeated

end Wayland.DataDevice
