import Wayland.Proto.DecorationReplay
import Wayland.Proto.XdgShellReplay

namespace Wayland.Decoration

-- Decoration requests and configure/ack observations stage mode changes.
-- An accepted surface commit is the only modeled action that applies one.
inductive BeforeCommit : Toplevel → Toplevel → Prop where
  | same : BeforeCommit t t
  | create : BeforeCommit a t → BeforeCommit a (t.create decorationId version)
  | destroy : BeforeCommit a t → BeforeCommit a t.destroy
  | mode : BeforeCommit a t → BeforeCommit a (t.receiveDecoration value)
  | configure : BeforeCommit a t → BeforeCommit a (t.receiveConfigure serial)
  | ack : BeforeCommit a t → BeforeCommit a (t.ack serial)

theorem beforeCommit_preservesApplied (history : BeforeCommit a b) :
    b.applied = a.applied := by
  induction history with
  | same => rfl
  | create _ ih => exact ih
  | destroy _ ih => exact ih
  | mode _ ih => exact ih
  | configure _ ih => exact ih
  | ack _ ih =>
    unfold Toplevel.ack
    split <;> exact ih

theorem commit_appliesAcknowledgedMode {t : Toplevel} (live : t.decoration.isSome = true)
    (acknowledged : t.acked = some mode) :
    (t.commit unmaps).applied = mode ∧ (t.commit unmaps).acked = none := by
  cases hd : t.decoration with
  | none => simp [hd] at live
  | some d => simp [Toplevel.commit, hd, acknowledged]

theorem commitAfterDestroy_resetsMode (t : Toplevel) (unmaps : Bool) :
    (t.destroy.commit unmaps).applied = .client := rfl

theorem recreateBeforeCommit_retainsMode (t : Toplevel) (id version : Nat) :
    (t.destroy.create id version).applied = t.applied ∧
      ((t.destroy.create id version).commit false).applied = t.applied := ⟨rfl, rfl⟩

theorem consume_removesThroughAcknowledged (h : consume serial offers = some (mode, rest)) :
    ∃ earlier, offers = earlier ++ (serial, mode) :: rest := by
  induction offers with
  | nil => simp [consume] at h
  | cons entry tail ih =>
    obtain ⟨candidate, offeredMode⟩ := entry
    by_cases same : candidate = serial
    · subst candidate
      have result : offeredMode = mode ∧ tail = rest := by simpa [consume] using h
      obtain ⟨rfl, rfl⟩ := result
      exact ⟨[], rfl⟩
    · simp [consume, same] at h
      obtain ⟨earlier, rfl⟩ := ih h
      exact ⟨(candidate, offeredMode) :: earlier, rfl⟩

theorem invalidMode_excludesPreference {id : Id} (decoded : Mode.ofWire raw = some mode) :
    ¬ invalidModeClause.Enabled (id, raw) := by
  intro enabled
  have tested := (invalidModeClause.test_reflects (id, raw)).mpr enabled
  simp [Clause.test, invalidModeClause, Guard.ofBool, decoded] at tested

theorem versionTwo_excludesBufferFault (version : c.version = 2) :
    ¬ bufferedClause.Enabled c := by
  intro enabled
  have tested := (bufferedClause.test_reflects c).mpr enabled
  simp [Clause.test, bufferedClause, Guard.ofBool, bufferedVersionOne, version] at tested

theorem create_excludesConstructorFaults (h : createClause.Enabled c) :
    ¬ duplicateClause.Enabled c ∧ ¬ bufferedClause.Enabled c := by
  change ((!duplicateClause.test c) && (!bufferedClause.test c)) = true at h
  simpa [← duplicateClause.test_reflects, ← bufferedClause.test_reflects] using h

theorem createLegacy_excludesDuplicate (h : createLegacyClause.Enabled c) :
    ¬ duplicateLegacyClause.Enabled c := by
  change (!duplicateLegacyClause.test c) = true at h
  simpa [← duplicateLegacyClause.test_reflects] using h

theorem acknowledgeLegacy_excludesFaults (h : acknowledgeLegacyClause.Enabled c) :
    ¬ deadLegacyParentClause.Enabled c ∧ ¬ invalidLegacyModeClause.Enabled c := by
  change ((!deadLegacyParentClause.test c) && (!invalidLegacyModeClause.test c)) = true at h
  simpa [← deadLegacyParentClause.test_reflects, ← invalidLegacyModeClause.test_reflects] using h

