# Core named-gap programs

The run is in `runs/phase4/core/s4g/` ([replay](../../runs/phase4/core/s4g/replay.tsv)).

| Gap | Program | Replay | What sway did |
| --- | --- | --- | --- |
| `core.roleReserved` | [gap-role-reserved](gap-role-reserved.wlfz) | inconclusive, op 13 | `get_subsurface` on a role-less surface that has an `xdg_surface` got `wl_subcompositor` error 0 (`bad_surface`): “already has role xdg_surface”. |

[control-invalid-size-roleless](control-invalid-size-roleless.wlfz) commits a 3×3 buffer at
scale 2 on a role-less surface. sway sends no `invalid_size`, so the replay is divergent.
That is the deviation `viewporter/indivisible-buffer-no-invalid-size`.

## Named gaps without programs

- `core.incompatibleRole`: an unreachable backstop. Every role-giving accept already
  rejects a conflicting role before `checkDecision` sees it: Subsurface
  `childRoleClause`, LayerShell `roleConflicts` and XdgShell `popupRoleMismatch` /
  `toplevelRoleMismatch`. The others are Seat cursor and DataDevice drag icon (both
  `roleConflicts`), TextInput and SessionLock (`roles … isSome`) and Core `foreignRole`.
  `acceptedDecision_guards` states the invariant.
