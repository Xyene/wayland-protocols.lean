import Wayland.Proto.ImageCopyCaptureReplay

namespace Wayland.ImageCopyCapture

theorem rules_frame {id : Id} {object : Object} {s : State Data} {action : Action Op}
    (h : protocol.owns (fun _ _ _ => false) s id object = false) :
    protocol.scoped.rules s id object action = none :=
  Replay.Protocol.scopedRules_frame protocol h

theorem removedOutputRequiresEvidence (w : CaptureWorld) (id : Id) :
    removedOutputTiming.Enabled (w, .output id) ↔ w.outputRemoved id = true := Iff.rfl

theorem toplevelDoesNotUseOutputRemoval (w : CaptureWorld) (id : Id) :
    ¬ removedOutputTiming.Enabled (w, .toplevel id) := by
  change ¬ false = true
  decide

theorem captureErrorDisjoint (c : FrameContext Unit) (late : captureLate.Enabled c) :
    ¬ noBuffer.Enabled c := by
  change c.frame.stage ≠ .editable at late
  have attached := c.frame.capturedHasBuffer late
  intro missing
  change c.frame.attachment.isNone = true at missing
  cases found : c.frame.attachment <;> simp [found] at attached missing

theorem creationExcludesLiveFrame (c : FrameConstruction) (newFrame : createFrame.Enabled c) :
    ¬ duplicateFrame.Enabled c := by
  change (!frameExists c.world.data c.session && !c.stopped) = true at newFrame
  change ¬ frameExists c.world.data c.session = true
  intro liveFrame
  simp [liveFrame] at newFrame

theorem cursorSessionPartition (c : CursorContext) :
    getCursorSession.Enabled c ↔ ¬ duplicateCursorSession.Enabled c := by
  change c.cursor.session.isNone = true ↔ ¬ c.cursor.session.isSome = true
  cases c.cursor.session <;> simp

theorem optionsPartition (c : SessionContext) :
    createSession.Enabled c ↔ ¬ invalidOptions.Enabled c := by
  change c.options ≤ 1 ↔ ¬ c.options > 1
  omega

theorem destroySessionPreservesFrames (w : CaptureWorld) (id : Id) :
    ∃ next, destroySession.effect (w, id) = .accept next ∧ next.data.frames = w.data.frames :=
  ⟨_, rfl, rfl⟩

theorem destroySourcePreservesSessions (w : CaptureWorld) (id : Id) :
    ∃ next, destroySource.effect (w, id) = .accept next ∧ next.data.sessions = w.data.sessions :=
  ⟨_, rfl, rfl⟩

theorem destroyFactoryPreservesPayloads (w : CaptureWorld) (id : Id) :
    destroyCaptureManager.effect (w, id) = .accept (w.kill id) ∧ (w.kill id).data = w.data :=
  ⟨rfl, rfl⟩

theorem readyRequiresMetadata (f : Frame) (ready : frameReady.Enabled f) :
    f.stage = .capturing ∧ f.transform.isSome = true ∧ f.time.isSome = true ∧
      f.knownSizeMismatch = false := by
  change (decide (f.stage = .capturing) && f.transform.isSome && f.time.isSome &&
    !f.knownSizeMismatch) = true at ready
  cases mismatch : f.knownSizeMismatch <;> simp_all [Bool.and_eq_true, and_assoc]

theorem batchDoneNeedsSize (s : Session) (done : doneBatch.Enabled s) :
    s.building.size.isSome = true ∧ (doneBatch.effect s).advertised = some s.building := by
  change (!s.stopped && s.building.size.isSome) = true at done
  exact ⟨(Bool.and_eq_true_iff.mp done).2, rfl⟩

theorem cursorOutsideRejectsMotion (c : Cursor) (outside : c.inside = false) :
    ¬ cursorPosition.Enabled (c, x, y) ∧ ¬ cursorHotspot.Enabled (c, x, y) := by
  change (¬ c.inside = true) ∧ (¬ c.inside = true)
  simp [outside]

