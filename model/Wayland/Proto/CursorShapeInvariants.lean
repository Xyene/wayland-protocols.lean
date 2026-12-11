import Wayland.Proto.CursorShapeReplay
import Wayland.Proto.SeatReplay

open Lean

namespace Wayland.CursorShape

theorem foreignReceiverFrame (s : ShapeState) (id : Id) (obj : Object) (action : Action Op)
    (outside : interfaces.contains obj.iface = false) :
    rules s id obj action = none := by
  cases obj with
  | foreign iface =>
    simp only [interfaces, Object.iface, List.contains_cons, List.contains_nil, Bool.or_false,
      Bool.or_eq_false_iff] at outside
    unfold rules
    simp only [outside.1, outside.2, Bool.false_eq_true, ite_false]
  | compositor _ | seat _ | surface _ => rfl

theorem learnedPointerPreservesDevices (w : ShapeWorld) (seat pointer : Id) :
    (learnPointer w seat pointer).data.devices = w.data.devices := by
  unfold learnPointer
  split
  · split <;> rfl
  · rfl

theorem proximityPreservesDevices (w : ShapeWorld) (tool : Id) (focus : Option (Serial × Id)) :
    (observeProximity w tool focus).data.devices = w.data.devices := rfl

theorem managerDestroyPreservesDevices (c : Retirement)
    (accepted : destroyManager.effect c = .accept next events role marks) :
    next.data.devices = c.world.data.devices := by
  cases accepted
  rfl

theorem deviceDestroyPreservesCursor (c : Retirement)
    (accepted : destroyDevice.effect c = .accept next events role marks) :
    next.data.cursors = c.world.data.cursors := by
  cases accepted
  rfl

theorem deadDeviceRejects (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events := Wayland.stepRejectsDead dead

theorem constructorsDisjoint (c : Constructor) :
    ¬ (createPointer.Enabled c ∧ createTablet.Enabled c) := by
  rintro ⟨pointer, tablet⟩
  cases shape : c.source with
  | pointer => simp [Clause.Enabled, createTablet, Guard.ofBool, shape] at tablet
  | tablet => simp [Clause.Enabled, createPointer, Guard.ofBool, shape] at pointer

theorem v2ShapeBoundary :
    shapeValid 1 35 = false ∧ shapeValid 1 36 = false ∧
      shapeValid 2 35 = true ∧ shapeValid 2 36 = true := by decide

theorem changeShapeRequiresEvidence (c : SetShape) (enabled : changeShape.Enabled c) :
    c.available = true ∧ c.matchingSerial = some true ∧
      shapeValid c.device.version c.value = true ∧ c.focus = some true := by
  have h : ((c.available && c.matchingSerial == some true) &&
      shapeValid c.device.version c.value && c.focus == some true) = true := enabled
  simpa [and_assoc] using h

theorem shapeChangeFramesCore (c : SetShape)
    (accepted : changeShape.effect c = .accept next events role marks) :
    next.withData () = c.state.world.withData () ∧ events = [] ∧ role = none := by
  cases accepted
  exact ⟨rfl, rfl, rfl⟩

theorem unfocusedAndChangeDisjoint (c : SetShape) :
    ¬ (noFocus.Enabled c ∧ changeShape.Enabled c) := by
  rintro ⟨unfocused, change⟩
  have focus := (changeShapeRequiresEvidence c change).2.2.2
  simp [Clause.Enabled, noFocus, Guard.ofBool, focus] at unfocused

theorem ignoredAndChangeDisjoint (c : SetShape) :
    ¬ (staleSerial.Enabled c ∧ changeShape.Enabled c) := by
  rintro ⟨stale, change⟩
  have serial := (changeShapeRequiresEvidence c change).2.1
  simp [Clause.Enabled, staleSerial, Guard.ofBool, serial] at stale

theorem errorAndChangeDisjoint (c : SetShape) :
    ¬ (invalidShape.Enabled c ∧ changeShape.Enabled c) := by
  rintro ⟨invalid, change⟩
  have valid := (changeShapeRequiresEvidence c change).2.2.1
  simp [Clause.Enabled, invalidShape, Guard.ofBool, valid] at invalid

theorem inactiveExcludesUsableDevice (c : SetShape) (inactive : setInactive.Enabled c) :
    c.available = false := by
  have inert : c.device.inert = true := inactive
  simp [SetShape.available, inert]

theorem ignoredAndUnfocusedDisjoint (c : SetShape) :
    ¬ (staleSerial.Enabled c ∧ noFocus.Enabled c) := by
  rintro ⟨stale, unfocused⟩
  have serial : c.matchingSerial = some true := by
    have h : ((c.available && c.matchingSerial == some true) &&
        shapeValid c.device.version c.value && c.focus == some false) = true := unfocused
    simpa using ((Bool.and_eq_true_iff.mp
      (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp h).1).1).2)
  simp [Clause.Enabled, staleSerial, Guard.ofBool, serial] at stale

