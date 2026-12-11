import Wayland.Proto.VirtualPointer

namespace Wayland.VirtualPointer

theorem foreignReceiverFrame (s : VPState) (id : Id) (obj : Object) (action : Action Op)
    (outside : interfaces.contains obj.iface = false) :
    rules s id obj action = none := by
  cases obj with
  | foreign iface =>
    simp only [interfaces, Object.iface, List.contains_cons, List.contains_nil, Bool.or_false,
      Bool.or_eq_false_iff] at outside
    unfold rules
    simp only [outside.1, outside.2, Bool.false_eq_true, ite_false]
  | compositor _ | seat _ | surface _ => rfl

theorem constructionRecordsRequestedBindings (c : Construction)
    (accepted : c.create = .accept next events roles marks) :
    next.get c.newId = some (.foreign pointerIface) ∧
      next.data.pointers c.newId = some
        ⟨c.version, (c.seat.resolveSeat c.world).join, (c.output.resolveOutput c.world).join, [], 0⟩ ∧
      next.data.managers = c.world.data.managers ∧ events = [] ∧ roles = none := by
  cases accepted
  simp [setPointer, World.withData, World.put, World.get]

theorem constructionPreservesSibling (c : Construction) (other : Id) (different : other ≠ c.newId)
    (accepted : c.create = .accept next events roles marks) :
    next.data.pointers other = c.world.data.pointers other := by
  cases accepted
  simp [setPointer, World.withData, World.put, different]

theorem versionExcludesCreation (c : Construction) (unavailable : outputVersionClause.Enabled c) :
    ¬ createWithOutputClause.Enabled c := by
  intro enabled
  change c.version < 2 at unavailable
  change c.valid = true ∧ 2 ≤ c.version at enabled
  omega

theorem compatibleConstructors (c : Construction) :
    createClause.effect c = createWithOutputClause.effect c := rfl

theorem resolvedSeatComesFromBinding (world : VPWorld) (seat : Binding) (key : Id)
    (bound : seat.resolveSeat world = some (some key)) :
    ∃ resource, seat = .object resource ∧ world.seatKey resource = some key := by
  cases seat with
  | omitted | «opaque» => simp [Binding.resolveSeat] at bound
  | object id =>
    cases observed : world.seatKey id <;> simp [Binding.resolveSeat, observed] at bound
    exact ⟨id, rfl, by simpa [observed] using bound⟩

theorem resolvedOutputIsLive (world : VPWorld) (output : Binding) (id : Id)
    (bound : output.resolveOutput world = some (some id)) :
    output = .object id ∧
      world.liveRecipient ⟨id, "wl_output", "create_virtual_pointer_with_output", []⟩ = true := by
  cases output with
  | omitted | «opaque» => simp [Binding.resolveOutput] at bound
  | object resource =>
    simp only [Binding.resolveOutput] at bound
    split at bound
    · rename_i live
      simp only [Option.some.injEq] at bound
      subst resource
      exact ⟨rfl, live⟩
    · contradiction

theorem managerRetirementKeepsChildren (c : Retirement)
    (accepted : destroyManagerClause.effect c = .accept next events roles marks) :
    next.data.pointers = c.world.data.pointers ∧ next.data.managers c.target = none := by
  cases accepted
  simp [setManager, World.withData, World.kill]

theorem pointerRetirementClearsEntry (c : Retirement)
    (accepted : destroyPointerClause.effect c = .accept next events roles marks) :
    next.data.pointers c.target = none ∧ next.dead.contains c.target = true ∧
      next.data.managers = c.world.data.managers := by
  cases accepted
  simp [setPointer, World.withData, World.kill]

