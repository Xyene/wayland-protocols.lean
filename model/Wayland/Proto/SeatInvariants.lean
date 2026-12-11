import Wayland.Proto.Seat

namespace Wayland.Seat

abbrev step := Wayland.step rules

private def observeState (s : SeatState) (w : World Data) : SeatState :=
  {s with world := w}

inductive Reachable : SeatState → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → step s r = .ok t required → Reachable t
  | observation : Reachable s → observe s.world resource signal = .ok w →
      Reachable (observeState s w)
  | capabilities : Reachable s → mask ≤ 7 →
      Reachable (observeState s (applyCursorMappings s.world
        (s.world.data.setCapabilities seat mask)))
  | globalRemoval : Reachable s →
      Reachable (observeState s (s.world.withData (s.world.data.observeGlobalRemoval seat)))

-- The same pairing relation serves pointer and keyboard resource epochs.
section FocusPairing
variable {before after current during : Focus}
theorem enterPaired (h : before.advance (.enter surface) = some after) :
    before.active = none ∧ after.active = some surface := by
  cases before with
  | mk active =>
    cases active with
    | none => simp [Focus.advance] at h; simp [← h]
    | some _ => simp [Focus.advance] at h

theorem leavePaired (h : before.advance (.leave surface) = some after) :
    before.active = some surface ∧ after.active = none := by
  cases before with
  | mk active =>
    cases active with
    | none => simp [Focus.advance] at h
    | some old =>
      by_cases same : old = surface
      · subst old
        simp [Focus.advance] at h
        simp [← h]
      · simp [Focus.advance, same] at h

theorem changeNeedsLeave (entered : before.advance (.enter old) = some current) :
    current.advance (.enter new) = none := by
  simp [Focus.advance, (enterPaired entered).2]

theorem wrongLeaveRejected (other : active ≠ leaving) :
    (Focus.mk (some active)).advance (.leave leaving) = none := by
  simp [Focus.advance, other]

theorem focusCycle (enter : before.advance (.enter surface) = some during)
    (leave : during.advance (.leave surface) = some after) : after = before := by
  cases before
  cases after
  have h := (enterPaired enter).1
  have k := (leavePaired leave).2
  simp_all

end FocusPairing

inductive Evolves : SeatState → SeatState → Prop where
  | same : Evolves s s
  | request : Evolves before s → step s r = .ok t required → Evolves before t
  | observation : Evolves before s → observe s.world resource signal = .ok w →
      Evolves before (observeState s w)
  | capabilities : Evolves before s → mask ≤ 7 →
      Evolves before (observeState s (applyCursorMappings s.world
        (s.world.data.setCapabilities seat mask)))
  | globalRemoval : Evolves before s →
      Evolves before (observeState s (s.world.withData (s.world.data.observeGlobalRemoval seat)))

theorem cursorRolePermanent (path : Evolves before after)
    (assigned : before.roles surface = some cursorRole) :
    after.roles surface = some cursorRole := by
  induction path with
  | same => exact assigned
  | request _ accepted ih => exact stepKeepsRole accepted ih
  | observation _ _ ih => exact ih
  | capabilities _ _ ih => exact ih
  | globalRemoval _ ih => exact ih

theorem retiredReceiverRejected (_ : Reachable s) (retired : s.world.dead.contains r.object = true) :
    ∀ next required, step s r ≠ .ok next required :=
  stepRejectsDead retired

theorem pointerCapabilityExclusive (missing : missingPointerClause.Enabled c)
    (created : createPointerClause.Enabled c) : False := by
  have h := (missingPointerClause.test_reflects c).mpr missing
  have k := (createPointerClause.test_reflects c).mpr created
  simp [Clause.test, missingPointerClause, createPointerClause, Guard.ofBool] at h k
  simp_all

theorem keyboardCapabilityExclusive (missing : missingKeyboardClause.Enabled c)
    (created : createKeyboardClause.Enabled c) : False := by
  have h := (missingKeyboardClause.test_reflects c).mpr missing
  have k := (createKeyboardClause.test_reflects c).mpr created
  simp [Clause.test, missingKeyboardClause, createKeyboardClause, Guard.ofBool] at h k
  simp_all

theorem touchCapabilityExclusive (missing : missingTouchClause.Enabled c)
    (created : createTouchClause.Enabled c) : False := by
  have h := (missingTouchClause.test_reflects c).mpr missing
  have k := (createTouchClause.test_reflects c).mpr created
  simp [Clause.test, missingTouchClause, createTouchClause, Guard.ofBool] at h k
  simp_all

