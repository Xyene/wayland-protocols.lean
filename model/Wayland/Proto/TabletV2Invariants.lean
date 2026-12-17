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
      some (.accept s.world [] none [(axisFeedbackStale a.kind).id]) := by
  simp [rules, axis, stale, Id.run, pure, Clause.test, axisFeedbackCurrent, axisFeedbackStale,
    Guard.ofBool, Decision.ofClause, Decision.withClauses]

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
    ∃ w, rules s id (.foreign r.iface) (.core .destroy) = some (.accept w [] none [(destroyClause r).id]) ∧
      resource w child = resource s.world child := by
  refine ⟨destroyResource s.world id r, ?_, ?_⟩
  · simp [rules, parent, Id.run, pure, Decision.ofClause, Decision.withClauses, destroyClause]
  · exact lookup_filter_other other

theorem proximityRequiresLeave
    (tool : resource w id = some (.tool t))
    (live : (t.phase == .removed) = false)
    (inProximity : t.focus.isSome = true) :
    observe w id (.proximityIn serial tablet surface) =
      .error "proximity_in crossed lifecycle, focus, or tablet seat" := by
  cases h : t.focus <;>
    simp [h, observe, observeWithClause, tool, Resource.removed, live, observePresent, observeIf,
      observationClause, Clause.test, Guard.ofBool, Except.map] at inProximity ⊢

theorem axisFrameResetsSource
    (axis : resource w id = some (.axis a))
    (frame : observe w id .frame = .ok next) :
    resource next id = some (.axis {a with sourcePending := false, activityPending := false}) := by
  simp [observe, observeWithClause, axis, Resource.removed, observePresent, observeIf,
    observationClause, Clause.test, Guard.ofBool] at frame
  split at frame <;> simp [Except.map] at frame
  subst next
  simp [resource, update, World.withData]

theorem removedToolNeverObserved
    (tool : resource w id = some (.tool t)) (removed : t.phase = .removed) :
    observe w id event = .error "event on removed tablet resource" := by
  have self : (Phase.removed == Phase.removed) = true := rfl
  simp [observe, observeWithClause, tool, Resource.removed, removed, self, Except.map]

theorem liveToolRemovedInProximity
    (tool : resource w id = some (.tool t))
    (live : (t.phase == .removed) = false)
    (inProximity : t.focus.isSome = true) :
    observe w id .removed = .error "tool removed without leaving proximity" := by
  cases hf : t.focus <;>
    simp [hf, observe, observeWithClause, tool, Resource.removed, live, observePresent,
      observeIf, observationClause, Clause.test, Guard.ofBool, Except.map] at inProximity ⊢

theorem removedToolRequiresProximityOut
    (_ : Reachable s)
    (tool : resource s.world id = some (.tool t))
    (inProximity : t.focus.isSome = true) :
    ∀ next, observe s.world id .removed ≠ .ok next := by
  intro next h
  by_cases removed : (t.phase == .removed) = true
  · simp [observe, observeWithClause, tool, Resource.removed, removed, Except.map] at h
  · have live : (t.phase == .removed) = false := Bool.eq_false_iff.mpr removed
    rw [liveToolRemovedInProximity tool live inProximity] at h
    cases h

theorem removedToolRejectsSubsequentEvent
    (_ : Reachable s)
    (tool : resource s.world id = some (.tool t))
    (removed : observe s.world id .removed = .ok next) :
    observe next id event = .error "event on removed tablet resource" := by
  by_cases already : (t.phase == .removed) = true
  · simp [observe, observeWithClause, tool, Resource.removed, already, Except.map] at removed
  · simp [observe, observeWithClause, tool, Resource.removed, already, observePresent,
      observeIf, observationClause, Clause.test, Guard.ofBool] at removed
    split at removed <;> simp [Except.map] at removed
    subst next
    exact removedToolNeverObserved (t := {t with phase := .removed, cursor := none})
      (by simp [resource, update, World.withData]) rfl

