import Wayland.Proto.OutputPowerReplay

namespace Wayland.OutputPower

open Replay

variable {id : Id}

theorem scopedFrame (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    (protocol.scoped).rules s id obj action = none := Protocol.scopedRules_frame _ outside

theorem createMatchesOutput (c : Acquisition) (status : Status) :
    (create c status).data.controls c.id = some ⟨c.output, status, none, none⟩ ∧
    (create c status).get c.id = some (.foreign controlIface) := by
  simp [create, putControl, World.get, World.put, World.withData]

theorem createFramesOtherControl (c : Acquisition) (status : Status) (other : id ≠ c.id) :
    (create c status).data.controls id = c.world.data.controls id := by
  simp [create, putControl, World.put, World.withData, other]

theorem grantDenyPartition (c : Acquisition) : grantControl.Enabled c ↔ ¬ denyControl.Enabled c := by
  cases auth : c.authorized <;> cases removed : c.world.outputRemoved c.output <;>
    simp [Clause.Enabled, Guard.ofBool, grantControl, denyControl, auth, removed]

theorem removedCannotGrant (c : Acquisition) (removed : c.world.outputRemoved c.output = true) :
    ¬ grantControl.Enabled c := by
  simp [Clause.Enabled, Guard.ofBool, grantControl, removed]

theorem managerRetirementKeepsChildren
    (accept : retireManager.effect (world, manager) = .accept next events role ids) :
    next.data.controls = world.data.controls := by
  cases accept
  rfl

theorem controlRetirementRemovesChild {control : Id}
    (accept : retireControl.effect (world, control) = .accept next events role ids) :
    next.data.controls control = none ∧ next.dead.contains control = true := by
  cases accept
  simp [putControl, World.withData, World.kill]

theorem unsupportedRequiresFailure
    (accept : unsupportedMode.effect c = .accept next events role ids) :
    next.data.controls c.id = some {c.control with status := .failing} ∧
    events = [failedNotice c.id] := by
  cases accept
  simp [putControl, World.withData]

theorem supportedUpdatesMode
    (accept : applyMode.effect c = .accept next events role ids) :
    next.data.controls c.id = some {c.control with commanded := modeOf c.raw} := by
  cases accept
  simp [putControl, World.withData]

theorem changedModeRequiresNotice (changed : c.changed = true)
    (accept : applyMode.effect c = .accept next events role ids) :
    events = [modeNotice c.id (modeOf c.raw)] := by
  cases accept
  simp [changed]

theorem inactiveKeepsState
    (accept : ignoreInvalidated.effect c = .accept next events role ids) :
    next = c.world ∧ events = [] := by
  cases accept
  exact ⟨rfl, rfl⟩

theorem invalidModeExcludesApply (bad : invalidMode.Enabled c) : ¬ applyMode.Enabled c := by
  intro accepted
  have m : modeOf c.raw = none := bad.1
  have mode : (modeOf c.raw).isSome = true := accepted.2.1
  simp [m] at mode

theorem invalidModeExcludesUnsupported (bad : invalidMode.Enabled c) :
    ¬ unsupportedMode.Enabled c := by
  intro accepted
  have m : modeOf c.raw = none := bad.1
  have mode : (modeOf c.raw).isSome = true := accepted.2.1
  simp [m] at mode

theorem invalidModeExcludesDisappeared (bad : invalidMode.Enabled c) :
    ¬ disappearedMode.Enabled c := by
  intro removed
  have m : modeOf c.raw = none := bad.1
  have mode : (modeOf c.raw).isSome = true := removed.2.1
  simp [m] at mode

theorem invalidModeExcludesIgnore (bad : invalidMode.Enabled c) :
    ¬ ignoreInvalidated.Enabled c := by
  intro ignored
  obtain ⟨invalid, active | reject⟩ := bad
  · exact ignored.1 active
  · have allowed := ignored.2
    simp [invalid, reject] at allowed

theorem applyExcludesUnsupported (accepted : applyMode.Enabled c) :
    ¬ unsupportedMode.Enabled c := by
  intro noSupport
  have yes : c.supported = true := accepted.2.2.1
  have no : c.supported = false := noSupport.2.2.1
  simp [yes] at no

theorem disappearedExcludesCommands (removed : disappearedMode.Enabled c) :
    ¬ applyMode.Enabled c ∧ ¬ unsupportedMode.Enabled c := by
  have gone : c.world.outputRemoved c.control.output = true := removed.2.2
  constructor
  · intro accepted
    have present : c.world.outputRemoved c.control.output = false := accepted.2.2.2
    simp [gone] at present
  · intro rejected
    have present : c.world.outputRemoved c.control.output = false := rejected.2.2.2
    simp [gone] at present

theorem inactiveExcludesCommands (ignored : ignoreInvalidated.Enabled c) :
    ¬ applyMode.Enabled c ∧ ¬ unsupportedMode.Enabled c ∧ ¬ disappearedMode.Enabled c :=
  ⟨fun accepted => ignored.1 accepted.1, fun rejected => ignored.1 rejected.1,
    fun removed => ignored.1 removed.1⟩

theorem modeNoticesDisjoint (first : initialMode.Enabled c) :
    ¬ updatedMode.Enabled c :=
  fun later => later.2.2 first.2.2

theorem failedIsNotMode (invalid : failed.Enabled c) :
    ¬ initialMode.Enabled c ∧ ¬ updatedMode.Enabled c := by
  have notice : c.signal = .failed := invalid.1
  constructor
  · intro first
    have sig : c.signal.isMode = true := first.1
    simp [notice, Signal.isMode] at sig
  · intro later
    have sig : c.signal.isMode = true := later.1
    simp [notice, Signal.isMode] at sig

theorem failureKeepsResource (c : Notice) :
    (failed.effect c).data.controls c.id = some {c.control with status := .failed} ∧
    (failed.effect c).live = c.world.live := by
  simp [failed, putControl, World.withData]

theorem failedRejectsModeNotices (status : c.control.status = .failed) :
    ¬ initialMode.Enabled c ∧ ¬ updatedMode.Enabled c := by
  constructor
  · intro initial
    have active := initial.2.1
    simp [status] at active
  · intro later
    have active := later.2.1
    simp [status] at active

theorem requestEventsHaveLiveRecipient (accepted : step rules state request = .ok next events) :
    ∀ event ∈ events, ∀ message ∈ event.messages, next.world.liveRecipient message = true :=
  stepRequiresLiveRecipients accepted

inductive Reachable : PowerState → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable state → step rules state req = .ok next events → Reachable next
  | notice {id : Id} : Reachable state → observe state.world id signal = .ok (world, clause) →
      Reachable {state with world}

private def base : PowerState := Wayland.initial {}
private def bindManager : Request Op := ⟨3, managerIface, .core (.bind (.foreign managerIface) 1)⟩
private def bindOutput : Request Op := ⟨4, "wl_output", .core (.bind (.foreign "wl_output") 4)⟩
private def acquire : Request Op := ⟨3, managerIface, .protocol (.getControl 5 4 true)⟩
private def denied : Request Op := ⟨3, managerIface, .protocol (.getControl 6 4 false)⟩

private def advance (s : PowerState) (r : Request Op) : PowerState :=
  match step rules s r with
  | .ok next _ => next
  | _ => s

private def withManager := advance base bindManager
private def withOutput := advance withManager bindOutput
private def withOwner := advance withOutput acquire
private def duplicate := advance withOwner denied

private theorem duplicateReachable : Reachable duplicate :=
  .request (.request (.request (.request .initial (req := bindManager) rfl)
    (req := bindOutput) rfl) (req := acquire) rfl) (req := denied) rfl

theorem deniedSameOutputReachable :
    ∃ state : PowerState, Reachable state ∧
      state.world.data.controls 5 = some ⟨4, .active, none, none⟩ ∧
      state.world.data.controls 6 = some ⟨4, .denied, none, none⟩ :=
  ⟨duplicate, duplicateReachable, rfl, rfl⟩

theorem unavailableBadValueAlternativesReachable :
    ∃ state : PowerState, Reachable state ∧
      (∃ unchanged, step rules state ⟨6, controlIface, .protocol (.setMode 2 false)⟩ =
        .ok unchanged []) ∧
      step rules state ⟨6, controlIface, .protocol (.setMode 2 true)⟩ =
        .protocolError ⟨6, controlIface, 1⟩ :=
  ⟨duplicate, duplicateReachable, ⟨_, rfl⟩, rfl⟩

#print axioms scopedFrame
#print axioms createMatchesOutput
#print axioms createFramesOtherControl
#print axioms grantDenyPartition
#print axioms removedCannotGrant
#print axioms managerRetirementKeepsChildren
#print axioms controlRetirementRemovesChild
#print axioms unsupportedRequiresFailure
#print axioms supportedUpdatesMode
#print axioms changedModeRequiresNotice
#print axioms inactiveKeepsState
#print axioms invalidModeExcludesApply
#print axioms invalidModeExcludesUnsupported
#print axioms invalidModeExcludesDisappeared
#print axioms invalidModeExcludesIgnore
#print axioms applyExcludesUnsupported
#print axioms disappearedExcludesCommands
#print axioms inactiveExcludesCommands
#print axioms modeNoticesDisjoint
#print axioms failedIsNotMode
#print axioms failureKeepsResource
#print axioms failedRejectsModeNotices
#print axioms requestEventsHaveLiveRecipient
#print axioms deniedSameOutputReachable
#print axioms unavailableBadValueAlternativesReachable

end Wayland.OutputPower