theorem errorAndUnfocusedDisjoint (c : SetShape) :
    ¬ (invalidShape.Enabled c ∧ noFocus.Enabled c) := by
  rintro ⟨invalid, unfocused⟩
  have h : ((c.available && c.matchingSerial == some true) &&
      shapeValid c.device.version c.value && c.focus == some false) = true := unfocused
  have valid := (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp h).1).2
  simp [Clause.Enabled, invalidShape, Guard.ofBool, valid] at invalid

private def pointerPrefixModel := Seat.protocol.scoped.product protocol.scoped

private def accepted (s : State (Seat.Data × Data)) (r : Request (Sum Seat.Op Op)) :
    Option (State (Seat.Data × Data)) :=
  match Wayland.step pointerPrefixModel.rules s r with
  | .ok next [] => some next
  | _ => none

private def pointerPrefix : Option SetShape := do
  let s ← accepted (initial pointerPrefixModel.initial) ⟨3, "wl_seat", .core (.bind (.seat 20) 9)⟩
  let capability : Replay.Message :=
    ⟨"event", 1, 3, "wl_seat", "capabilities", #[toJson (1 : Nat)], some 20, none, .null, none⟩
  let s := {s with world := pointerPrefixModel.observe s.world capability}
  let s ← accepted s ⟨4, "wl_compositor", .core (.bind (.compositor 6) 6)⟩
  let s ← accepted s ⟨4, "wl_compositor", .core (.createSurface 5)⟩
  let s ← accepted s ⟨5, "wl_surface", .core (.attach true 0 0)⟩
  let s ← accepted s ⟨5, "wl_surface", .core .commit⟩
  let s ← accepted s ⟨3, "wl_seat", .protocol (.inl (.getPointer 6 true))⟩
  let create : Replay.Message :=
    ⟨"request", 2, 3, "wl_seat", "get_pointer", #[toJson (6 : Nat)], some 20, none, .null, none⟩
  let s := {s with world := pointerPrefixModel.observeRequest s.world create}
  let s ← accepted s ⟨7, managerIface, .core (.bind (.foreign managerIface) 2)⟩
  let s ← accepted s ⟨7, managerIface, .protocol (.inr (.getPointer 8 6))⟩
  let enter : Replay.Message :=
    ⟨"event", 3, 6, "wl_pointer", "enter", #[toJson (11 : Nat), toJson (5 : Nat)],
      some 20, none, .null, none⟩
  let s := {s with input := Replay.inputEvent s.input enter}
  let device ← s.world.data.2.devices.lookup 8
  return ⟨s.withData s.world.data.2, 8, device, 12, 0⟩

theorem invalidAndStaleReachable :
    ∃ c, pointerPrefix = some c ∧ c.available = true ∧ c.focus = some true ∧
      staleSerial.Enabled c ∧ invalidShape.Enabled c ∧
      setShape c = .gap {name := "cursorShape.invalidAndStale"} [staleSerial.id, invalidShape.id] := by
  refine ⟨_, rfl, rfl, rfl, ?_, ?_, rfl⟩
  · exact (staleSerial.test_reflects _).mp rfl
  · exact (invalidShape.test_reflects _).mp rfl

#print axioms foreignReceiverFrame
#print axioms learnedPointerPreservesDevices
#print axioms proximityPreservesDevices
#print axioms managerDestroyPreservesDevices
#print axioms deviceDestroyPreservesCursor
#print axioms deadDeviceRejects
#print axioms constructorsDisjoint
#print axioms v2ShapeBoundary
#print axioms changeShapeRequiresEvidence
#print axioms shapeChangeFramesCore
#print axioms unfocusedAndChangeDisjoint
#print axioms ignoredAndChangeDisjoint
#print axioms errorAndChangeDisjoint
#print axioms inactiveExcludesUsableDevice
#print axioms ignoredAndUnfocusedDisjoint
#print axioms errorAndUnfocusedDisjoint
#print axioms invalidAndStaleReachable

end Wayland.CursorShape