theorem pendingHotspotKeepsCurrent (c : Cursor) :
    (cursorHotspot.effect (c, x, y)).hotspot = c.hotspot ∧
    (cursorHotspot.effect (c, x, y)).pendingHotspot = some (x, y) :=
  ⟨rfl, rfl⟩

theorem retiredReceiverNeverAccepts {s : State Data} {r : Request Op}
    (retired : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead retired

def initial : State Data := {world := {data := {}}}

inductive Reachable : State Data → Prop where
  | initial : Reachable ImageCopyCapture.initial
  | accepted : Reachable s → Wayland.step rules s r = .ok next events → Reachable next

private def run (s : State Data) : List (Request Op) → Option (State Data)
  | [] => some s
  | r :: rest => match Wayland.step rules s r with
    | .ok next _ => run next rest
    | _ => none

private theorem runReachable (r : Reachable s) (h : run s requests = some next) :
    Reachable next := by
  induction requests generalizing s next with
  | nil =>
    simp [run] at h
    simpa [← h] using r
  | cons q tail ih =>
    simp only [run] at h
    split at h
    · rename_i next events accepted
      exact ih (.accepted r accepted) h
    all_goals contradiction

private def bind (id : Id) (iface : String) : Request Op :=
  ⟨id, iface, .core (.bind (.foreign iface) 1)⟩

private def create (object : Id) (interface : String) (op : Op) : Request Op :=
  ⟨object, interface, .protocol op⟩

private def capturedPrefix : List (Request Op) :=
  [bind 3 "wl_output", bind 4 outputManager, bind 5 manager,
   create 4 outputManager (.source 6 (.output 3)),
   create 5 manager (.session 7 6 0),
   create 7 sessionIface (.frame 8),
   create 8 frameIface (.attach 9),
   create 8 frameIface .capture]

private def captured : State Data := (run initial capturedPrefix).getD initial

private theorem capturedReachable : Reachable captured :=
  runReachable Reachable.initial (requests := capturedPrefix) rfl

theorem lateInvalidDamageOverlap :
    ∃ s frame, Reachable s ∧ s.world.data.frames.lookup 8 = some frame ∧
      damageLate.Enabled ⟨s.world, 8, frame, ⟨0, 0, 0, 1⟩⟩ ∧
      invalidDamage.Enabled ⟨s.world, 8, frame, ⟨0, 0, 0, 1⟩⟩ ∧
      Wayland.step rules s (create 8 frameIface (.damage ⟨0, 0, 0, 1⟩)) =
        .unspecified ⟨"imageCopyCapture.damagePrecedence", true⟩ := by
  refine ⟨captured, _, capturedReachable, rfl, ?_, rfl, rfl⟩
  change Stage.capturing ≠ Stage.editable
  decide

theorem acceptAfterFrameRetired :
    ∃ s, Reachable s ∧
      Wayland.step rules s (create 7 sessionIface (.frame 10)) =
        .protocolError ⟨7, sessionIface, 1⟩ ∧
      ∃ next final,
        Wayland.step rules s ⟨8, frameIface, .core .destroy⟩ = .ok next [] ∧
        Wayland.step rules next (create 7 sessionIface (.frame 10)) = .ok final [] :=
  ⟨captured, capturedReachable, rfl, _, _, rfl, rfl⟩

#print axioms rules_frame
#print axioms removedOutputRequiresEvidence
#print axioms toplevelDoesNotUseOutputRemoval
#print axioms captureErrorDisjoint
#print axioms creationExcludesLiveFrame
#print axioms cursorSessionPartition
#print axioms optionsPartition
#print axioms destroySessionPreservesFrames
#print axioms destroySourcePreservesSessions
#print axioms destroyFactoryPreservesPayloads
#print axioms readyRequiresMetadata
#print axioms batchDoneNeedsSize
#print axioms cursorOutsideRejectsMotion
#print axioms pendingHotspotKeepsCurrent
#print axioms retiredReceiverNeverAccepts
#print axioms lateInvalidDamageOverlap
#print axioms acceptAfterFrameRetired

end Wayland.ImageCopyCapture
