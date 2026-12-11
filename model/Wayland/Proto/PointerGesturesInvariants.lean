import Wayland.Proto.PointerGesturesReplay

namespace Wayland.PointerGestures

theorem sameDomain_comm (a b : Gesture) : a.sameDomain b = b.sameDomain a := by
  unfold Gesture.sameDomain
  rw [Bool.beq_comm (a := a.pointer) (b := b.pointer)]
  congr 1
  cases a.seat with
  | none => cases b.seat <;> rfl
  | some sa =>
    cases b.seat with
    | none => rfl
    | some sb => exact Bool.beq_comm (a := sa) (b := sb)

theorem release_keeps_gestures (w : GWorld) (manager : Id) :
    (releaseManager w manager).data.gestures = w.data.gestures := rfl

theorem release_keeps_gesture_object (w : GWorld) {id manager : Id} (different : id ≠ manager) :
    (releaseManager w manager).get id = w.get id := by
  change (w.live.filter (·.1 != manager)).lookup id = w.live.lookup id
  induction w.live with
  | nil => rfl
  | cons entry tail ih =>
    obtain ⟨key, obj⟩ := entry
    by_cases h : key = manager
    · subst key
      have neq : (id == manager) = false := by
        cases eq : id == manager
        · rfl
        · exact (different (beq_iff_eq.mp eq)).elim
      simp [List.lookup, neq, ih]
    · simp [List.lookup, h, ih]

theorem put_get (d : Data) (id : Id) (g : Gesture) :
    (d.putGesture id g).gesture id = some g := by
  simp [Data.gesture, Data.putGesture]

theorem retire_clears_gesture (w : GWorld) (id : Id) :
    (retireGesture w id).data.gesture id = none := by
  change (w.data.gestures.filter (·.1 != id)).lookup id = none
  induction w.data.gestures with
  | nil => rfl
  | cons entry tail ih =>
    obtain ⟨key, obj⟩ := entry
    by_cases h : key = id
    · subst key
      simpa using ih
    · have neq : (id == key) = false := by
        cases eq : id == key
        · rfl
        · exact (h (beq_iff_eq.mp eq).symm).elim
      simp [List.lookup, h, neq, ih]

theorem hold_requires_version (h : holdConstructor.Enabled c) : 3 ≤ c.version := by
  have enabled := (holdConstructor.test_reflects c).mpr h
  simpa [Clause.test, holdConstructor, Guard.ofBool, constructorAllowed, Kind.constructorSince] using
    (Bool.and_eq_true_iff.mp enabled).1

theorem begin_requires_idle (enabled : beginAllowed c = true) : c.gesture.active = none := by
  exact Option.isNone_iff_eq_none.mp (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp enabled).1).1

theorem begin_excludes_update (enabled : beginAllowed c = true) :
    ¬ swipeUpdate.Enabled ⟨c.world, c.resource, c.gesture⟩ ∧
    ¬ pinchUpdate.Enabled ⟨c.world, c.resource, c.gesture⟩ := by
  have idle := begin_requires_idle enabled
  simp [Clause.Enabled, swipeUpdate, pinchUpdate, Guard.ofBool, idle]

theorem begin_excludes_end (enabled : beginAllowed c = true) (cancelled : Int) :
    endAllowed ⟨⟨c.world, c.resource, c.gesture⟩, cancelled⟩ = false := by
  simp [endAllowed, begin_requires_idle enabled]

theorem hold_has_no_update : Kind.hold.updateClause = none := rfl

theorem start_stores_begin (c : BeginContext) :
    (startGesture c).data.gesture c.resource = some {c.gesture with active := some c.begin} :=
  put_get _ _ _

theorem end_clears_activity (c : EndContext) :
    (finishGesture c).data.gesture c.event.resource =
      some {c.event.gesture with active := none} :=
  put_get _ _ _

theorem begin_excludes_competition {id : Id} {other : Gesture}
    (enabled : beginAllowed c = true)
    (present : (id, other) ∈ c.world.data.gestures) (different : id ≠ c.resource)
    (active : other.active.isSome = true) (kind : other.kind ≠ c.gesture.kind) :
    other.sameDomain c.gesture = false := by
  have noConflict := (Bool.and_eq_true_iff.mp enabled).2
  have excluded : conflictingActive c = false := by
    cases conflict : conflictingActive c <;> simp [conflict] at noConflict ⊢
  cases same : other.sameDomain c.gesture with
  | false => rfl
  | true =>
    have differentKinds : (other.kind != c.gesture.kind) = true := by
      cases hk : other.kind <;> cases hc : c.gesture.kind <;> simp [hk, hc] at kind ⊢ <;> rfl
    have found : conflictingActive c = true := by
      unfold conflictingActive
      apply List.any_eq_true.mpr
      refine ⟨(id, other), present, ?_⟩
      change (id != c.resource && other.active.isSome &&
        other.kind != c.gesture.kind && other.sameDomain c.gesture) = true
      simp [different, active, same, differentKinds]
    simp [found] at excluded

