import Wayland.Proto.ExportDmabufReplay

namespace Wayland.ExportDmabuf

open Replay

private theorem phaseSelf (phase : Phase) : (phase == phase) = true := by
  cases phase <;> rfl

theorem stateClauses_doNotOverlap (c : Delivery) :
    (Clause.active stateClauses .state [] c).length ≤ 1 := by
  rcases c with ⟨w, id, ⟨output, cursor, permanent, phase⟩, signal⟩
  cases signal <;> cases phase <;>
    simp [Clause.active, stateClauses, describeFrame, transferObject, announceReady,
      cancelFrame, FramePhase.inFlight, Clause.test, Guard.ofBool, List.filter_cons, phaseSelf]
  all_goals split <;> decide

theorem terminalCannotObserve (c : Delivery) (terminal : c.frame.phase.inFlight = false) :
    (acceptDelivery c).isOk = false := by
  rcases c with ⟨w, id, ⟨output, cursor, permanent, phase⟩, signal⟩
  cases phase <;> simp [FramePhase.inFlight] at terminal
  all_goals
    cases signal
    case describe objects =>
      by_cases range : objects ≤ 4 <;>
        simp [acceptDelivery, Clause.active, stateClauses, describeFrame, transferObject, announceReady,
          cancelFrame, validTimestamp, validObjectCount, Clause.test, Guard.ofBool, phaseSelf,
          Except.isOk, Except.toBool, range]
    case ready nanos =>
      by_cases range : nanos < 1000000000 <;>
        simp [acceptDelivery, Clause.active, stateClauses, describeFrame, transferObject, announceReady,
          cancelFrame, validTimestamp, validObjectCount, Clause.test, Guard.ofBool, phaseSelf,
          Except.isOk, Except.toBool, range]
    all_goals
      simp [acceptDelivery, Clause.active, stateClauses, describeFrame, transferObject, announceReady,
        cancelFrame, validTimestamp, validObjectCount, FramePhase.inFlight, Clause.test, Guard.ofBool,
        phaseSelf, Except.isOk, Except.toBool]

theorem descriptionBound (c : Delivery) (enabled : validObjectCount.Enabled c)
    (signal : c.signal = .describe count) : count ≤ 4 := by
  simpa [validObjectCount, Clause.test, Guard.ofBool, signal] using
    (validObjectCount.test_reflects c).mpr enabled

theorem descriptionStartsFrame (c : Delivery) (enabled : describeFrame.Enabled c) :
    c.frame.phase = .waiting := by
  have test := (describeFrame.test_reflects c).mpr enabled
  cases signal : c.signal <;> cases phase : c.frame.phase <;>
    simp [describeFrame, Clause.test, Guard.ofBool, signal, phase] at test ⊢

theorem objectPreservesCountBound (c : Delivery) (enabled : transferObject.Enabled c)
    (phase : c.frame.phase = .collecting count received) :
    received + 1 ≤ count := by
  have test := (transferObject.test_reflects c).mpr enabled
  cases signal : c.signal <;>
    simp [transferObject, Clause.test, Guard.ofBool, signal, phase] at test
  exact test

theorem readyNeedsCompleteCount (c : Delivery) (enabled : announceReady.Enabled c) :
    ∃ count, c.frame.phase = .collecting count count ∧ 0 < count ∧
      c.frame.followsPermanentFailure = false := by
  have test := (announceReady.test_reflects c).mpr enabled
  cases phase : c.frame.phase <;> cases signal : c.signal <;>
    simp [announceReady, Clause.test, Guard.ofBool, signal, phase] at test
  obtain ⟨⟨positive, exactCount⟩, unblocked⟩ := test
  exact ⟨_, by simp [exactCount], positive, unblocked⟩

theorem timestampBound (c : Delivery) (enabled : validTimestamp.Enabled c)
    (signal : c.signal = .ready nanos) : nanos < 1000000000 := by
  simpa [validTimestamp, Clause.test, Guard.ofBool, signal] using
    (validTimestamp.test_reflects c).mpr enabled

theorem observeRequiresLiveFrame {w next : CaptureWorld} {id : Id}
    (accepted : observe w id signal = .ok (next, ids)) :
    w.liveRecipient ⟨id, frameInterface, "", []⟩ = true := by
  cases live : w.liveRecipient ⟨id, frameInterface, "", []⟩
  · simp [observe, live] at accepted
  · rfl

theorem managerDestroyFrames (w : CaptureWorld) (id : Id) :
    ∃ next, resolve (initial w.data) (Decision.ofClause destroyManager (w, id)) =
      .ok next [] ∧ next.world.data.frames = w.data.frames :=
  ⟨_, rfl, rfl⟩

theorem liveRegistryAliases_shareFailure (w : CaptureWorld) (failed : old ∈ w.data.permanentlyFailed)
    (first : w.outputGlobals.lookup old = some global) (second : w.outputGlobals.lookup alias = some global)
    (firstPresent : w.outputRemoved old = false) (secondPresent : w.outputRemoved alias = false) :
    knownFailed w alias = true := by
  apply List.any_eq_true.mpr
  exact ⟨old, failed, by simp [sameOutput, first, second, firstPresent, secondPresent]⟩

theorem removedAlias_doesNotMatch (w : CaptureWorld) (separate : a ≠ b)
    (removed : w.outputRemoved a = true) : sameOutput w a b = false := by
  simp [sameOutput, separate, removed]

