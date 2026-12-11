import Wayland.Proto.TearingControlReplay
import Wayland.Proto.SubsurfaceReplay

namespace Wayland.TearingControl

inductive Reachable : TState → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s request = .ok next events → Reachable next

theorem uniqueAssociations (s : TState) :
    (s.world.data.associations.map Prod.fst).Nodup ∧
    (s.world.data.associations.map Prod.snd).Nodup :=
  ⟨s.world.data.uniqueControls, s.world.data.uniqueSurfaces⟩

theorem constructorPartition (c : Construction) :
    (duplicate.Enabled c ∧ ¬ associate.Enabled c) ∨
    (associate.Enabled c ∧ ¬ duplicate.Enabled c) := by
  cases current : c.world.data.hasSurface c.surface <;>
    simp [duplicate, associate, Clause.Enabled, Guard.ofBool, current]

theorem destructorPartition (c : Destruction) :
    (resetHint.Enabled c ∧ ¬ destroyInert.Enabled c) ∨
    (destroyInert.Enabled c ∧ ¬ resetHint.Enabled c) := by
  cases current : c.world.surface c.surface <;>
    simp [resetHint, destroyInert, Clause.Enabled, Guard.ofBool, current]

theorem acceptedHintExcludesGaps (c : HintRequest) :
    stageHint.Enabled c → ¬ unknownHint.Enabled c ∧ ¬ inertHint.Enabled c := by
  cases current : c.world.surface c.surface <;> cases known : knownHint c.value <;>
    simp [stageHint, unknownHint, inertHint, Clause.Enabled, Guard.ofBool, current, known]

theorem newSurfaceDefaultsToVsync (version : Nat) : currentHint {version} = vsync := rfl

theorem hintStagingFramesCurrent (wl : Surface) (value : Nat) :
    currentHint (wl.setPendingProperty (.presentationHint value)) = currentHint wl ∧
      pendingHint (wl.setPendingProperty (.presentationHint value)) = some value :=
  ⟨rfl, rfl⟩

theorem commitConsumesHint (wl : Surface) (value : Nat) :
    currentHint (wl.setPendingProperty (.presentationHint value)).commit = value ∧
      pendingHint (wl.setPendingProperty (.presentationHint value)).commit = none :=
  ⟨rfl, rfl⟩

theorem managerDestructionFramesControls (world : TWorld) (manager : Id) :
    (world.kill manager).data = world.data := rfl

theorem privateRulesFrame {id : Id}
    (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

private def runRequests (s : TState) : List (Request Op) → Option TState
  | [] => some s
  | request :: rest => match Wayland.step rules s request with
    | .ok next _ => runRequests next rest
    | _ => none

private theorem requestsReachable (start : Reachable s) (accepted : runRequests s requests = some next) :
    Reachable next := by
  induction requests generalizing s with
  | nil => cases accepted; exact start
  | cons _ _ ih =>
    simp only [runRequests] at accepted
    split at accepted
    · rename_i _ _ step
      exact ih (.request start step) accepted
    all_goals contradiction

private def surfaceId : Id := 5
private def firstControl : Id := 6
private def secondControl : Id := 8
private def get (manager control : Id) : Request Op :=
  ⟨manager, managerInterface, .protocol (.getControl control surfaceId)⟩
private def destroy (object : Id) (iface : String) : Request Op := ⟨object, iface, .core .destroy⟩
private def change (value : Nat) : Request Op :=
  ⟨firstControl, controlInterface, .protocol (.setHint value)⟩
private def commit : Request Op := ⟨surfaceId, "wl_surface", .core .commit⟩
private def setup : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨4, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨7, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨3, "wl_compositor", .core (.createSurface surfaceId)⟩,
   get 4 firstControl]
private def initial : TState := Wayland.initial {}
private def active : TState := (runRequests initial setup).getD initial
private theorem activeReachable : Reachable active :=
  requestsReachable Reachable.initial (requests := setup) rfl

theorem duplicateThroughOtherManager :
    ∃ s, Reachable s ∧ Wayland.step rules s (get 7 secondControl) =
      .protocolError ⟨7, managerInterface, 0⟩ :=
  ⟨active, activeReachable, rfl⟩

private def detachSurface : Request Op := destroy surfaceId "wl_surface"
private def orphan : TState := (runRequests active [detachSurface]).getD initial
private theorem orphanReachable : Reachable orphan :=
  requestsReachable activeReachable (requests := [detachSurface]) rfl

theorem inertControlCanRetire :
    ∃ s next, Reachable s ∧ s.world.surface surfaceId = none ∧
      Wayland.step rules s (destroy firstControl controlInterface) = .ok next [] ∧
      next.world.get firstControl = none ∧ next.world.data.surfaceOf firstControl = none := by
  exact ⟨orphan, (runRequests orphan [destroy firstControl controlInterface]).getD initial,
    orphanReachable, rfl, rfl, rfl, rfl⟩

