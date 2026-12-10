import Wayland.Proto.TabletV2

namespace Wayland.TabletV2

variable {id child : Id}

inductive Reachable : TabletState → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | event {receiver : Id} :
    Reachable s → observe s.world receiver event = .ok w → Reachable {s with world := w}

-- Evolves also starts from an arbitrary intermediate reachable state.
inductive Evolves (start : TabletState) : TabletState → Prop where
  | refl : Evolves start start
  | request : Evolves start s → Wayland.step rules s r = .ok next events → Evolves start next
  | event {receiver : Id} :
    Evolves start s → observe s.world receiver event = .ok w → Evolves start {s with world := w}

theorem cursorRolePermanent (path : Evolves start finish)
    (assigned : start.roles surface = some (cursorRole tool)) :
    finish.roles surface = some (cursorRole tool) := by
  induction path with
  | refl => exact assigned
  | request _ step ih => exact stepKeepsRole step ih
  | event _ _ ih => exact ih

theorem destroyedTabletRequestNeverAccepted
    (retired : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead retired

theorem obsoleteAxisFeedbackIgnored
    (axis : resource s.world id = some (.axis a))
    (stale : a.serial ≠ some serial) :
    rules s id (.foreign a.kind.iface) (.protocol (.axisFeedback text serial)) =
      some (.accept s.world) := by
  simp [rules, axis, stale, Id.run, pure]

private theorem lookup_filter_other {xs : List (Id × Resource)} (other : child ≠ id) :
    (xs.filter (·.1 != id)).lookup child = xs.lookup child := by
  induction xs with
  | nil => rfl
  | cons entry xs ih =>
    obtain ⟨key, value⟩ := entry
    by_cases keyId : key = id
    · subst key
      have eqFalse : (child == id) = false := by simpa using other
      simp [List.lookup, eqFalse, ih]
    · simp [List.lookup, keyId, ih]

theorem destroyKeepsChild (other : child ≠ id)
    (parent : resource s.world id = some r) :
    ∃ w, rules s id (.foreign r.iface) (.core .destroy) = some (.accept w) ∧
      resource w child = resource s.world child := by
  refine ⟨remove s.world id, ?_, ?_⟩
  · simp [rules, parent, Id.run, pure]
  · exact lookup_filter_other other

theorem proximityRequiresLeave
    (tool : resource w id = some (.tool t))
    (inProximity : t.focus.isSome = true) :
    observe w id (.proximityIn serial tablet surface) =
      .error "proximity_in crossed lifecycle, focus, or tablet seat" := by
  cases h : t.focus <;>
    simp [h, observe, tool, require] at inProximity ⊢
  rfl

theorem axisFrameResetsSource
    (axis : resource w id = some (.axis a))
    (frame : observe w id .frame = .ok next) :
    resource next id = some (.axis {a with sourcePending := false, activityPending := false}) := by
  simp [observe, axis, require] at frame
  split at frame
  · cases frame
    simp [resource, update, World.withData]
  · contradiction

#print axioms cursorRolePermanent
#print axioms destroyedTabletRequestNeverAccepted
#print axioms obsoleteAxisFeedbackIgnored
#print axioms destroyKeepsChild
#print axioms proximityRequiresLeave
#print axioms axisFrameResetsSource

end Wayland.TabletV2
