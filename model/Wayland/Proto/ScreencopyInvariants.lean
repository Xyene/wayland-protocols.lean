import Wayland.Proto.ScreencopyReplay

namespace Wayland.Screencopy

theorem terminalFrame_noFurtherSignal {f : Frame} (terminal : f.phase.finished = true) :
    ∀ signal, (applySignal f signal).isOk = false := by
  intro signal
  cases phase : f.phase <;> simp [phase, Phase.finished] at terminal
  all_goals
    cases signal <;>
      simp [applySignal, offerShm, offerDmabuf, finishOffers, indicateFlags, indicateDamage,
        indicateReady, indicateFailure, Guard.ofBool, Clause.test, Phase.finished, Phase.awaitsOffers,
        phase, Except.isOk, Except.toBool]

theorem readyNeedsFlags {f next : Frame} {time : Timestamp} {clause : String}
    (accepted : applySignal f (.ready time) = .ok (next, clause)) :
    ∃ copy bits, f.phase = .flagged copy bits ∧ time.nanoseconds < 1000000000 ∧
      (copy.withDamage = true → copy.damageEvents > 0) := by
  cases phase : f.phase <;>
    simp [applySignal, indicateReady, Clause.test, Guard.ofBool, phase] at accepted
  rename_i copy bits
  by_cases valid : time.nanoseconds < 1000000000
  · refine ⟨copy, bits, rfl, valid, ?_⟩
    intro damage
    by_cases present : 0 < copy.damageEvents
    · exact present
    · simp [valid, damage, present] at accepted
  · simp [valid] at accepted

theorem ordinaryCopy_hasNoDamage {f : Frame} {copy : Copy}
    (ordinary : copy.withDamage = false)
    (inFlight : f.phase = .copying copy ∨ ∃ bits, f.phase = .flagged copy bits) :
    (applySignal f .damage).isOk = false := by
  rcases inFlight with phase | ⟨bits, phase⟩ <;>
    simp [applySignal, indicateDamage, Clause.test, Guard.ofBool, phase, ordinary,
      Except.isOk, Except.toBool]

theorem observeRequiresLiveFrame {w next : World Data} {id : Id}
    (h : observe w id signal = .ok (next, clause)) :
    w.liveRecipient ⟨id, frameInterface, "", []⟩ = true := by
  cases live : w.liveRecipient ⟨id, frameInterface, "", []⟩ with
  | true => rfl
  | false => simp [observe, live] at h

theorem destroyManager_keepsFrames (w : World Data) (id : Id) :
    ∃ next, resolve (initial w.data) (Decision.ofClause destroyManager (w, id)) = .ok next [] ∧
      next.world.data.frames = w.data.frames :=
  ⟨_, rfl, rfl⟩

theorem versionOne_cannotCopyWithDamage {c : CopyContext}
    (legacy : c.frame.version = 1) (damage : c.withDamage = true) :
    copyDecision c = badMethod := by
  simp [copyDecision, legacy, damage]

theorem outsideInterfaceFrame {s : State Data} {id : Id} {obj : Object}
    (outside : interfaces.contains obj.iface = false) :
    protocol.scoped.rules s id obj action = none := by
  apply Replay.Protocol.scopedRules_frame
  cases obj <;> simp_all [protocol, Replay.Protocol.owns, Object.iface]

theorem captureGuards_disjoint {c : Capture} (whole : captureOutput.Enabled c)
    (region : captureRegion.Enabled c) : False := by
  have isNone := (captureOutput.test_reflects c).mpr whole
  have isSome := (captureRegion.test_reflects c).mpr region
  cases c.frame.region <;>
    simp_all [captureOutput, captureRegion, Clause.test, Guard.ofBool]

theorem copyEffects_disjoint {c : CopyContext} (ordinary : copyFrame.Enabled c)
    (damaged : copyDamaged.Enabled c) : False := by
  have hOrdinary := (copyFrame.test_reflects c).mpr ordinary
  have hDamaged := (copyDamaged.test_reflects c).mpr damaged
  simp only [copyFrame, copyDamaged, Clause.test, Guard.ofBool, Bool.and_eq_true,
    decide_eq_true_eq] at hOrdinary hDamaged
  simp_all

abbrev CopyState := State Data