/-- The projected list retains subscriptions to one kind in a domain. The
    archive has no evidence for associating same-kind siblings to physical
    identities, so those subscriptions are allowed to coexist. -/
def Data.NoCompetingKinds (d : Data) : Prop :=
  ∀ a ∈ d.gestures, ∀ b ∈ d.gestures,
    a.1 ≠ b.1 → a.2.active.isSome = true → b.2.active.isSome = true →
      a.2.kind ≠ b.2.kind → a.2.sameDomain b.2 = false

theorem drop_preserves {d : Data} (before : d.NoCompetingKinds) (id : Id) :
    (d.dropGesture id).NoCompetingKinds := by
  intro a ha b hb
  exact before a (List.mem_filter.mp ha).1 b (List.mem_filter.mp hb).1

theorem idle_preserves {d : Data} (before : d.NoCompetingKinds) (gesture : Gesture)
    (idle : gesture.active = none) (id : Id) :
    (d.putGesture id gesture).NoCompetingKinds := by
  intro a ha b hb different activeA activeB kinds
  simp only [Data.putGesture, List.mem_cons, List.mem_filter] at ha hb
  rcases ha with rfl | ⟨ha, _⟩
  · simp [idle] at activeA
  rcases hb with rfl | ⟨hb, _⟩
  · simp [idle] at activeB
  exact before a ha b hb different activeA activeB kinds

theorem start_preserves (before : c.world.data.NoCompetingKinds)
    (enabled : beginAllowed c = true) : (startGesture c).data.NoCompetingKinds := by
  intro a ha b hb different activeA activeB kinds
  simp only [startGesture, World.withData, Data.putGesture, List.mem_cons, List.mem_filter] at ha hb
  rcases ha with rfl | ⟨ha, _⟩
  · rcases hb with rfl | ⟨hb, _⟩
    · exact (different rfl).elim
    · change c.gesture.sameDomain b.2 = false
      rw [sameDomain_comm]
      exact begin_excludes_competition enabled hb (Ne.symm different) activeB (Ne.symm kinds)
  · rcases hb with rfl | ⟨hb, _⟩
    · exact begin_excludes_competition enabled ha different activeA kinds
    · exact before a ha b hb different activeA activeB kinds

theorem finish_preserves (c : EndContext) (before : c.event.world.data.NoCompetingKinds) :
    (finishGesture c).data.NoCompetingKinds :=
  idle_preserves before _ rfl _

