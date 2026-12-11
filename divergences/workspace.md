# Workspace archived replay

The standalone workspace adapter replayed 576 matching inputs from
`programs/` and `programs-all/`. There were no matching targeted
programs. The 11.34 s run reported 580 consistent prefixes, 2,004
inconclusive prefixes, and zero divergences or tool failures. It reached 23 of 31
XML-backed clauses. The isolated adapter leaves unrelated protocol
requests to the ordinary replay coverage boundary.

| Finding | Class | Evidence |
| --- | --- | --- |
| Child command after the origin manager finishes | Gap | Five prefixes stop at `workspace.commandDestination`. In [04340](../programs-all/04340.wlfz:29), `finished` arrives at op 28, the client sends `activate` at op 32, and the roundtrip at op 37 succeeds. In [01516](../programs-all/01516.wlfz:36) the surviving child is a group receiving `create_workspace` at op 34. See the corresponding `runs/pilot/programs-all/<name>/repro.log` files. |
| Commit after manager stop | Compliant control | [03481](../programs-all/03481.wlfz:10) sends stop at op 7 and commit at op 9 without an intervening sync on that connection. The op 10 roundtrip reports `wl_display#1` code 0. Replay attributes the error to `ext_workspace_manager_v1.stop.invalid_object`. |
| Initial publication | Compliant control | [04338](../programs-all/04338.wlfz:6) receives announced group and workspace objects, capabilities, workspace name and state, a workspace enter, and manager `done` at the initial roundtrip. |

The remaining eight clause IDs have no recorded evidence in this slice.

- `ext_workspace_group_handle_v1.capabilities.ignore_unsupported`
- `ext_workspace_group_handle_v1.destroy.retire`
- `ext_workspace_group_handle_v1.output_leave.remove`
- `ext_workspace_group_handle_v1.removed.ignore`
- `ext_workspace_handle_v1.coordinates.replace`
- `ext_workspace_handle_v1.deactivate.stage`
- `ext_workspace_handle_v1.id.assign_once`
- `ext_workspace_handle_v1.remove.stage`

The [gap audit](../gaps/workspace.md) explains the scope of the observed
atomic batches. The full clause and verdict rows are saved at
`runs/phase3-workspace-worker/replay-final.tsv`.

## Additional workspace controls

The child-after-finished gap has a 13-operation control. The
server delivers `finished` at op 6, and the surviving workspace's
`activate` request at op 7 completes through the next sync.
The model records `workspace.commandDestination` at op 7.
The corresponding XML sentence is “The compositor must process a
series of requests preceding a commit request atomically.” The
completed manager provides no route for such a commit.
[Program](../generated/workspace/gap-child-after-manager-finished.wlfz) ·
[Recording](../runs/phase4/workspace/generated/workspace/gap-child-after-manager-finished/repro.log) ·
[XML](../../../protocols/wayland-protocols/staging/ext-workspace/ext-workspace-v1.xml#L77)

The other nine controls replay consistently. They include a
two-manager assignment that moves a workspace following the
originating commit, a confirmed group destructor, and an isolated
commit after another manager stopped with pending work.
[Suite audit](../generated/workspace/README.md) ·
[Combined replay](../runs/phase4/workspace/replay.tsv)