/-- Accepted wire requests, governed frame observations, and positive
descriptor evidence from an accepted shared-memory constructor. -/
inductive Reachable : CopyState → Prop where
  | initial : Reachable (Wayland.initial ({} : Data))
  | request : Reachable s → step rules s r = .ok next obligations → Reachable next
  | observed {id : Id} : Reachable s → observe s.world id signal = .ok (world, clause) →
      Reachable {s with world}
  | shmCreated {id : Id} : Reachable s → Reachable
      {s with world := s.world.withData (s.world.data.observeShmBuffer id layout)}

private def req (id : Id) (iface : String) (action : Action Op) : Request Op :=
  ⟨id, iface, action⟩

private def request (s : CopyState) (r : Request Op) : CopyState :=
  match step rules s r with
  | .ok next _ => next
  | _ => s

private def receipt (s : CopyState) (id : Id) (signal : Signal) : CopyState :=
  match observe s.world id signal with
  | .ok (next, _) => {s with world := next}
  | .error _ => s

private def witnessStart : CopyState := Wayland.initial {}

private def withOutput : CopyState :=
  request witnessStart (req 3 "wl_output" (.core (.bind (.foreign "wl_output") 4)))

private def withManager : CopyState :=
  request withOutput (req 4 managerInterface (.core (.bind (.foreign managerInterface) 3)))

private def withFrame : CopyState :=
  request withManager (req 4 managerInterface (.protocol (.capture 6 0 3 none)))

private def withOffers : CopyState :=
  receipt (receipt withFrame 6 (.shm ⟨1, 1280, 800, 5120⟩)) 6 .bufferDone

private def bufferCreated (s : CopyState) (id : Id) (layout : ShmLayout) : CopyState :=
  {s with world := s.world.withData (s.world.data.observeShmBuffer id layout)}

private def beforeCopy : CopyState :=
  bufferCreated (bufferCreated withOffers 7 ⟨1, 1280, 800, 5120⟩) 8 ⟨1, 10, 10, 40⟩

private def afterCopy : CopyState :=
  request beforeCopy (req 6 frameInterface (.protocol (.copy 7 false false)))

private theorem beforeCopy_reachable : Reachable beforeCopy :=
  have output : Reachable withOutput :=
    .request (r := req 3 "wl_output" (.core (.bind (.foreign "wl_output") 4))) .initial rfl
  have manager : Reachable withManager :=
    .request (r := req 4 managerInterface (.core (.bind (.foreign managerInterface) 3))) output rfl
  have frame : Reachable withFrame :=
    .request (r := req 4 managerInterface (.protocol (.capture 6 0 3 none))) manager rfl
  have shm : Reachable (receipt withFrame 6 (.shm ⟨1, 1280, 800, 5120⟩)) :=
    .observed (id := 6) (signal := .shm ⟨1, 1280, 800, 5120⟩) frame rfl
  have offers : Reachable withOffers :=
    .observed (id := 6) (signal := .bufferDone) shm rfl
  .shmCreated (id := 8) (layout := ⟨1, 10, 10, 40⟩)
    (.shmCreated (id := 7) (layout := ⟨1, 1280, 800, 5120⟩) offers)

private theorem afterCopy_reachable : Reachable afterCopy :=
  .request (r := req 6 frameInterface (.protocol (.copy 7 false false))) beforeCopy_reachable rfl

theorem copyFaultOverlap_reachable :
    ∃ s : CopyState, Reachable s ∧
      step rules s (req 6 frameInterface (.protocol (.copy 8 false true))) =
        .unspecified {name := "screencopy.copyFaultPrecedence", requiresError := true} :=
  ⟨afterCopy, afterCopy_reachable, rfl⟩

theorem copyFaultControls :
    step rules beforeCopy (req 6 frameInterface (.protocol (.copy 8 false true))) =
      .protocolError ⟨6, frameInterface, 1⟩ ∧
    step rules afterCopy (req 6 frameInterface (.protocol (.copy 7 false false))) =
      .protocolError ⟨6, frameInterface, 0⟩ :=
  ⟨rfl, rfl⟩

#print axioms terminalFrame_noFurtherSignal
#print axioms readyNeedsFlags
#print axioms ordinaryCopy_hasNoDamage
#print axioms observeRequiresLiveFrame
#print axioms destroyManager_keepsFrames
#print axioms versionOne_cannotCopyWithDamage
#print axioms outsideInterfaceFrame
#print axioms captureGuards_disjoint
#print axioms copyEffects_disjoint
#print axioms copyFaultOverlap_reachable
#print axioms copyFaultControls

end Wayland.Screencopy