private def run (s : SeatState) : List (Request Op) → Option SeatState
  | [] => some s
  | r :: rest => match step s r with
    | .ok t _ => run t rest
    | _ => none

private theorem runReachable (known : Reachable s) (result : run s requests = some t) :
    Reachable t := by
  induction requests generalizing s t with
  | nil =>
    have eq : s = t := Option.some.inj result
    simpa [← eq] using known
  | cons r rest ih =>
    simp only [run] at result
    split at result
    · rename_i mid required accepted
      exact ih (.request known accepted) result
    all_goals contradiction

-- The isolated kernel uses its foreign-role projection for the subsurface's
-- original role grant. The cursor request is a native seat request.
private def cursorPrefix : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨4, "wl_seat", .core (.bind (.seat 4) 9)⟩,
   ⟨4, "wl_seat", .protocol (.getPointer 5 true)⟩,
   ⟨3, "wl_compositor", .core (.createSurface 6)⟩,
   ⟨9, "wl_subcompositor", .core (.bind (.foreign "wl_subcompositor") 1)⟩,
   ⟨9, "wl_subcompositor", .core (.foreignRole 6 (some 10) "wl_subsurface")⟩]

private def withForeignRole : SeatState :=
  (run (Wayland.initial {}) cursorPrefix).getD (Wayland.initial {})

theorem cursorOverlapReachable :
    ∃ c : SetCursor, Reachable c.state ∧
      cursorRoleClause.Enabled c ∧ cursorSerialClause.Enabled c ∧
      (∃ reason, step c.state ⟨c.object, "wl_pointer",
          .protocol (.setCursor c.serial c.surface c.x c.y)⟩ = .unspecified reason ∧
        reason.name = "seat.cursorRoleAndSerial") := by
  let stream : Stream := {seat := 4, kind := .pointer, version := 9}
  let c : SetCursor := ⟨withForeignRole, 5, stream, 7, some 6, 0, 0⟩
  exact ⟨c, runReachable .initial (requests := cursorPrefix) rfl, rfl, rfl, _, rfl, rfl⟩

theorem reenteredCapabilityRequiresNewResource (d : Data) (old : Stream)
    (retired : old.inactive = true) (version : 5 ≤ old.version) :
    Stream.maySend d old = false := by
  simp [Stream.maySend, retired, show ¬old.version ≤ 4 by omega]

private def beforeHistory : SeatState :=
  let bound := (run (Wayland.initial {})
    [⟨4, "wl_seat", .core (.bind (.seat 4) 9)⟩]).getD (Wayland.initial {})
  observeState bound (applyCursorMappings bound.world (bound.world.data.setCapabilities 4 0))

theorem olderCapabilityExplainsConstructor :
    Reachable beforeHistory ∧
    beforeHistory.world.data.observedCapability 4 .pointer = false ∧
    (∃ next events,
      step beforeHistory ⟨4, "wl_seat", .protocol (.getPointer 5 true)⟩ = .ok next events ∧
      next.world.data.observedCapability 4 .pointer = true ∧
      (next.world.data.streams.lookup 5).any (·.inactive) = true) ∧
    step beforeHistory ⟨4, "wl_seat", .protocol (.getPointer 5 false)⟩ =
      .protocolError ⟨4, "wl_seat", 0⟩ :=
  ⟨.capabilities (runReachable .initial
      (requests := [⟨4, "wl_seat", .core (.bind (.seat 4) 9)⟩]) rfl) (by decide),
    rfl, ⟨_, _, rfl, rfl, rfl⟩, rfl⟩

theorem touchCancelClearsContacts (stream : Stream) :
    (touchCancelClause.effect stream).points = [] :=
  rfl

theorem touchShapeNeedsActiveContact (h : touchShapeClause.Enabled c) :
    (c.stream.points.lookup c.id).isSome = true :=
  (touchShapeClause.test_reflects c).mpr h

#print axioms enterPaired
#print axioms leavePaired
#print axioms changeNeedsLeave
#print axioms wrongLeaveRejected
#print axioms focusCycle
#print axioms cursorRolePermanent
#print axioms retiredReceiverRejected
#print axioms pointerCapabilityExclusive
#print axioms keyboardCapabilityExclusive
#print axioms touchCapabilityExclusive
#print axioms cursorOverlapReachable
#print axioms reenteredCapabilityRequiresNewResource
#print axioms olderCapabilityExplainsConstructor
#print axioms touchCancelClearsContacts
#print axioms touchShapeNeedsActiveContact

end Wayland.Seat