theorem setPreference_excludesRepeatAndUnset (h : setPreferenceClause.Enabled c) :
    ¬ repeatModeClause.Enabled c ∧ ¬ unsetPreferenceClause.Enabled c := by
  have set := (setPreferenceClause.test_reflects _).mpr h
  cases hp : c.preference <;>
    simp [Clause.test, setPreferenceClause, Guard.ofBool, hp] at set
  constructor
  · intro repeated
    have both := (repeatModeClause.test_reflects _).mpr repeated
    unfold Clause.test at both
    simp [both] at set
  · intro unset
    have cleared := (unsetPreferenceClause.test_reflects _).mpr unset
    simp [Clause.test, unsetPreferenceClause, Guard.ofBool, hp] at cleared
    change false = true at cleared
    cases cleared

theorem destroyedNeverOK (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events := stepRejectsDead dead

open Replay

abbrev Model := State (XdgShell.Data × Data)
abbrev CombinedOp := Sum XdgShell.Op Op

private def product := XdgShell.protocol.product protocol

inductive Input where
  | request (msg : Message) (act : Action CombinedOp)
  | observed (msg : Message)

private def initialModel : Model := Wayland.initial product.initial

private def advance (s : Model) : Input → Option Model
  | .request msg action =>
    match applyRequest product s msg action with
    | .ok next _ => some (finishRequest product s msg action next)
    | _ => none
  | .observed msg =>
    if (s.world.get msg.object).any (·.iface == msg.interface) &&
        (product.validateEvent s msg).isNone then
      some {s with world := product.observe s.world msg}
    else none

/-- Local request and observation reachability using the ordinary XDG
    composition and its accepted-request lifecycle hook. -/
inductive Reachable : Model → Prop where
  | initial : Reachable initialModel
  | next : Reachable s → advance s input = some t → Reachable t

private def follow (s : Model) : List Input → Option Model
  | [] => some s
  | input :: rest => (advance s input).bind (follow · rest)

private theorem follow_reachable (origin : Reachable s) (found : follow s inputs = some t) :
    Reachable t := by
  induction inputs generalizing s with
  | nil =>
    have same : s = t := Option.some.inj found
    exact same ▸ origin
  | cons input rest ih =>
    cases hs : advance s input with
    | none => simp [follow, hs] at found
    | some next =>
      have suffix : follow next rest = some t := by simpa [follow, hs] using found
      exact ih (.next origin hs) suffix

private def msg (tag : String) (id : Id) (iface name : String)
    (args : Array Lean.Json := #[]) : Message :=
  {tag, op := 0, object := id, interface := iface, name, args, seat := none,
   version := none, raw := .null}

private def bind (id : Id) (obj : Object) (version : Nat) : Input :=
  .request (msg "bind" id obj.iface "bind") (.core (.bind obj version))

private def request (id : Id) (iface name : String) (args : Array Nat)
    (action : Action CombinedOp) : Input :=
  .request (msg "request" id iface name (args.map Lean.toJson)) action

private def output (id : Id) (iface name : String) (args : Array Nat) : Input :=
  .observed (msg "event" id iface name (args.map Lean.toJson))

private def v1Created : List Input :=
  [bind 3 (.compositor 6) 6,
   bind 4 (.foreign "xdg_wm_base") 5,
   bind 5 (.foreign xdgManager) 1,
   request 3 "wl_compositor" "create_surface" #[6] (.core (.createSurface 6)),
   request 4 "xdg_wm_base" "get_xdg_surface" #[7, 6] (.protocol (.inl (.getXdg 7 6))),
   request 7 "xdg_surface" "get_toplevel" #[8] (.protocol (.inl (.getTop 8))),
   request 5 xdgManager "get_toplevel_decoration" #[9, 8]
     (.protocol (.inr (.getToplevelDecoration 9 8)))]

private def earlyAttach : Message :=
  msg "request" 6 "wl_surface" "attach" #[Lean.toJson (20 : Nat), Lean.toJson (0 : Int),
    Lean.toJson (0 : Int)]

private def v1Mapped : List Input :=
  v1Created ++
    [request 6 "wl_surface" "commit" #[] (.core .commit),
     output 8 "xdg_toplevel" "configure" #[0, 0],
     output 9 xdgDecoration "configure" #[2],
     output 7 "xdg_surface" "configure" #[100],
     request 7 "xdg_surface" "ack_configure" #[100] (.protocol (.inl (.ack 100))),
     -- The buffer's data is projected away. The attach has a non-null argument.
     .request earlyAttach (.core (.attach true 0 0)),
     request 6 "wl_surface" "commit" #[] (.core .commit)]

private def mapped : Model := (follow initialModel v1Mapped).getD initialModel

private def existingV1 : Model := (follow initialModel v1Created).getD initialModel

private def xdgCollision (s : Model) : Option Construction := do
  let top ← s.world.data.2.tops.lookup 8
  let version ← s.world.data.2.managerVersions.lookup 5
  let surface ← s.world.surface top.surface
  return ⟨s.world.withData s.world.data.2, 10, 8, version, top, surface⟩

private def bufferedConstruction : Construction :=
  (xdgCollision mapped).getD
    ⟨mapped.world.withData mapped.world.data.2, 0, 0, 0, {base := 0, surface := 0}, {version := 0}⟩

private def gapReason : Decision σ → Option (String × Bool)
  | .gap reason _ => some (reason.name, reason.requiresError)
  | _ => none

private def errorIdentity : Outcome σ → Option (Id × String × Nat)
  | .protocolError fault => some (fault.object, fault.interface, fault.code)
  | _ => none

private def requiredErrorGap : Outcome σ → Option String
  | .unspecified reason => if reason.requiresError then some reason.name else none
  | _ => none

theorem bufferedDuplicate_reachable :
    ∃ s c, Reachable s ∧ xdgCollision s = some c ∧
      duplicateClause.Enabled c ∧ bufferedClause.Enabled c ∧
      gapReason (construct c) = some ("decoration.constructorOverlap", true) ∧
      (construct c).clauses = [duplicateClause.id, bufferedClause.id] := by
  refine ⟨mapped, bufferedConstruction, follow_reachable .initial (inputs := v1Mapped) ?_,
    ?_, (duplicateClause.test_reflects _).mp ?_, (bufferedClause.test_reflects _).mp ?_, ?_, ?_⟩
  all_goals with_unfolding_all rfl

theorem earlyAttach_bothProtocols :
    ∃ s, Reachable s ∧
      earlyBufferFault s.world.data.2 6 =
        some (.reject ⟨9, xdgDecoration, 0⟩ [earlyBufferClause.id]) ∧
      errorIdentity (XdgShell.step (s.withData s.world.data.1)
        ⟨6, "wl_surface", .core (.attach true 0 0)⟩) =
        some (7, "xdg_surface", 3) ∧
      requiredErrorGap (applyRequest product s earlyAttach (.core (.attach true 0 0))) =
        some "core.requestConstraintOverlap" := by
  refine ⟨existingV1, follow_reachable .initial (inputs := v1Created) ?_, ?_, ?_, ?_⟩
  all_goals with_unfolding_all rfl

private def kdeOrphaned : List Input :=
  [bind 3 (.compositor 6) 6,
   bind 4 (.foreign kdeManager) 1,
   request 3 "wl_compositor" "create_surface" #[5] (.core (.createSurface 5)),
   request 4 kdeManager "create" #[6, 5] (.protocol (.inr (.createLegacy 6 5))),
   output 4 kdeManager "default_mode" #[2],
   output 6 kdeDecoration "mode" #[2],
   request 5 "wl_surface" "destroy" #[] (.core .destroy)]

private def kdeAfterDestroy : Model :=
  (follow initialModel kdeOrphaned).getD initialModel

private def kdeCollision (s : Model) : Option LegacyModeRequest := do
  let decoration ← s.world.data.2.legacy.lookup 6
  return ⟨s.world.withData s.world.data.2, 6, decoration, 3⟩

private def orphanMode : LegacyModeRequest :=
  (kdeCollision kdeAfterDestroy).getD
    ⟨kdeAfterDestroy.world.withData kdeAfterDestroy.world.data.2, 0, {surface := 0}, 0⟩

theorem danglingInvalidMode_reachable :
    ∃ s c, Reachable s ∧ kdeCollision s = some c ∧
      deadLegacyParentClause.Enabled c ∧ invalidLegacyModeClause.Enabled c ∧
      gapReason (requestLegacyMode c) = some ("decoration.kdeRequestModeOverlap", false) ∧
      (requestLegacyMode c).clauses = [deadLegacyParentClause.id, invalidLegacyModeClause.id] := by
  refine ⟨kdeAfterDestroy, orphanMode, follow_reachable .initial (inputs := kdeOrphaned) ?_,
    ?_, (deadLegacyParentClause.test_reflects _).mp ?_,
    (invalidLegacyModeClause.test_reflects _).mp ?_, ?_, ?_⟩
  all_goals with_unfolding_all rfl

#print axioms beforeCommit_preservesApplied
#print axioms commit_appliesAcknowledgedMode
#print axioms commitAfterDestroy_resetsMode
#print axioms recreateBeforeCommit_retainsMode
#print axioms consume_removesThroughAcknowledged
#print axioms invalidMode_excludesPreference
#print axioms versionTwo_excludesBufferFault
#print axioms create_excludesConstructorFaults
#print axioms createLegacy_excludesDuplicate
#print axioms acknowledgeLegacy_excludesFaults
#print axioms setPreference_excludesRepeatAndUnset
#print axioms destroyedNeverOK
#print axioms bufferedDuplicate_reachable
#print axioms earlyAttach_bothProtocols
#print axioms danglingInvalidMode_reachable

end Wayland.Decoration
