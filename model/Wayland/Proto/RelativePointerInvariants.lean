import Wayland.Proto.RelativePointer

namespace Wayland.RelativePointer

theorem foreignReceiverFrame (s : RelativeState) (id : Id) (obj : Object) (action : Action Op)
    (h : interfaces.contains obj.iface = false) :
    rules s id obj action = none := by
  cases obj with
  | foreign iface =>
    simp only [interfaces, Object.iface, List.contains_cons, List.contains_nil, Bool.or_false,
      Bool.or_eq_false_iff] at h
    unfold rules
    simp only [h.1, h.2, Bool.false_eq_true, ite_false]
  | compositor _ | seat _ | surface _ => rfl

theorem learnedPointerKeepsChildren (w : RelativeWorld) (seatObject pointer : Id) :
    (learnPointer w seatObject pointer).data.listeners = w.data.listeners := by
  unfold learnPointer
  split
  · split <;> rfl
  · rfl

theorem releasedPointerKeepsChildren (w : RelativeWorld) (pointer : Id) :
    (forgetPointer w pointer).data.listeners = w.data.listeners := rfl

theorem constructorSource (c : Construction) (enabled : createClause.Enabled c) :
    c.world.fresh c.newId = true ∧ livePointer c.world c.pointer = true ∧
      c.world.data.pointerSeats c.pointer = some c.seat := enabled

theorem invalidArgumentsExcludeCreation (c : Construction)
    (invalid : c.world.fresh c.newId = false ∨ livePointer c.world c.pointer = false) :
    ¬ createClause.Enabled c := by
  intro enabled
  obtain ⟨fresh, pointer, _⟩ := constructorSource c enabled
  cases invalid with
  | inl badId => simp [badId] at fresh
  | inr badPointer => simp [badPointer] at pointer

theorem missingSeatExcludesCreation (c : Construction)
    (missing : c.world.data.pointerSeats c.pointer = none) :
    ¬ createClause.Enabled c := by
  intro enabled
  have known := (constructorSource c enabled).2.2
  simp [missing] at known

theorem constructorAttachesSeat (c : Construction)
    (accepted : createClause.effect c = .accept next events role marks) :
    next.data.listeners c.newId = some ⟨c.pointer, c.seat⟩ ∧
      next.get c.newId = some (.foreign pointerIface) := by
  cases accepted
  simp [setListener, World.withData, World.put, World.get]

theorem constructorFramesSibling (c : Construction) (id : Id)
    (accepted : createClause.effect c = .accept next events role marks)
    (other : id ≠ c.newId) :
    next.data.listeners id = c.world.data.listeners id := by
  cases accepted
  simp [setListener, World.withData, World.put, other]

theorem managerRetirementKeepsChildren (c : Retirement)
    (accepted : retireManagerClause.effect c = .accept next events role marks) :
    next.data.listeners = c.world.data.listeners := by
  cases accepted
  rfl

theorem childRetirementFramesSibling (c : Retirement)
    (accepted : retirePointerClause.effect c = .accept next events role marks) :
    next.data.listeners c.object = none ∧
      ∀ id, id ≠ c.object → next.data.listeners id = c.world.data.listeners id := by
  cases accepted
  constructor
  · simp [setListener, World.withData, World.kill]
  · intro id other
    simp [setListener, World.withData, World.kill, other]

theorem destroyedReceiverRejects (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events := Wayland.stepRejectsDead dead

theorem acceptedMotionUsesSeatFocus (s : RelativeState) (object : Id) (motion : Motion)
    (accepted : observeMotion s object motion = .ok (focus, delivered)) :
    ∃ listener, s.world.data.listeners object = some listener ∧
      s.input.focused listener.seat .pointer = some focus ∧
      s.world.liveRecipient ⟨object, pointerIface, "relative_motion", []⟩ = true ∧
      delivered = motion := by
  unfold observeMotion at accepted
  cases entry : s.world.data.listeners object with
  | none => simp [entry] at accepted
  | some listener =>
    cases focused : s.input.focused listener.seat .pointer with
    | none => simp [entry, focused] at accepted
    | some current =>
      simp only [entry, focused] at accepted
      split at accepted
      · rename_i good
        have live := ((focusedMotionClause.test_reflects
          ⟨s, object, listener, current, motion⟩).mp good).1
        cases accepted
        exact ⟨listener, rfl, focused, live, rfl⟩
      · contradiction

theorem motionTimestampFitsWire (motion : Motion) : motion.microseconds < 2^64 := by
  cases motion with
  | relative_motion hi lo _ _ _ _ =>
    have high := UInt32.toNat_lt_size hi
    have low := UInt32.toNat_lt_size lo
    change hi.toNat < 4294967296 at high
    change lo.toNat < 4294967296 at low
    change hi.toNat * 4294967296 + lo.toNat < 18446744073709551616
    omega

#print axioms foreignReceiverFrame
#print axioms learnedPointerKeepsChildren
#print axioms releasedPointerKeepsChildren
#print axioms constructorSource
#print axioms invalidArgumentsExcludeCreation
#print axioms missingSeatExcludesCreation
#print axioms constructorAttachesSeat
#print axioms constructorFramesSibling
#print axioms managerRetirementKeepsChildren
#print axioms childRetirementFramesSibling
#print axioms destroyedReceiverRejects
#print axioms acceptedMotionUsesSeatFocus
#print axioms motionTimestampFitsWire

end Wayland.RelativePointer