theorem proximityRecordsSerial
    (tool : resource w id = some (.tool t))
    (entered : observe w id (.proximityIn serial tablet surface) = .ok next) :
    ∃ t', resource next id = some (.tool t') ∧ t'.serial = some serial := by
  by_cases removed : (t.phase == .removed) = true
  · simp [observe, observeWithClause, tool, Resource.removed, removed, Except.map] at entered
  · simp [observe, observeWithClause, tool, Resource.removed, removed, observePresent, observeIf,
      observationClause, Clause.test, Guard.ofBool] at entered
    split at entered <;> simp [Except.map] at entered
    subst next
    let entry : Tool := {t with
      firstTablet := t.firstTablet.or (some tablet)
      focus := some (tablet, surface)
      serial := some serial
      needsMotion := true}
    refine ⟨entry, ?_, rfl⟩
    simp [entry, resource, update, World.withData]

theorem inactiveAndSerialDisjoint (inactive : cursorInactive.Enabled c)
    (serial : cursorSerial.Enabled c) : False := by
  have h := (cursorInactive.test_reflects c).mpr inactive
  have hs := (cursorSerial.test_reflects c).mpr serial
  simp [cursorInactive, cursorSerial, Clause.test, Guard.ofBool] at h hs
  exact (Bool.noConfusion (h.symm.trans hs.1))

theorem axisFeedbackGuardsDisjoint (recent : (axisFeedbackCurrent kind).Enabled args)
    (obsolete : (axisFeedbackStale kind).Enabled args) : False := by
  have h := ((axisFeedbackCurrent kind).test_reflects args).mpr recent
  have hs := ((axisFeedbackStale kind).test_reflects args).mpr obsolete
  rcases args with ⟨w, id, axis, text, serial⟩
  simp [axisFeedbackCurrent, axisFeedbackStale, Clause.test, Guard.ofBool] at h hs
  exact hs h

theorem modeSerialFramesOtherGroups
    (axis : resource w id = some (.axis a))
    (other : a.group ≠ group) :
    resource (rememberModeSerial w group serial) id = some (.axis a) := by
  unfold resource rememberModeSerial World.withData at *
  generalize w.data.resources = resources at *
  induction resources with
  | nil => simp at axis
  | cons head tail ih =>
    rcases head with ⟨key, r⟩
    by_cases atId : id = key
    · subst key
      have data : r = .axis a := by simpa [List.lookup] using axis
      subst r
      simp [other]
    · have unequal : (id == key) = false := by simpa using atId
      simp only [List.lookup, unequal] at axis
      have tailResult := ih axis
      cases r
      all_goals try (simpa [List.lookup, unequal] using tailResult)
      rename_i headAxis
      by_cases memberGroup : headAxis.group = group
      all_goals simpa [List.lookup, unequal, memberGroup] using tailResult

private inductive Prefix where
  | request (r : Request Op)
  | output (id : Id) (ev : Observation)

private def Prefix.apply (s : TabletState) : Prefix → Option TabletState
  | .request r => match Wayland.step rules s r with
    | .ok next _ => some next
    | _ => none
  | .output id ev => (observe s.world id ev).toOption.map (fun w => {s with world := w})

private theorem Prefix.reachable (reachable : Reachable s) (result : Prefix.apply s p = some next) :
    Reachable next := by
  cases p with
  | request r =>
    simp only [Prefix.apply] at result
    cases h : Wayland.step rules s r with
    | ok reached events =>
      simp only [h, Option.some.injEq] at result
      exact result ▸ .request reachable h
    | protocolError _ => simp [h] at result
    | unspecified _ => simp [h] at result
  | output id ev =>
    simp only [Prefix.apply] at result
    cases h : observe s.world id ev with
    | error _ => simp [h, Except.toOption] at result
    | ok w =>
      simp only [h, Except.toOption, Option.map_some, Option.some.injEq] at result
      exact result ▸ .event reachable h

private def run (s : TabletState) : List Prefix → Option TabletState
  | [] => some s
  | p :: ps => (p.apply s).bind (fun t => run t ps)

private theorem runReachable (init : Reachable s) (result : run s ps = some next) :
    Reachable next := by
  induction ps generalizing s with
  | nil => exact Option.some.inj result ▸ init
  | cons p ps ih =>
    simp only [run] at result
    cases h : p.apply s with
    | none => simp [h] at result
    | some t => exact ih (Prefix.reachable init h) (by simpa [h] using result)

