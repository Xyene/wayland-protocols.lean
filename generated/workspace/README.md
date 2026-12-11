# Workspace conformance controls

Ten headless programs completed with `compositor ok`, without client
skips, failed control commands or protocol errors. The combined checker
gave nine consistent verdicts and one inconclusive verdict at
`workspace.commandDestination`. Full clause coverage rises from 23 of
31 to 25 of 31 through the group destructor and removed-group ignore
clauses. [Recordings](../../runs/phase4/workspace/record.tsv) ·
[Replay](../../runs/phase4/workspace/replay.tsv)

| Program | Recorded evidence |
| --- | --- |
| [Group destructor](ext_workspace_group_handle_v1.destroy.retire.wlfz) | The client destroys an announced group at op 6. The checker confirms processing through the op 8 sync. |
| [Removed-group request](ext_workspace_group_handle_v1.removed.ignore.wlfz) | Disabling the first output removes the original group at op 12. The client queues `create_workspace` on that handle at op 13 and commits. The checker credits the ignore clause at the op 15 sync. |
| [Output membership on group removal](ext_workspace_group_handle_v1.output_leave.remove.wlfz) | The old group announces the live output proxy and later sends its workspace leave and group removal at op 12. The registry global is withdrawn in the same sync. No output-leave event is recorded before group removal, and the client releases the output proxy later at op 18. |
| [Workspace move publication](gap-workspace-move-order.wlfz) | Moving the workspace to the second headless output sends leave from its old group and enter into the new group, then publishes the changes with `done` at op 13. |
| [Cross-binding assignment](gap-cross-binding-commit.wlfz) | An assignment names a group representing the second output through a different manager binding. That manager's commit completes through op 18 with no membership events. The origin manager's commit then produces the move, with leave preceding enter in both views at op 20. Each view publishes its changes with `done`. |
| [Pending commands and lifetime](gap-pending-before-manager-stop.wlfz) | The group handle is destroyed after a staged create. The subsequent commit still creates `phase4-pending` and publishes it at op 9. A later activation request stages on that new handle before manager stop. The manager delivers `finished` at op 14 and the client destroys both handles. |
| [Pending create after manager stop](gap-uncommitted-create-after-stop.wlfz) | The origin manager finishes at op 12. The other manager's commit completes through op 14 without a workspace announcement. Its own staged create produces a workspace announcement and `done` at op 17. |
| [Child after manager finish](gap-child-after-manager-finished.wlfz) | The manager delivers `finished` at op 6. The client sends `activate` on the surviving workspace at op 7 and completes op 8 without error. The model stops at the existing open commit-destination rule. |
| [Unsupported workspace actions](unsupported-workspace-actions.wlfz) | The workspace advertises mask 9, which includes activate and assign. Deactivate and remove each complete through a separate commit and sync, with the checker crediting the unsupported-request ignore clause. |
| [Removed and unsupported overlap](overlap-workspace-removed-unsupported.wlfz) | A workspace with mask 9 is removed during the op 12 sync. A later deactivate at op 13 reaches both the removed-workspace and unsupported-request ignore clauses. They agree through the op 15 sync. |

[Workspace XML](../../../../protocols/wayland-protocols/staging/ext-workspace/ext-workspace-v1.xml) ·
[Model overlap audit](../../gaps/workspace.md) ·
[Recorded gap index](../../divergences/workspace.md)

## Remaining clauses

| ID | Boundary |
| --- | --- |
| `ext_workspace_group_handle_v1.capabilities.ignore_unsupported` | Every observed group advertised mask 1, which allows its only staged command, create. The removed-plus-unsupported group overlap requires a group with this bit absent. The typed witness is retained in the Phase 3 audit. |
| `ext_workspace_group_handle_v1.output_leave.remove` | Output withdrawal also retires its group in this configuration, with no separately delivered `output_leave`. The protocol has no client request to reassign an output between existing groups. |
| `ext_workspace_handle_v1.coordinates.replace` | No observed numbered or named workspace advertised optional coordinates. |
| `ext_workspace_handle_v1.id.assign_once` | No observed workspace advertised an optional stable ID. |
| `ext_workspace_handle_v1.deactivate.stage`, `ext_workspace_handle_v1.remove.stage` | All observed workspace capability masks were 9. The recorded deactivation and removal requests therefore reach the ignore transition. |

The recordings add evidence for existing workspace gaps and report no
divergent verdicts. Run `python3 -I generated/workspace/check-model.py`
from the Lean job root after building `replay` to exercise all six
remaining clauses with synthetic observations. The check also covers
enter-before-leave publication and both ignore guards at the same
removed-group request. These observations check the composed model.
The coverage reporter uses the separate headless recordings.
