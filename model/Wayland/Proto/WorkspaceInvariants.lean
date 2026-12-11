import Wayland.Proto.WorkspaceReplay

open Replay

namespace Wayland.Workspace

theorem publishedValid (w : WWorld) (id : Id) :
    (w.data.published id).1.valid = true :=
  (w.data.published id).2

theorem publishedSingleGroup (w : WWorld) (manager id : Id) (ws : Workspace)
    (member : (id, ws) ∈ (w.data.published manager).1.workspaces) : ws.groups.length ≤ 1 := by
  have valid := publishedValid w manager
  unfold Snapshot.valid at valid
  have perWorkspace := List.all_eq_true.mp (Bool.and_eq_true_iff.mp valid).2 (id, ws) member
  exact of_decide_eq_true (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp perWorkspace).1).2

theorem publishedCoordinatesCompatible (w : WWorld) (manager : Id) {id other : Id}
    (first : (id, ws) ∈ (w.data.published manager).1.workspaces)
    (second : (other, candidate) ∈ (w.data.published manager).1.workspaces) (different : id ≠ other) :
    Snapshot.compatibleCoordinates ws candidate = true := by
  have valid := publishedValid w manager
  unfold Snapshot.valid at valid
  have perWorkspace := List.all_eq_true.mp (Bool.and_eq_true_iff.mp valid).2 (id, ws) first
  have pair := List.all_eq_true.mp (Bool.and_eq_true_iff.mp perWorkspace).2 (other, candidate) second
  simpa [different] using pair

theorem donePublishesSnapshot (w : WWorld) (manager : Id) (valid : (pendingSnapshot w manager).valid = true) :
    ((done.effect (w, manager)).data.published manager).1 = pendingSnapshot w manager := by
  simp [done, publish, valid, World.withData]

theorem publishFramesOtherManager (w : WWorld) (different : other ≠ manager) :
    (publish w manager).data.published other = w.data.published other := by
  by_cases valid : (pendingSnapshot w manager).valid = true <;>
    simp [publish, World.withData, different, valid]

theorem eventsStageBeforeDone (w : WWorld) (ws : Workspace) (id manager group : Id) :
    (putWorkspace w id (ws.enter group)).data.published manager = w.data.published manager ∧
    (putWorkspace w id (ws.leave group)).data.published manager = w.data.published manager :=
  ⟨rfl, rfl⟩

theorem batchMovesAsOne (w : WWorld) (id : Id) (m : Manager) :
    (putManager w id (some m.commit)).data.managers id =
      some {m with commands := [], lastCommit := m.commands} := by
  simp [putManager, World.withData, Manager.commit]

theorem queuedCommandFramesPublishedAndCommitted (w : WWorld) (id : Id) (command : Intent)
    (old : w.data.managers id = some m) :
    (enqueue w id command).data.published = w.data.published ∧
    (enqueue w id command).data.managers id =
      some {m with commands := m.commands ++ [command]} := by
  simp [enqueue, putManager, World.withData, old]

theorem groupIgnoreAgree (c : Command) :
    groupInert.effect c = groupUnsupported.effect c := rfl

theorem workspaceIgnoreAgree (c : Command) :
    workspaceInert.effect c = workspaceUnsupported.effect c := rfl

theorem queuedCommandExcludesIgnore (c : Command) (queued : canQueue c = true) :
    groupInert.test c = false ∧ workspaceInert.test c = false ∧
    groupUnsupported.test c = false ∧ workspaceUnsupported.test c = false := by
  have mode := (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp queued).1)
  have active : c.removed = false := by
    cases removed : c.removed <;> simp_all
  simp [groupInert, workspaceInert, groupUnsupported, workspaceUnsupported,
    Clause.test, Guard.ofBool, active, mode.2]

theorem stageWorkspaceMethodsExclusive (c : Command) :
    ([stageActivate, stageDeactivate, stageRemove, stageAssign].filter (·.test c)).length ≤ 1 := by
  rcases c with ⟨w, manager, removed, caps, intent⟩
  cases intent <;> simp [stageActivate, stageDeactivate, stageRemove, stageAssign, Clause.test,
    Guard.ofBool, List.filter] <;> split <;> decide

theorem stopExcludesCommit (w : WWorld) (id : Id) (m : Manager) :
    afterStop.test (w, id, m) = true → commit.test (w, id, m) = false := by
  simp [afterStop, commit, Clause.test, Guard.ofBool]