theorem destroyedReceiverRejects (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events := Wayland.stepRejectsDead dead

theorem updateRecordsOnlyThisPointer (c : Update) (req : PointerRequest)
    (accepted : c.record req = .accept next events roles marks) :
    next.data.pointers c.target = some {c.pointer with pendingRev := req :: c.pointer.pendingRev} ∧
      (∀ id, id ≠ c.target → next.data.pointers id = c.world.data.pointers id) ∧
      next.data.managers = c.world.data.managers ∧
      next.withData () = c.world.withData () ∧ events = [] ∧ roles = none := by
  cases accepted
  simp [setPointer, World.withData]
  intro id different equal
  exact (different equal).elim

theorem frameClearsPendingGroup (c : Update)
    (accepted : frameClause.effect c = .accept next events roles marks) :
    next.data.pointers c.target =
      some {c.pointer with pendingRev := [], completedFrames := c.pointer.completedFrames + 1} ∧
      (∀ id, id ≠ c.target → next.data.pointers id = c.world.data.pointers id) ∧
      next.data.managers = c.world.data.managers ∧
      next.withData () = c.world.withData () ∧ events = [] ∧ roles = none := by
  cases accepted
  simp [setPointer, World.withData]
  intro id different equal
  exact (different equal).elim

theorem inRangeExcludesOutOfRange (c : AbsoluteMotion)
    (inside : absoluteMotionClause.Enabled c) : ¬ absoluteMotionRangeGap.Enabled c := by
  change c.x ≤ c.xExtent ∧ c.y ≤ c.yExtent at inside
  change ¬ (c.xExtent < c.x ∨ c.yExtent < c.y)
  intro outside
  cases outside with
  | inl x => exact UInt32.not_lt.mpr inside.1 x
  | inr y => exact UInt32.not_lt.mpr inside.2 y

theorem axisSourceClausesExclusive (c : AxisSource) (enabled : axisSourceClause.Enabled c) :
    ¬ invalidAxisSourceClause.Enabled c := by
  change axisSourceValid c.source = true at enabled
  change ¬ (!axisSourceValid c.source) = true
  simp [enabled]

theorem axisClausesSelectOne (c : Axis) :
    (Clause.active axisClauses .arguments [] c).length = 1 := by
  have phase : (Phase.arguments == Phase.arguments) = true := rfl
  cases h : axisValid c.axis <;> cases k : c.kind <;>
    simp [axisClauses, Clause.active, Clause.test, axisValueClause, axisStopClause,
      axisDiscreteClause, invalidAxisClause, Guard.ofBool, phase, h, k]

theorem invalidAxisSelectsError (c : Axis) (invalid : axisValid c.axis = false) :
    applyAxis c = Decision.ofClause invalidAxisClause c := by
  have phase : (Phase.arguments == Phase.arguments) = true := rfl
  simp [applyAxis, axisClauses, Clause.active, Clause.test, axisValueClause, axisStopClause,
    axisDiscreteClause, invalidAxisClause, Guard.ofBool, phase, invalid]

private def bindManager : Request Op := ⟨2, managerIface, .core (.bind (.foreign managerIface) 1)⟩
private def createPointer : Request Op := ⟨2, managerIface, .protocol (.create .omitted 4)⟩

theorem versionAndFreshnessOverlapReachable :
    ∃ s, step (initial ({} : Data)) bindManager = .ok s [] ∧
      outputVersionClause.Enabled ⟨s.world, 1, .omitted, .omitted, 2⟩ ∧
      (⟨s.world, 1, .omitted, .omitted, 2⟩ : Construction).valid = false ∧
      step s ⟨2, managerIface, .protocol (.createWithOutput .omitted .omitted 2)⟩ =
        .unspecified {name := "virtualPointer.constructorErrorOverlap", requiresError := true} := by
  let w := setManager ((initial ({} : Data)).world.put 2 (.foreign managerIface)) 2 (some 1)
  exact ⟨{world := w}, rfl, by change 1 < 2; decide, rfl, rfl⟩

theorem bothCoordinatesOutOfRangeReachable :
    ∃ s t p, step (initial ({} : Data)) bindManager = .ok s [] ∧
      step s createPointer = .ok t [] ∧
      t.world.data.pointers 4 = some p ∧
      (1 : UInt32) < 2 ∧ (1 : UInt32) < 3 ∧
      absoluteMotionRangeGap.Enabled ⟨⟨t.world, 4, p⟩, 0, 2, 3, 1, 1⟩ ∧
      step t ⟨4, pointerIface, .protocol (.pointer (.motion_absolute 0 2 3 1 1))⟩ =
        .unspecified {name := "virtualPointer.absoluteOutOfRange"} := by
  let w := setManager ((initial ({} : Data)).world.put 2 (.foreign managerIface)) 2 (some 1)
  let p : Pointer := ⟨1, none, none, [], 0⟩
  let t := setPointer (w.put 4 (.foreign pointerIface)) 4 (some p)
  exact ⟨{world := w}, {world := t}, p, rfl, rfl, rfl, by decide, by decide,
    by change (1 : UInt32) < 2 ∨ (1 : UInt32) < 3; decide, rfl⟩

#print axioms foreignReceiverFrame
#print axioms constructionRecordsRequestedBindings
#print axioms constructionPreservesSibling
#print axioms versionExcludesCreation
#print axioms compatibleConstructors
#print axioms resolvedSeatComesFromBinding
#print axioms resolvedOutputIsLive
#print axioms managerRetirementKeepsChildren
#print axioms pointerRetirementClearsEntry
#print axioms destroyedReceiverRejects
#print axioms updateRecordsOnlyThisPointer
#print axioms frameClearsPendingGroup
#print axioms inRangeExcludesOutOfRange
#print axioms axisSourceClausesExclusive
#print axioms axisClausesSelectOne
#print axioms invalidAxisSelectsError
#print axioms versionAndFreshnessOverlapReachable
#print axioms bothCoordinatesOutOfRangeReachable

end Wayland.VirtualPointer