theorem inertUnknownOverlapReachable :
    ∃ c, Reachable c ∧
      (unknownHint.Enabled ⟨c.world, surfaceId, 5⟩ ∧ inertHint.Enabled ⟨c.world, surfaceId, 5⟩) ∧
      Wayland.step rules c (change 5) = .unspecified {name := "tearingControl.inertUnknownHint"} := by
  exact ⟨orphan, orphanReachable, ⟨rfl, rfl⟩, rfl⟩

theorem invalidHintGapControls :
    Wayland.step rules active (change 5) = .unspecified {name := "tearingControl.unknownHint"} ∧
      Wayland.step rules orphan (change async) = .unspecified {name := "tearingControl.inertHint"} :=
  ⟨rfl, rfl⟩

private def current (s : TState) := (s.world.surface surfaceId).map currentHint
private def pending (s : TState) := (s.world.surface surfaceId).bind pendingHint
private def useControl : List (Request Op) := [destroy 4 managerInterface, change async, commit]
private def used : TState := (runRequests active useControl).getD initial
private def replaceControl : List (Request Op) := [destroy firstControl controlInterface, get 7 secondControl]
private def replaced : TState := (runRequests used replaceControl).getD initial
private def committed : TState := (runRequests replaced [commit]).getD initial

theorem resetWaitsForCommitAfterReplacement :
    Reachable used ∧ Reachable replaced ∧ Reachable committed ∧
      current used = some async ∧ current replaced = some async ∧ pending replaced = some vsync ∧
      current committed = some vsync ∧
      replaced.world.data.surfaceOf firstControl = none ∧
      replaced.world.data.surfaceOf secondControl = some surfaceId := by
  have usedReachable := requestsReachable activeReachable (requests := useControl) (next := used) rfl
  have replacedReachable := requestsReachable usedReachable (requests := replaceControl) (next := replaced) rfl
  exact ⟨usedReachable, replacedReachable, requestsReachable replacedReachable (requests := [commit]) rfl,
    rfl, rfl, rfl, rfl, rfl, rfl⟩

private def withSubsurface :=
  (Subsurface.protocol.scoped fun s _ wl =>
    wl.roleObject.any fun id => (s.world.get id).any (·.iface == "wl_subsurface")).product protocol.scoped

private abbrev SharedOp := Sum Subsurface.Op Op
private abbrev SharedState := State (Subsurface.Data × Data)

private def runShared (s : SharedState) : List (Request SharedOp) → Option SharedState
  | [] => some s
  | request :: rest => match Wayland.step withSubsurface.rules s request with
    | .ok next _ =>
      let name := match request.action with | .core .commit => "commit" | _ => ""
      let message : Replay.Message := ⟨"request", 0, request.object, request.interface, name, #[],
        none, none, .null, none⟩
      runShared (withSubsurface.afterRequest s message next) rest
    | _ => none

private def liftRequest (request : Request Op) : Request SharedOp :=
  let action := match request.action with
    | .core op => .core op
    | .protocol op => .protocol (.inr op)
  {request with action}

private def parentId : Id := 11
private def sharedPrefix : List (Request SharedOp) :=
  setup.map liftRequest ++
    [⟨10, "wl_subcompositor", .core (.bind (.foreign "wl_subcompositor") 1)⟩,
     ⟨3, "wl_compositor", .core (.createSurface parentId)⟩,
     ⟨10, "wl_subcompositor", .protocol (.inl (.getSubsurface 12 surfaceId parentId))⟩,
     liftRequest (change async), liftRequest commit, liftRequest (destroy firstControl controlInterface)]

private def sharedInitial := Wayland.initial withSubsurface.initial
private def queued := (runShared sharedInitial sharedPrefix).getD sharedInitial
private def parentCommit : Request SharedOp := ⟨parentId, "wl_surface", .core .commit⟩
private def activated := (runShared queued [parentCommit]).getD sharedInitial

theorem synchronizedCommitKeepsLaterResetPending :
    runShared sharedInitial sharedPrefix = some queued ∧
    runShared queued [parentCommit] = some activated ∧
    (queued.world.surface surfaceId).map currentHint = some vsync ∧
    (activated.world.surface surfaceId).map currentHint = some async ∧
    (activated.world.surface surfaceId).bind pendingHint = some vsync :=
  ⟨rfl, rfl, rfl, rfl, rfl⟩

#print axioms uniqueAssociations
#print axioms constructorPartition
#print axioms destructorPartition
#print axioms acceptedHintExcludesGaps
#print axioms newSurfaceDefaultsToVsync
#print axioms hintStagingFramesCurrent
#print axioms commitConsumesHint
#print axioms managerDestructionFramesControls
#print axioms privateRulesFrame
#print axioms duplicateThroughOtherManager
#print axioms inertControlCanRetire
#print axioms inertUnknownOverlapReachable
#print axioms invalidHintGapControls
#print axioms resetWaitsForCommitAfterReplacement
#print axioms synchronizedCommitKeepsLaterResetPending

end Wayland.TearingControl
