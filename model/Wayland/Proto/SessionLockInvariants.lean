import Wayland.Proto.SessionLock

namespace Wayland.SessionLock

abbrev LockState := State Data

def initial : LockState := Wayland.initial {}

inductive Reachable : LockState → Prop where
  | initial : Reachable initial
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | observe : Reachable s → SessionLock.observe s.world event = .ok w →
      Reachable {s with world := w}

inductive Advances : LockState → LockState → Prop where
  | same : Advances s s
  | request : Advances start s → Wayland.step rules s r = .ok next events → Advances start next
  | observe : Advances start s → SessionLock.observe s.world event = .ok w →
      Advances start {s with world := w}

theorem permanentRole (path : Advances start next)
    (assigned : start.roles surface = some role) : next.roles surface = some role := by
  induction path with
  | same => exact assigned
  | request _ accepted ih => exact stepKeepsRole accepted ih
  | observe _ _ ih => exact ih

theorem deadReceiverNeverOK (_ : Reachable s) (dead : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead dead

theorem finishedPreservesLockedHistory {phase next : Phase} (received : phase.receiveFinished = some next) :
    next.wasLocked = phase.wasLocked := by
  cases phase <;> cases received <;> rfl

theorem finishedIsFinal {phase next : Phase} (received : phase.receiveFinished = some next) :
    next.receiveFinished = none ∧ next.receiveLocked = none := by
  cases phase <;> cases received <;> exact ⟨rfl, rfl⟩

theorem lockReplyIsUnique {phase next : Phase} (received : phase.receiveLocked = some next) :
    phase = .awaiting ∧ next = .locked ∧ next.receiveLocked = none := by
  cases phase <;> cases received <;> exact ⟨rfl, rfl, rfl⟩

theorem ackConsumesOrderedPrefix {c next : Configuration} (h : c.consume serial = some next) :
    ∃ older picked newer, c.pending = older ++ picked :: newer ∧ picked.serial = serial ∧
      next.pending = newer ∧ next.lastAck = some picked ∧ next.checkNextCommit = true := by
  unfold Configuration.consume at h
  split at h
  · rename_i config newer found
    have takeDrop := List.takeWhile_append_dropWhile (p := fun cfg : Configure => cfg.serial != serial)
      (l := c.pending)
    rw [found] at takeDrop
    have pick : config.serial = serial := by
      have good := List.head?_dropWhile_not (fun cfg : Configure => cfg.serial != serial) c.pending
      rw [found] at good
      simpa using good
    cases h
    exact ⟨_, config, newer, takeDrop.symm, pick, rfl, rfl, rfl⟩
  · cases h

theorem mismatchRequiresAck (enabled : commitMismatch.Enabled c) :
    c.child.configuration.lastAck.isSome = true := by
  change (_ && _ && _) = true at enabled
  have selected := (Bool.and_eq_true_iff.mp enabled).2
  cases present : c.child.configuration.lastAck with
  | none => simp [present] at selected
  | some _ => rfl

theorem mismatchRequiresBuffer (enabled : commitMismatch.Enabled c) :
    c.next.buffer = true := by
  change (_ && _ && _) = true at enabled
  exact (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp enabled).1).1

theorem mismatchExcludesBeforeAck (enabled : commitMismatch.Enabled c) :
    ¬ commitBeforeAck.Enabled c := by
  have ack := mismatchRequiresAck enabled
  change c.child.configuration.lastAck.isNone ≠ true
  cases eq : c.child.configuration.lastAck <;> simp [eq] at ack ⊢

theorem mismatchExcludesNull (enabled : commitMismatch.Enabled c) :
    ¬ commitNull.Enabled c := by
  change (!c.next.buffer) ≠ true
  simp [mismatchRequiresBuffer enabled]

private theorem setMappedKeepsData (w : World Data) (child : Child) (mapped : Bool) :
    (setMapped w child mapped).data = w.data := by
  simp only [setMapped]
  split <;> rfl

theorem refreshLockKeepsData (w : World Data) (lock : Id) :
    (refreshLock w lock).data = w.data := by
  unfold refreshLock
  generalize w.data.children = children
  induction children generalizing w with
  | nil => rfl
  | cons entry rest ih =>
    rcases entry with ⟨slot, child⟩
    rw [List.foldl_cons, ih]
    change (if (slot.1 == lock) then setMapped w child _ else w).data = w.data
    split <;> simp [setMappedKeepsData]

theorem retireLockKeepsChildren (w : World Data) (lock : Id) :
    (retireLock w lock).data.children = w.data.children := by
  simp [retireLock, refreshLockKeepsData, World.withData]

theorem configureLiveChild (w : World Data) (role : Id) (cfg : Configure)
    (found : w.data.childOf role = some (slot, child))
    (parentActive : (w.data.locks.lookup slot.1).any (·.active) = true)
    (serialFresh : cfg.serial ∉ child.configuration.sent) :
    observe w (.configure role cfg) = .ok (w.withData {w.data with
      children := store w.data.children slot
        {child with configuration := child.configuration.receive cfg}}) := by
  simp [observe, found, parentActive, serialFresh]
  rfl

namespace Overlap