-- Each extension effect and each shared frame conserves the projected
-- exclusion property. Begin records the guard of the actual event clause.
inductive LocalStep : GWorld → GWorld → Prop where
  | bind (id version : Nat) : LocalStep w (bindManager w id version)
  | release (id : Id) : LocalStep w (releaseManager w id)
  | create (id pointer : Id) (version : Nat) (kind : Kind) : LocalStep w (newGesture w id pointer version kind)
  | retire (id : Id) : LocalStep w (retireGesture w id)
  | start (enabled : beginAllowed c = true) : LocalStep c.world (startGesture c)
  | finish : LocalStep c.event.world (finishGesture c)
  | frame (data : w'.data.gestures = w.data.gestures) : LocalStep w w'

private theorem runEventClause_step
    (checked : runEventClause clause c reason = .ok (next, tags))
    (projects : clause.test c = true → LocalStep w (clause.effect c)) :
    LocalStep w next := by
  unfold runEventClause at checked
  split at checked
  · rename_i guard
    cases checked
    exact projects guard
  · contradiction

private theorem observeGesture_projects (checked : observeGesture c signal = .ok (next, tags)) :
    LocalStep c.world next := by
  cases signal with
  | «begin» payload =>
    simp only [observeGesture] at checked
    split at checked
    · contradiction
    cases hk : c.gesture.kind <;> simp only [hk, Kind.beginClause] at checked
    all_goals
      apply runEventClause_step checked
      intro enabled
      exact LocalStep.start (c := ⟨c.world, c.resource, c.gesture, payload⟩) enabled
  | update =>
    cases hk : c.gesture.kind
    · simp only [observeGesture, hk, Kind.updateClause] at checked
      exact runEventClause_step checked (fun _ => .frame rfl)
    · simp only [observeGesture, hk, Kind.updateClause] at checked
      exact runEventClause_step checked (fun _ => .frame rfl)
    · simp [observeGesture, hk, Kind.updateClause] at checked
  | «end» cancelled =>
    cases hk : c.gesture.kind <;> simp only [observeGesture, hk, Kind.endClause] at checked
    all_goals exact runEventClause_step checked (fun _ => .finish (c := ⟨c, cancelled⟩))

theorem observe_projects (checked : observe w receiver iface signal = .ok (next, tags)) :
    LocalStep w next := by
  cases lookup : w.data.gesture receiver with
  | none => simp [observe, lookup] at checked
  | some g =>
    simp only [observe, lookup] at checked
    split at checked
    · contradiction
    split at checked
    · contradiction
    split at checked
    · contradiction
    exact observeGesture_projects checked

inductive Reachable : GWorld → Prop where
  | initial : Reachable (Wayland.initial ({} : Data)).world
  | advance : Reachable w → LocalStep w w' → Reachable w'

theorem reachableExclusive (reachable : Reachable w) : w.data.NoCompetingKinds := by
  induction reachable with
  | initial => simp [Data.NoCompetingKinds, Wayland.initial]
  | advance _ moved ih =>
    cases moved with
    | bind => exact ih
    | release => exact ih
    | create => exact idle_preserves ih _ rfl _
    | retire => exact drop_preserves ih _
    | start enabled => exact start_preserves ih enabled
    | finish => exact finish_preserves _ ih
    | frame data => simpa [Data.NoCompetingKinds, data] using ih

-- Two pointer resources on one seat exercise the cross-resource boundary.
-- These model states use the same constructor and delivery updates as replay.
private def fixtureShared : GWorld :=
  let w := (Wayland.initial ({} : Data)).world
  let w := ((w.put 2 (.seat 9)).put 3 (.foreign "wl_pointer")).put 4 (.foreign "wl_pointer")
  let w := w.put 5 (.surface {version := 6})
  learnPointer (learnPointer w 2 3) 2 4

private def fixtureGestures : GWorld :=
  newGesture (newGesture (bindManager fixtureShared 6 3) 7 3 3 .swipe) 8 4 3 .pinch

private def fixturePayload : Begin := ⟨5, 3, 20⟩

private def fixtureSwipe : BeginContext :=
  ⟨fixtureGestures, 7, ⟨.swipe, 3, some 9, 3, none⟩, fixturePayload⟩

theorem crossKindOverlapWitness :
    let w := startGesture fixtureSwipe
    Reachable w ∧
      observe w 8 Kind.pinch.iface (.begin fixturePayload) =
        .error "pointerGestures.overlappingDelivery" := by
  have shared : Reachable fixtureShared := .advance .initial (.frame rfl)
  have manager : Reachable (bindManager fixtureShared 6 3) := .advance shared (.bind 6 3)
  have swipe : Reachable (newGesture (bindManager fixtureShared 6 3) 7 3 3 .swipe) :=
    .advance manager (.create 7 3 3 .swipe)
  have gestures : Reachable fixtureGestures := .advance swipe (.create 8 4 3 .pinch)
  exact ⟨.advance gestures (.start (c := fixtureSwipe) rfl), rfl⟩

theorem newKindAfterEndWitness :
    let w := startGesture fixtureSwipe
    let e : EndContext := ⟨⟨w, 7, ⟨.swipe, 3, some 9, 3, some fixturePayload⟩⟩, 1⟩
    ∃ next tags, observe (finishGesture e) 8 Kind.pinch.iface (.begin fixturePayload) =
      .ok (next, tags) := ⟨_, _, rfl⟩

theorem scopedFrame {id : Id}
    (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame _ outside

#print axioms sameDomain_comm
#print axioms release_keeps_gestures
#print axioms release_keeps_gesture_object
#print axioms put_get
#print axioms retire_clears_gesture
#print axioms hold_requires_version
#print axioms begin_requires_idle
#print axioms begin_excludes_update
#print axioms begin_excludes_end
#print axioms hold_has_no_update
#print axioms start_stores_begin
#print axioms end_clears_activity
#print axioms begin_excludes_competition
#print axioms drop_preserves
#print axioms idle_preserves
#print axioms start_preserves
#print axioms finish_preserves
#print axioms observe_projects
#print axioms reachableExclusive
#print axioms crossKindOverlapWitness
#print axioms newKindAfterEndWitness
#print axioms scopedFrame

end Wayland.PointerGestures