theorem privateRuleFrame {id : Id} (h : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Protocol.scopedRules_frame protocol h

abbrev CaptureState := State Data

inductive Reachable : CaptureState → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → step rules s r = .ok next obligations → Reachable next
  | observed {id : Id} : Reachable s → observe s.world id signal = .ok (world, ids) →
    Reachable {s with world}

private def send (id : Id) (iface : String) (action : Action Op) : Request Op :=
  ⟨id, iface, action⟩

private def bind (id : Id) (iface : String) : Request Op :=
  send id iface (.core (.bind (.foreign iface) 1))

private def request (s : CaptureState) (r : Request Op) : CaptureState :=
  match step rules s r with
  | .ok next _ => next
  | _ => s

private def receipt (s : CaptureState) (id : Id) (signal : Signal) : CaptureState :=
  match observe s.world id signal with
  | .ok (world, _) => {s with world}
  | .error _ => s

private def started : CaptureState := Wayland.initial {}
private def withOutput : CaptureState := request started (bind 3 "wl_output")
private def withManager : CaptureState := request withOutput (bind 4 managerInterface)
private def capture (id : Id) : Request Op := send 4 managerInterface (.protocol (.capture id 0 3))
private def withFrame : CaptureState := request withManager (capture 5)
private def described : CaptureState := receipt withFrame 5 (.describe 2)
private def oneObject : CaptureState := receipt described 5 .object
private def twoObjects : CaptureState := receipt oneObject 5 .object

theorem withFrameReachable : Reachable withFrame :=
  .request (r := capture 5)
    (.request (r := bind 4 managerInterface) (.request (r := bind 3 "wl_output") .initial rfl) rfl) rfl

theorem successfulFrameReachable :
    ∃ s : CaptureState, Reachable s ∧ (s.world.data.frames.lookup 5).map (·.phase) = some .ready := by
  have description : Reachable described := .observed (id := 5) (signal := .describe 2) withFrameReachable rfl
  have one : Reachable oneObject := .observed (id := 5) (signal := .object) description rfl
  have two : Reachable twoObjects := .observed (id := 5) (signal := .object) one rfl
  exact ⟨receipt twoObjects 5 (.ready 999999999),
    .observed (id := 5) (signal := .ready 999999999) two rfl, rfl⟩

theorem cancelMayInterruptObjects :
    ∃ s : CaptureState, Reachable s ∧
      (s.world.data.frames.lookup 5).map (·.phase) = some (.cancelled .resizing) := by
  have description : Reachable described := .observed (id := 5) (signal := .describe 2) withFrameReachable rfl
  have one : Reachable oneObject := .observed (id := 5) (signal := .object) description rfl
  exact ⟨receipt oneObject 5 (.cancel .resizing),
    .observed (id := 5) (signal := .cancel .resizing) one rfl, rfl⟩

private def permanent : CaptureState := receipt withFrame 5 (.cancel .permanent)
private def retry : CaptureState := request permanent (capture 6)

theorem permanentComposesWithCancel :
    Reachable permanent ∧
    (permanent.world.data.frames.lookup 5).map (·.phase) = some (.cancelled .permanent) ∧
    knownFailed permanent.world 3 = true :=
  ⟨.observed (id := 5) (signal := .cancel .permanent) withFrameReachable rfl, rfl, rfl⟩

theorem sameSourceRetryCannotBecomeReady :
    Reachable retry ∧
    (retry.world.data.frames.lookup 6).map (·.followsPermanentFailure) = some true ∧
    observe (receipt (receipt retry 6 (.describe 1)) 6 .object).world 6 (.ready 0) =
      .error "exportDmabuf.frameSequence" :=
  ⟨.request (r := capture 6) permanentComposesWithCancel.1 rfl, rfl, rfl⟩

theorem readyControls :
    observe oneObject.world 5 (.ready 0) = .error "exportDmabuf.frameSequence" ∧
    observe twoObjects.world 5 (.ready 1000000000) = .error "exportDmabuf.invalidTimestamp" ∧
    (observe twoObjects.world 5 (.ready 0)).isOk = true :=
  ⟨rfl, rfl, rfl⟩

theorem pendingFrameOutlivesManager :
    ∃ s : CaptureState, Reachable s ∧ (s.world.get 4).isNone ∧
      (s.world.data.frames.lookup 5).map (·.phase) = some (.cancelled .temporary) := by
  let dropManager := send 4 managerInterface (.core .destroy)
  let surviving := request withFrame dropManager
  have destroyed : Reachable surviving := .request (r := dropManager) withFrameReachable rfl
  exact ⟨receipt surviving 5 (.cancel .temporary),
    .observed (id := 5) (signal := .cancel .temporary) destroyed rfl, rfl, rfl⟩

#print axioms stateClauses_doNotOverlap
#print axioms terminalCannotObserve
#print axioms descriptionBound
#print axioms descriptionStartsFrame
#print axioms objectPreservesCountBound
#print axioms readyNeedsCompleteCount
#print axioms timestampBound
#print axioms observeRequiresLiveFrame
#print axioms managerDestroyFrames
#print axioms liveRegistryAliases_shareFailure
#print axioms removedAlias_doesNotMatch
#print axioms privateRuleFrame
#print axioms withFrameReachable
#print axioms successfulFrameReachable
#print axioms cancelMayInterruptObjects
#print axioms permanentComposesWithCancel
#print axioms sameSourceRetryCannotBecomeReady
#print axioms readyControls
#print axioms pendingFrameOutlivesManager

end Wayland.ExportDmabuf