theorem finishedRetiresManager (w : WWorld) (id : Id) :
    ((finished.effect (w, id)).data.managers id = none) ∧
      (finished.effect (w, id)).dead.contains id = true ∧
      (finished.effect (w, id)).data.groups = w.data.groups ∧
      (finished.effect (w, id)).data.workspaces = w.data.workspaces := by
  simp [finished, putManager, World.withData, World.kill]

theorem groupRemovedKeepsDestructor (w : WWorld) (id : Id) (group : Group) :
    groupDestroy.test (groupRemoved.effect (w, id, group), id) = true := by
  simp [groupDestroy, groupRemoved, Clause.test, Guard.ofBool, putGroup, store, World.withData]

theorem workspaceRemovedKeepsDestructor (w : WWorld) (id : Id) (ws : Workspace) :
    workspaceDestroy.test (workspaceRemoved.effect (w, id, ws), id) = true := by
  simp [workspaceDestroy, workspaceRemoved, Clause.test, Guard.ofBool, putWorkspace, store, World.withData]

theorem arrivalStartsUnassigned (w : WWorld) (manager id : Id) :
    (((announceWorkspace.effect (w, manager, id)).data.workspaces.lookup id).map Workspace.groups) =
      some [] := by
  simp [announceWorkspace, putWorkspace, store, World.withData]

theorem announcedWorkspaceIsLive (w : WWorld) (manager id : Id)
    (enabled : announceWorkspace.Enabled (w, manager, id)) :
    liveAs (announceWorkspace.effect (w, manager, id)) id workspaceIface = true := by
  have selected := (announceWorkspace.test_reflects _).mpr enabled
  change ((w.data.managers manager).isSome && w.fresh id) = true at selected
  have fresh := (Bool.and_eq_true_iff.mp selected).2
  have notDead : (!w.dead.contains id) = true := (Bool.and_eq_true_iff.mp fresh).2
  have absent : id ∉ w.dead := by simpa using notDead
  simp [announceWorkspace, putWorkspace, liveAs, World.withData, World.put, World.get,
    World.liveRecipient, Object.iface, absent]

theorem distinctGroupMoveCommutes (ws : Workspace) (outgoing incoming : Id)
    (different : incoming ≠ outgoing) :
    (ws.enter incoming).leave outgoing = (ws.leave outgoing).enter incoming := by
  have keep : (incoming != outgoing) = true := bne_iff_ne.mpr different
  unfold Workspace.enter Workspace.leave
  simp only [List.filter_cons, keep, ite_true, List.filter_filter]
  congr 2
  congr 1
  funext id
  exact Bool.and_comm _ _

inductive ReplayMove where
  | request (message : Request Op)
  | event (message : Seen)

def applyMove (s : WState) : ReplayMove → Option WState
  | .request r => match Wayland.step rules s r with
    | .ok next _ => some next
    | _ => none
  | .event e => (observe s.world e).toOption.map (fun (world, _) => {s with world})

def runHistory (s : WState) : List ReplayMove → Option WState
  | [] => some s
  | step :: rest => (applyMove s step).bind (fun after => runHistory after rest)

inductive Reachable : WState → Prop where
  | initial : Reachable (Wayland.initial {})
  | advance : Reachable before → applyMove before move = some after → Reachable after

theorem runHistory_reachable (before : Reachable s) (accepted : runHistory s moves = some next) :
    Reachable next := by
  induction moves generalizing s with
  | nil =>
    have same : s = next := Option.some.inj accepted
    exact same ▸ before
  | cons m moves ih =>
    cases step : applyMove s m with
    | none => simp [runHistory, step] at accepted
    | some after => exact ih (.advance before step) (by simpa [runHistory, step] using accepted)

def initialHistory : List ReplayMove :=
  [.request ⟨3, managerIface, .core (.bind (.foreign managerIface) 1)⟩,
   .event (.announceGroup 3 4), .event (.groupCapabilities 4 0),
   .event (.announceGroup 3 5), .event (.groupCapabilities 5 1),
   .event (.announceWorkspace 3 6), .event (.name 6 "first"),
   .event (.workspaceCapabilities 6 8), .event (.state 6 1),
   .event (.workspaceEnter 4 6), .event (.done 3)]

def exampleState : WState :=
  (runHistory (Wayland.initial {}) initialHistory).getD (Wayland.initial {})

