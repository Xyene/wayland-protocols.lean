# Foreign-toplevel conformance (phase 4, session 4)

[Record](../../runs/phase4/foreign-toplevel/s4/record.tsv) ·
[Replay](../../runs/phase4/foreign-toplevel/s4/replay.tsv) ·
[Triage](../../divergences/foreign-toplevel.md#phase-4-session-4-programs)

| Program | Target op | Outcome |
| --- | ---: | --- |
| [ext list stop.repeated](ext_foreign_toplevel_list_v1.stop.repeated.wlfz) | 4 | gap-inconclusive `foreignToplevel.stopRepeated`; two `finished` events |
| [wlr manager stop.repeated](zwlr_foreign_toplevel_manager_v1.stop.repeated.wlfz) | 4 | gap-inconclusive `foreignToplevel.stopRepeated`; `wl_display.invalid_object` on the manager, with no `finished` dispatched |
| [wlr handle set_rectangle.unspecified_dimensions](zwlr_foreign_toplevel_handle_v1.set_rectangle.unspecified_dimensions.wlfz) | 37 | gap-inconclusive `foreignToplevel.invalidRectangleDefinition`; width 0, height 24 accepted |

All three clauses are XML-open gaps in the model, so gap-inconclusive at
the target is the expected outcome.

### Remaining clauses

None of the assigned clauses remain.

## Named gaps without programs

- `rectangleOverlap`: unreachable overlap: `rectangleSet` (w>0 and h>0), `rectangleClear` (w=h=0) and `rectangleUnspecified` (neither) partition every rectangle.

