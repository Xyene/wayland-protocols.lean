# Workspace protocol scope and overlap audit

[ext-workspace-v1.xml](../../../protocols/wayland-protocols/staging/ext-workspace/ext-workspace-v1.xml)
defines one manager, group handles, and workspace handles. The model tracks
shared object incarnations and per-manager staging. A successful request
queues an intent. A manager commit moves its whole queue into one batch.
Server events update a separate pending view, and `done` publishes its
validated snapshot. The XML makes the actual result of create, activate,
deactivate, assign, and remove optional. Replay checks announcement,
lifetime and publication independently of whether an intent caused an
observed change.

## Open rules and evidence

| Case | XML and evidence | Replay treatment |
| --- | --- | --- |
| Commands sent on a child after its manager finishes | `stop` forbids further manager requests and `finished` destroys that manager. `commit` names no destination for a pending child command when its manager has gone. In [04340](../programs-all/04340.wlfz:34), the original manager finishes and an activation is sent via an existing handle. A later roundtrip succeeds. | A live child can still be destroyed. A live child command that would require a missing manager reaches `workspace.commandDestination`. |
| Output membership when a group is removed | The `removed` event explicitly requires workspace leaves. `output_leave` describes individual output removal and gives no order relative to group removal. In [01283](../programs-all/01283.wlfz:38), the client released the previously announced output proxy before the groups were removed. The archive cannot distinguish the live-proxy interpretations. | The group retires from the pending view and the next `done` drops its memberships. |
| Workspace move notification order | `workspace_enter` grants single membership at any point in time. The `done` event publishes the series atomically. The XML gives no enter-versus-leave delivery order for workspace reassignment. | Track staged leaves and enters independently and require single membership at publication. |
| Manager association for cross-binding requests | A child is announced by one manager. `assign` accepts a workspace group object and the XML does not specify a binding relationship for that argument or whether another manager can commit an existing child's commands. | The origin manager owns the queue. A target group may come from another binding if it is live. The model predicts no assignment effect. |
| Pending request lifetime | The XML gives no explicit treatment of commands staged before child destruction or manager stop. It also gives no deadline for `finished`. | Local child destruction does not cancel a command already staged. Finishing retires the manager and its pending commands. The required notice introduces no roundtrip deadline. |

The observation contract preserves coordinate dimensions from array byte
counts, and exact values are available in the typed model. Thus equal
dimensionality can be checked using recorded arrays, while duplicate
coordinates need the exact contents. Truncated ID strings count as a
reported ID without a value for uniqueness comparison. State and
capability bitmasks are recorded directly. A capability mask before a
request is the observed mask. The model uses it to classify the request
without inferring any compositor side effect.

## Overlap audit

- Manager `commit` and `stop` each exclude their after-stop error guard.
  They are distinguished by the request tag. The shared receiver phase
  handles object retirement. `stopExcludesCommit` proves the guard
  partition, and [03481](../programs-all/03481.wlfz:10) confirms
  `wl_display.invalid_object` for a pipelined commit after stop.
- Workspace staging clauses have distinct intent constructors.
  `queuedCommandExcludesIgnore` separates all staging from both ignore
  branches, and `stageWorkspaceMethodsExclusive` proves the method
  partition. The supported group method has its own receiver and intent.
- A removed child can also lack a capability. Both ignore clauses then
  agree on the unchanged world and both IDs are retained. The concrete
  Lean traces `groupIgnoreOverlapReachable` and
  `workspaceIgnoreOverlapReachable` reach those pairs.
- Event clauses dispatch on distinct event names. The membership updates
  from a leave and an enter on different groups commute, proved in
  `distinctGroupMoveCommutes`. `transientMultipleMembershipReachable`
  proves that an enter for another group before the previous leave can
  stage both memberships while keeping the prior published state.
  `movingBetweenGroupsPublishesSingleMembership` establishes publication
  after the matching leave. A `done` between these two effects fails the
  snapshot guard. Neither delivery order has declared precedence.
- A `removed` event and its later destroy have different phases and
  compatible lifetime effects. `groupRemovedKeepsDestructor` and
  `workspaceRemovedKeepsDestructor` prove the client can finish either
  resource's lifetime.

The 26 audited theorems include `publishedSingleGroup`,
`publishedCoordinatesCompatible`, `batchMovesAsOne`, and
`announcedWorkspaceIsLive`. The axiom log under
`runs/phase3-workspace-worker/proofs.log` lists only `propext`,
`Classical.choice`, and `Quot.sound`. See the replay report for
unreached clauses.

## Additional headless evidence

The output-removal control keeps its old `wl_output` proxy live
while the compositor sends workspace leave, workspace removal,
group removal and registry global removal. The client receives no
separate output leave for the retiring group.
[Program](../generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz) ·
[Recording](../runs/phase4/workspace/generated/workspace/ext_workspace_group_handle_v1.output_leave.remove/repro.log)

A workspace assignment names a group for a different headless output
through a second manager binding. The compositor reports the actual
move after the workspace's origin manager commits. The target
binding's earlier commit completes without membership changes.
Both views publish leave followed by enter for the moving workspace.
[Program](../generated/workspace/gap-cross-binding-commit.wlfz) ·
[Recording](../runs/phase4/workspace/generated/workspace/gap-cross-binding-commit/repro.log)

A staged create survives local destruction of its group handle and
is applied by the later manager commit. A removed workspace without
the deactivate capability also exercises both ignore guards in a
single request. Replay attributes both clauses to the same confirmed
operation.
[Pending create](../generated/workspace/gap-pending-before-manager-stop.wlfz) ·
[Ignore overlap](../generated/workspace/overlap-workspace-removed-unsupported.wlfz) ·
[Replay](../runs/phase4/workspace/replay.tsv)

Stopping the origin manager with a pending create leaves the other
binding's next commit without an announcement. A create staged on that
other binding is published after its own commit. The sequence checks
the completion of both commits from a live observer.
[Program](../generated/workspace/gap-uncommitted-create-after-stop.wlfz) ·
[Recording](../runs/phase4/workspace/generated/workspace/gap-uncommitted-create-after-stop/repro.log)
