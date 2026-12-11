import Wayland.Proto.PointerConstraintsReplay
import Wayland.Proto.SeatReplay

open Replay

namespace Wayland.PointerConstraints

theorem slotExclusivity (s : ConstraintState) :
    Exclusive s.world.data.slots.entries :=
  s.world.data.slots.exclusive

theorem surfaceCommitAppliesPending (c : Constraint) :
    c.commit.region = c.nextRegion.getD c.region ∧
    c.commit.hint = c.nextHint.or c.hint ∧
    c.commit.nextRegion = none ∧ c.commit.nextHint = none :=
  ⟨rfl, rfl, rfl, rfl⟩

theorem regionProxyUpdateKeepsSnapshots (d : Data) (region : Id) (revision : Option Nat) :
    (d.noteRegion region revision).slots = d.slots := rfl

theorem pointerBindingKeepsExistingConstraints (d : Data) (pointer seat : Id) :
    (d.notePointer pointer seat).slots = d.slots := rfl

theorem waitingLockBecomesDefunct : Phase.waiting.detach .lock = .defunct := rfl

theorem oneshotCannotReactivate :
    Phase.active.deactivate .oneshot = .defunct ∧
      (Phase.active.deactivate .oneshot).activate = .defunct :=
  ⟨rfl, rfl⟩

theorem persistentCanReactivate :
    Phase.active.deactivate .persistent = .waiting ∧
      (Phase.active.deactivate .persistent).activate = .active :=
  ⟨rfl, rfl⟩