theorem exampleReachable : Reachable exampleState :=
  runHistory_reachable .initial (moves := initialHistory) rfl

def unsettledMove : WState :=
  (runHistory exampleState [.event (.workspaceEnter 5 6)]).getD (Wayland.initial {})

def completedMove : WState :=
  (runHistory unsettledMove [.event (.workspaceLeave 4 6), .event (.done 3)]).getD (Wayland.initial {})

theorem transientMultipleMembershipReachable :
    Reachable unsettledMove ∧
    (unsettledMove.world.data.workspaces.lookup 6).map Workspace.groups = some [5, 4] ∧
    (((unsettledMove.world.data.published 3).1.workspaces.lookup 6).map Workspace.groups) = some [4] ∧
    (match observe unsettledMove.world (.done 3) with
      | .error id => id = "ext_workspace_manager_v1.done.publish"
      | .ok _ => False) :=
  ⟨runHistory_reachable exampleReachable (moves := [.event (.workspaceEnter 5 6)]) rfl, rfl, rfl, rfl⟩

theorem movingBetweenGroupsPublishesSingleMembership :
    Reachable completedMove ∧
    (((completedMove.world.data.published 3).1.workspaces.lookup 6).map Workspace.groups) = some [5] :=
  ⟨runHistory_reachable transientMultipleMembershipReachable.1
    (moves := [.event (.workspaceLeave 4 6), .event (.done 3)]) rfl, rfl⟩

def removedGroup : WState :=
  (runHistory completedMove [.event (.groupRemoved 4)]).getD (Wayland.initial {})

def ignoreContext : Command := ⟨removedGroup.world, 3, true, some 0, .create 4 "new"⟩

theorem groupIgnoreOverlapReachable :
    Reachable removedGroup ∧
    groupEntry removedGroup.world 4 = .ok {manager := 3, removed := true, capabilities := some 0} ∧
    groupInert.Enabled ignoreContext ∧ groupUnsupported.Enabled ignoreContext :=
  ⟨runHistory_reachable movingBetweenGroupsPublishesSingleMembership.1 (moves := [.event (.groupRemoved 4)]) rfl,
    rfl, (groupInert.test_reflects _).mp rfl, (groupUnsupported.test_reflects _).mp rfl⟩

def removedWorkspace : WState :=
  (runHistory completedMove [.event (.workspaceLeave 5 6), .event (.workspaceRemoved 6)]).getD (Wayland.initial {})

def ignoredWorkspaceCommand : Command := ⟨removedWorkspace.world, 3, true, some 8, .remove 6⟩

theorem workspaceIgnoreOverlapReachable :
    Reachable removedWorkspace ∧
    workspaceInert.Enabled ignoredWorkspaceCommand ∧ workspaceUnsupported.Enabled ignoredWorkspaceCommand :=
  ⟨runHistory_reachable movingBetweenGroupsPublishesSingleMembership.1
    (moves := [.event (.workspaceLeave 5 6), .event (.workspaceRemoved 6)]) rfl,
    (workspaceInert.test_reflects _).mp rfl, (workspaceUnsupported.test_reflects _).mp rfl⟩

theorem privateRulesFrame {id : Id} (h : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Protocol.scopedRules_frame _ h

#print axioms publishedValid
#print axioms publishedSingleGroup
#print axioms publishedCoordinatesCompatible
#print axioms donePublishesSnapshot
#print axioms publishFramesOtherManager
#print axioms eventsStageBeforeDone
#print axioms batchMovesAsOne
#print axioms queuedCommandFramesPublishedAndCommitted
#print axioms groupIgnoreAgree
#print axioms workspaceIgnoreAgree
#print axioms queuedCommandExcludesIgnore
#print axioms stageWorkspaceMethodsExclusive
#print axioms stopExcludesCommit
#print axioms finishedRetiresManager
#print axioms groupRemovedKeepsDestructor
#print axioms workspaceRemovedKeepsDestructor
#print axioms arrivalStartsUnassigned
#print axioms announcedWorkspaceIsLive
#print axioms distinctGroupMoveCommutes
#print axioms runHistory_reachable
#print axioms exampleReachable
#print axioms transientMultipleMembershipReachable
#print axioms movingBetweenGroupsPublishesSingleMembership
#print axioms groupIgnoreOverlapReachable
#print axioms workspaceIgnoreOverlapReachable
#print axioms privateRulesFrame

end Wayland.Workspace