private def firstToolOwnsCursor : List Prefix :=
  [.request ⟨2, "wl_seat", .core (.bind (.seat 12) 9)⟩,
   .request ⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   .request ⟨4, managerIface, .core (.bind (.foreign managerIface) 1)⟩,
   .request ⟨3, "wl_compositor", .core (.createSurface 5)⟩,
   .request ⟨3, "wl_compositor", .core (.createSurface 6)⟩,
   .request ⟨4, managerIface, .protocol (.getSeat 7 2)⟩,
   .output 7 (.deviceAdded 8 tabletIface), .output 8 .done,
   .output 7 (.deviceAdded 9 toolIface), .output 9 (.staticDescription "type" 320), .output 9 .done,
   .output 7 (.deviceAdded 10 toolIface), .output 10 (.staticDescription "type" 321), .output 10 .done,
   .output 9 (.proximityIn 21 8 5), .output 9 .motion, .output 9 .frame,
   .request ⟨9, toolIface, .protocol (.setCursor 21 (some 6) 0 0)⟩]

private def init : TabletState := Wayland.initial {}

private def idle : TabletState := (run init firstToolOwnsCursor).getD init

private def active : TabletState :=
  (run idle [.output 10 (.proximityIn 22 8 5), .output 10 .motion, .output 10 .frame]).getD init

private def secondToolRequest (serial : Serial) : Request Op :=
  ⟨10, toolIface, .protocol (.setCursor serial (some 6) 0 0)⟩

private def overlapContext (s : TabletState) (serial : Serial) : CursorRequest :=
  let t := match resource s.world 10 with
    | some (.tool t) => t
    | _ => {seat := 12}
  ⟨s, 10, t, serial, some 6, 0, 0⟩

theorem idleCursorRoleOverlapReachable :
    Reachable idle ∧ cursorInactive.Enabled (overlapContext idle 21) ∧
      cursorConflict.Enabled (overlapContext idle 21) ∧
      cursorShared.Enabled (overlapContext idle 21) ∧
      Wayland.step rules idle (secondToolRequest 21) =
        .unspecified ⟨"tabletV2.inactiveCursorRoleCheck", false⟩ := by
  exact ⟨runReachable .initial (ps := firstToolOwnsCursor) rfl, rfl, rfl, rfl, rfl⟩

theorem staleCursorRoleOverlapReachable :
    Reachable active ∧ cursorSerial.Enabled (overlapContext active 21) ∧
      cursorConflict.Enabled (overlapContext active 21) ∧
      cursorShared.Enabled (overlapContext active 21) ∧
      Wayland.step rules active (secondToolRequest 21) =
        .unspecified ⟨"tabletV2.cursorSerialAndRole", false⟩ := by
  exact ⟨runReachable idleCursorRoleOverlapReachable.1
      (ps := [.output 10 (.proximityIn 22 8 5), .output 10 .motion, .output 10 .frame]) rfl,
    rfl, rfl, rfl, rfl⟩

theorem sharedCursorOverlapReachable :
    Reachable active ∧ cursorConflict.Enabled (overlapContext active 22) ∧
      cursorShared.Enabled (overlapContext active 22) ∧
      Wayland.step rules active (secondToolRequest 22) =
        .unspecified ⟨"tabletV2.cursorSharing", false⟩ :=
  ⟨staleCursorRoleOverlapReachable.1, rfl, rfl, rfl⟩

#print axioms cursorRolePermanent
#print axioms destroyedTabletRequestNeverAccepted
#print axioms obsoleteAxisFeedbackIgnored
#print axioms destroyKeepsChild
#print axioms proximityRequiresLeave
#print axioms axisFrameResetsSource
#print axioms removedToolNeverObserved
#print axioms liveToolRemovedInProximity
#print axioms removedToolRequiresProximityOut
#print axioms removedToolRejectsSubsequentEvent
#print axioms proximityRecordsSerial
#print axioms inactiveAndSerialDisjoint
#print axioms axisFeedbackGuardsDisjoint
#print axioms modeSerialFramesOtherGroups
#print axioms idleCursorRoleOverlapReachable
#print axioms staleCursorRoleOverlapReachable
#print axioms sharedCursorOverlapReachable

end Wayland.TabletV2