theorem retiredReceiverCannotStep {s : ConstraintState} {r : Request Op}
    (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step rules s r ≠ .ok next events :=
  stepRejectsDead dead

theorem privateFrame {s : ConstraintState} {id : Id}
    (foreign : interfaces.contains obj.iface = false) : rules s id obj action = none := by
  simp only [interfaces, List.contains_cons, List.contains_nil, Bool.or_false] at foreign
  simp only [Bool.or_eq_false_iff] at foreign
  rcases foreign with ⟨manager, lock, confine⟩
  have manager' : obj.iface ≠ managerInterface := by
    intro eq
    simp [eq] at manager
  have lock' : obj.iface ≠ Kind.lock.interface := by
    intro eq
    simp [eq] at lock
  have confine' : obj.iface ≠ Kind.confine.interface := by
    intro eq
    simp [eq] at confine
  simp [rules, manager', lock', confine']

theorem createEffectsExcludeFaults {c : Create}
    (selected : createLock.Enabled c ∨ createConfinement.Enabled c) :
    alreadyConstrained.test c = false ∧ unknownLifetime.test c = false := by
  rcases selected with selected | selected
  · change (((c.kind == .lock) && !alreadyConstrained.test c) && !unknownLifetime.test c) = true at selected
    simp at selected
    exact ⟨selected.1.2, selected.2⟩
  · change (((c.kind == .confine) && !alreadyConstrained.test c) && !unknownLifetime.test c) = true at selected
    simp at selected
    exact ⟨selected.1.2, selected.2⟩

private def expectedClause : Kind → Signal → Clause Observation Signal
  | .lock, .activate => lockActivated
  | .confine, .activate => confinementActivated
  | .lock, .deactivate => lockDeactivated
  | .confine, .deactivate => confinementDeactivated

private theorem kindsDiffer : (Kind.lock == Kind.confine) = false := rfl
private theorem reverseKindsDiffer : (Kind.confine == Kind.lock) = false := rfl
private theorem signalsDiffer : (Signal.activate == Signal.deactivate) = false := rfl
private theorem reverseSignalsDiffer : (Signal.deactivate == Signal.activate) = false := rfl

private theorem lifecycleClauseFixed {ctx : Observation} {clause : Clause Observation Signal}
    (member : clause ∈ [lockActivated, confinementActivated, lockDeactivated, confinementDeactivated])
    (enabled : clause.Enabled ctx) :
    clause = expectedClause ctx.child.kind ctx.signal := by
  simp only [List.mem_cons, List.not_mem_nil, or_false] at member
  rcases member with rfl | rfl | rfl | rfl <;>
    cases kind : ctx.child.kind <;> cases signal : ctx.signal <;>
    simp_all [expectedClause, Clause.Enabled, Guard.ofBool, lockActivated, confinementActivated,
      lockDeactivated, confinementDeactivated, kindsDiffer, reverseKindsDiffer, signalsDiffer,
      reverseSignalsDiffer]

theorem lifecycleEventsAreExclusive {ctx : Observation} {a b : Clause Observation Signal}
    (ha : a ∈ Clause.active [lockActivated, confinementActivated, lockDeactivated,
      confinementDeactivated] .state [] ctx)
    (hb : b ∈ Clause.active [lockActivated, confinementActivated, lockDeactivated,
      confinementDeactivated] .state [] ctx) : a = b := by
  have member {c} (h : c ∈ Clause.active [lockActivated, confinementActivated, lockDeactivated,
      confinementDeactivated] .state [] ctx) :
      c ∈ [lockActivated, confinementActivated, lockDeactivated, confinementDeactivated] :=
    (List.mem_filter.mp (List.mem_filter.mp h).1).1
  exact (lifecycleClauseFixed (member ha) (Clause.mem_active_enabled ha)).trans
    (lifecycleClauseFixed (member hb) (Clause.mem_active_enabled hb)).symm

namespace Overlap

private def composed := Seat.protocol.scoped.product PointerConstraints.protocol.scoped
abbrev CombinedState := State (Seat.Data × Data)

structure Operation where
  message : Message
  action : Action (Sum Seat.Op Op)

private def initialState : CombinedState := initial composed.initial

private def observe (s : CombinedState) (m : Message) : CombinedState :=
  let world := composed.observe s.world m
  {s with world, input := (inputEvent s.input m).retainFocus world}

inductive Reachable : CombinedState → Prop where
  | initial : Reachable initialState
  | request (op : Operation) : Reachable s → applyRequest composed s op.message op.action = .ok middle events →
      Reachable (finishRequest composed s op.message op.action middle)
  | event (m : Message) : Reachable s → s.world.liveRecipient ⟨m.object, m.interface, m.name, []⟩ = true →
      composed.validateEvent s m = none → Reachable (observe s m)

private def run (s : CombinedState) : List Operation → Option CombinedState
  | [] => some s
  | op :: rest =>
    match applyRequest composed s op.message op.action with
    | .ok middle _ => run (finishRequest composed s op.message op.action middle) rest
    | _ => none

set_option maxHeartbeats 1000000 in
private theorem runReachable (before : Reachable s) (result : run s ops = some next) :
    Reachable next := by
  induction ops generalizing s with
  | nil => cases result; exact before
  | cons op ops ih =>
    cases accepted : applyRequest composed s op.message op.action with
    | ok middle events =>
      have rest : run (finishRequest composed s op.message op.action middle) ops = some next := by
        simpa only [run, accepted] using result
      exact ih (.request op before accepted) rest
    | protocolError fault => simp [run, accepted] at result
    | unspecified why => simp [run, accepted] at result

private def request (receiver : Id) (iface name : String) (args : Array Lean.Json)
    (action : Action (Sum Seat.Op Op)) : Operation :=
  ⟨⟨"request", 0, receiver, iface, name, args, none, none, .null, none⟩, action⟩

private def bind (receiver : Id) (obj : Object) (version : Nat) : Operation :=
  request receiver obj.iface "bind" #[] (.core (.bind obj version))

private def create (kind : Kind) (id pointer lifetime : Nat) : Operation :=
  request 3 managerInterface (if kind == .lock then "lock_pointer" else "confine_pointer")
    #[Lean.toJson id, Lean.toJson (5 : Id), Lean.toJson pointer, .null, Lean.toJson lifetime]
    (.protocol (.inr (.create kind id 5 pointer none lifetime)))

private def beforeLock : List Operation :=
  [bind 3 (.foreign managerInterface) 1,
   bind 4 (.compositor 6) 6,
   request 4 "wl_compositor" "create_surface" #[Lean.toJson (5 : Id)] (.core (.createSurface 5)),
   bind 6 (.seat 70) 9,
   bind 7 (.seat 70) 9,
   request 6 "wl_seat" "get_pointer" #[Lean.toJson (8 : Id)] (.protocol (.inl (.getPointer 8 true))),
   request 7 "wl_seat" "get_pointer" #[Lean.toJson (9 : Id)] (.protocol (.inl (.getPointer 9 true)))]

private def boundState : CombinedState := (run initialState beforeLock).getD initialState

private def capabilities : Message :=
  ⟨"event", 0, 6, "wl_seat", "capabilities", #[Lean.toJson (1 : Nat)], none, none, .null, none⟩

private def readyState : CombinedState := observe boundState capabilities

private def lockOperation := create .lock 10 8 1

private def lockedState : CombinedState := (run readyState [lockOperation]).getD initialState

private theorem lockedStateReachable : Reachable lockedState := by
  have bound : Reachable boundState := runReachable .initial (ops := beforeLock) rfl
  have ready : Reachable readyState := .event capabilities bound rfl rfl
  exact runReachable ready (ops := [lockOperation]) rfl

private def unannouncedState : CombinedState := (run boundState [lockOperation]).getD initialState

theorem duplicateWithoutCapabilityReachable :
    ∃ s, Reachable s ∧ unavailablePointerDuplicate.Enabled
        ⟨s.world.withData s.world.data.2, 3, 11, .confine, (5, 70), 9, none, 2⟩ ∧
      applyRequest composed s (create .confine 11 9 2).message (create .confine 11 9 2).action =
        .unspecified {name := "pointerConstraints.duplicateWithoutPointerCapability"} := by
  have bound : Reachable boundState := runReachable .initial (ops := beforeLock) rfl
  exact ⟨unannouncedState, runReachable bound (ops := [lockOperation]) rfl, rfl, rfl⟩

private def context (s : CombinedState) (lifetime : Nat) : Create :=
  ⟨s.world.withData s.world.data.2, 3, 11, .confine, (5, 70), 9, none, lifetime⟩

theorem sameSeatDuplicateAcrossBindings :
    ∃ s, Reachable s ∧ alreadyConstrained.Enabled (context s 2) ∧
      applyRequest composed s (create .confine 11 9 2).message (create .confine 11 9 2).action =
        .protocolError ⟨3, managerInterface, 1⟩ :=
  ⟨lockedState, lockedStateReachable, rfl, rfl⟩

theorem invalidLifetimeAndDuplicateReachable :
    ∃ s, Reachable s ∧ alreadyConstrained.Enabled (context s 0) ∧
      unknownLifetime.Enabled (context s 0) ∧
      applyRequest composed s (create .confine 11 9 0).message (create .confine 11 9 0).action =
        .unspecified {name := "pointerConstraints.duplicateUnknownLifetime"} :=
  ⟨lockedState, lockedStateReachable, rfl, rfl, rfl⟩

private def confinementOperation := create .confine 10 8 2

private def confinement := (run readyState [confinementOperation]).getD initialState

private def confinementEvent (name : String) : Message :=
  ⟨"event", 0, 10, Kind.confine.interface, name, #[], none, none, .null, none⟩

private def confined := observe confinement (confinementEvent "confined")

private def released := observe confined (confinementEvent "unconfined")

theorem persistentConfinementDuplicateReachable :
    ∃ s, Reachable s ∧ alreadyConstrained.Enabled (context s 2) ∧
      ambiguousConfinementDuplicate.Enabled (context s 2) ∧
      applyRequest composed s (create .confine 11 9 2).message (create .confine 11 9 2).action =
        .unspecified {name := "pointerConstraints.duplicateAfterPersistentUnconfined"} := by
  have bound : Reachable boundState := runReachable .initial (ops := beforeLock) rfl
  have ready : Reachable readyState := .event capabilities bound rfl rfl
  have waiting : Reachable confinement := runReachable ready (ops := [confinementOperation]) rfl
  have active : Reachable confined := .event (confinementEvent "confined") waiting rfl rfl
  exact ⟨released, .event (confinementEvent "unconfined") active rfl rfl, rfl, rfl, rfl⟩

end Overlap

#print axioms slotExclusivity
#print axioms surfaceCommitAppliesPending
#print axioms regionProxyUpdateKeepsSnapshots
#print axioms pointerBindingKeepsExistingConstraints
#print axioms waitingLockBecomesDefunct
#print axioms oneshotCannotReactivate
#print axioms persistentCanReactivate
#print axioms retiredReceiverCannotStep
#print axioms privateFrame
#print axioms createEffectsExcludeFaults
#print axioms lifecycleEventsAreExclusive
#print axioms Overlap.duplicateWithoutCapabilityReachable
#print axioms Overlap.sameSeatDuplicateAcrossBindings
#print axioms Overlap.invalidLifetimeAndDuplicateReachable
#print axioms Overlap.persistentConfinementDuplicateReachable

end Wayland.PointerConstraints
