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
  refine ⟨destroyResource s.world id r, ?_, ?_⟩
  · simp [rules, parent, Id.run, pure]
  · exact lookup_filter_other other

theorem proximityRequiresLeave
    (tool : resource w id = some (.tool t))
    (live : (t.phase == .removed) = false)
    (inProximity : t.focus.isSome = true) :
    observe w id (.proximityIn serial tablet surface) =
      .error "proximity_in crossed lifecycle, focus, or tablet seat" := by
  cases h : t.focus <;>
    simp [h, observe, tool, Resource.removed, live, observePresent, require] at inProximity ⊢
  rfl

theorem axisFrameResetsSource
    (axis : resource w id = some (.axis a))
    (frame : observe w id .frame = .ok next) :
    resource next id = some (.axis {a with sourcePending := false, activityPending := false}) := by
  simp [observe, axis, Resource.removed, observePresent, require] at frame
  split at frame
  · cases frame
    simp [resource, update, World.withData]
  · contradiction

theorem removedToolNeverObserved
    (tool : resource w id = some (.tool t)) (removed : t.phase = .removed) :
    observe w id event = .error "event on removed tablet resource" := by
  have self : (Phase.removed == Phase.removed) = true := rfl
  simp [observe, tool, Resource.removed, removed, self]

theorem proximityRecordsSerial
    (tool : resource w id = some (.tool t))
    (entered : observe w id (.proximityIn serial tablet surface) = .ok next) :
    ∃ t', resource next id = some (.tool t') ∧ t'.serial = some serial := by
  by_cases removed : (t.phase == .removed) = true
  · simp [observe, tool, Resource.removed, removed] at entered
  · simp [observe, tool, Resource.removed, removed, observePresent, require] at entered
    split at entered
    · cases entered
      let entry : Tool := {t with
        firstTablet := t.firstTablet.or (some tablet)
        focus := some (tablet, surface)
        serial := some serial
        needsMotion := true}
      refine ⟨entry, ?_, rfl⟩
      simp [entry, resource, update, World.withData]
    · contradiction

#print axioms cursorRolePermanent
#print axioms destroyedTabletRequestNeverAccepted
#print axioms obsoleteAxisFeedbackIgnored
#print axioms destroyKeepsChild
#print axioms proximityRequiresLeave
#print axioms axisFrameResetsSource
#print axioms removedToolNeverObserved
#print axioms proximityRecordsSerial

end Wayland.TabletV2