private def core (object : Id) (iface : String) (op : CoreOp) : Request Op :=
  ⟨object, iface, .core op⟩

private def request (object : Id) (iface : String) (op : Op) : Request Op :=
  ⟨object, iface, .protocol op⟩

private def run (s : LockState) : List (Request Op) → Option LockState
  | [] => some s
  | r :: rs => match Wayland.step rules s r with
    | .ok next _ => run next rs
    | _ => none

private theorem runReachable (before : Reachable s) (done : run s requests = some next) :
    Reachable next := by
  induction requests generalizing s next with
  | nil =>
    have same : s = next := Option.some.inj done
    exact same ▸ before
  | cons r rs ih =>
    simp only [run] at done
    split at done
    · rename_i middle events accepted
      exact ih (.request before accepted) done
    all_goals contradiction

private def construct (newId surface output : Id) : Request Op :=
  request 6 lockInterface (.getSurface newId surface output)

private def prefixRequests : List (Request Op) :=
  [ core 3 "wl_compositor" (.bind (.compositor 6) 6),
    core 4 "wl_output" (.bind (.foreign "wl_output") 4),
    core 5 managerInterface (.bind (.foreign managerInterface) 1),
    request 5 managerInterface (.lock 6),
    core 3 "wl_compositor" (.createSurface 7),
    core 3 "wl_compositor" (.createSurface 8),
    core 10 "wl_output" (.bind (.foreign "wl_output") 4),
    construct 9 7 4 ]

private def withChild : LockState := (run initial prefixRequests).getD initial

private theorem withChildReachable : Reachable withChild :=
  runReachable .initial (requests := prefixRequests) rfl

private def attach (surface : Id) : Request Op :=
  core surface "wl_surface" (.attach true 0 0)

private def bufferedChild := (run withChild [attach 7]).getD initial
private def bufferedBare := (run withChild [attach 8]).getD initial

private def input (s : LockState) (surface output : Id) : Construction :=
  ⟨s, 6, 11, surface, output, (s.world.surface surface).getD {version := 6}⟩

private def pairedConstructor : Outcome Data :=
  .unspecified {name := "sessionLock.constructorPrecedence", requiresError := true}

theorem roleAndOutputOverlap :
    Reachable withChild ∧ existingRole.Enabled (input withChild 7 4) ∧
      duplicateOutput.Enabled (input withChild 7 4) ∧
      ¬ bufferedSurface.Enabled (input withChild 7 4) ∧
      Wayland.step rules withChild (construct 11 7 4) = pairedConstructor :=
  ⟨withChildReachable, rfl, rfl, ⟨(by intro enabled; cases enabled), rfl⟩⟩

theorem roleAndBufferOverlap :
    Reachable bufferedChild ∧ existingRole.Enabled (input bufferedChild 7 10) ∧
      bufferedSurface.Enabled (input bufferedChild 7 10) ∧
      ¬ duplicateOutput.Enabled (input bufferedChild 7 10) ∧
      Wayland.step rules bufferedChild (construct 11 7 10) = pairedConstructor :=
  ⟨runReachable withChildReachable (requests := [attach 7]) rfl, rfl, rfl, ⟨(by intro enabled; cases enabled), rfl⟩⟩

theorem bufferAndOutputOverlap :
    Reachable bufferedBare ∧ bufferedSurface.Enabled (input bufferedBare 8 4) ∧
      duplicateOutput.Enabled (input bufferedBare 8 4) ∧
      ¬ existingRole.Enabled (input bufferedBare 8 4) ∧
      Wayland.step rules bufferedBare (construct 11 8 4) = pairedConstructor :=
  ⟨runReachable withChildReachable (requests := [attach 8]) rfl, rfl, rfl, ⟨(by intro enabled; cases enabled), rfl⟩⟩

private def nullCommit : Commit :=
  ⟨withChild.world, 7, {version := 6}, (6, .resource 4),
    {object := 9, surface := 7, outputResource := 4}⟩

theorem firstAckAndNullOverlap :
    Reachable withChild ∧ commitBeforeAck.Enabled nullCommit ∧ commitNull.Enabled nullCommit ∧
      Wayland.step rules withChild (core 7 "wl_surface" .commit) =
        .unspecified {name := "sessionLock.commitPrecedence", requiresError := true} :=
  ⟨withChildReachable, rfl, rfl, rfl⟩

end Overlap

#print axioms permanentRole
#print axioms deadReceiverNeverOK
#print axioms finishedPreservesLockedHistory
#print axioms finishedIsFinal
#print axioms lockReplyIsUnique
#print axioms ackConsumesOrderedPrefix
#print axioms mismatchRequiresAck
#print axioms mismatchRequiresBuffer
#print axioms mismatchExcludesBeforeAck
#print axioms mismatchExcludesNull
#print axioms refreshLockKeepsData
#print axioms retireLockKeepsChildren
#print axioms configureLiveChild
#print axioms Overlap.roleAndOutputOverlap
#print axioms Overlap.roleAndBufferOverlap
#print axioms Overlap.bufferAndOutputOverlap
#print axioms Overlap.firstAckAndNullOverlap

end Wayland.SessionLock
