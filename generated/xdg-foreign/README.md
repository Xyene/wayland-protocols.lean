# XDG foreign clause programs

Ten single-connection programs target the XML-open `set_parent_of` and
export branches. Each recording completed every operation with
`compositor ok`, and each program that ends in a fatal error stops at the
roundtrip that observes it. Every replay stops inconclusive at the target
operation on the model gap documented in [gaps](../../gaps/xdg-foreign.md#invalid-surfaces-and-retired-roles).
That is the expected outcome for these clauses. Their gaps have no
mandatory error, so the coverage counts stay 0.
[Programs](../../runs/phase4/xdg-foreign/s4/programs.txt) · [Record](../../runs/phase4/xdg-foreign/s4/record.tsv) · [Replay](../../runs/phase4/xdg-foreign/s4/replay.tsv) · [Triage](../../divergences/xdg-foreign.md#phase-4-clause-programs-s4)

| Program | Target op | Observed | Replay gap | Triage |
| --- | ---: | --- | --- | --- |
| [zxdg_exporter_v1.export.invalid_surface](zxdg_exporter_v1.export.invalid_surface.wlfz) | 4 | bare `wl_surface`: code `4294967295` on the exporter | `v1ExportErrorUnspecified` | `v1-undefined-error-code`, `v1-invalid-surface-disposition` |
| [zxdg_exporter_v1.export.retired_role](zxdg_exporter_v1.export.retired_role.wlfz) | 10 | toplevel destroyed, base alive: code `4294967295` | `retiredExportRole` | `retired-role-equivalence`, `v1-undefined-error-code` |
| [zxdg_exporter_v2.export_toplevel.retired_role](zxdg_exporter_v2.export_toplevel.retired_role.wlfz) | 10 | `zxdg_exporter_v2:0` (invalid_surface) | `retiredExportRole` | `retired-role-equivalence` |
| [zxdg_imported_v1.set_parent_of.invalid_surface](zxdg_imported_v1.set_parent_of.invalid_surface.wlfz) | 12 | bare child `wl_surface`: code `4294967295` on the import | `v1ParentErrorUnspecified` | `v1-undefined-error-code`, `v1-invalid-surface-disposition` |
| [zxdg_imported_v1.set_parent_of.retired_role](zxdg_imported_v1.set_parent_of.retired_role.wlfz) | 17 | child toplevel destroyed: code `4294967295` | `retiredChildRole` | `retired-role-equivalence`, `v1-undefined-error-code` |
| [zxdg_imported_v2.set_parent_of.retired_role](zxdg_imported_v2.set_parent_of.retired_role.wlfz) | 17 | `zxdg_imported_v2:0` (invalid_surface) | `retiredChildRole` | `retired-role-equivalence` |
| [zxdg_imported_v1.set_parent_of.unavailable](zxdg_imported_v1.set_parent_of.unavailable.wlfz) | 17 | `destroyed` after export revocation, then silent acceptance and a clean teardown | `parentAfterInvalidation` | `parent-after-destroyed` |
| [zxdg_imported_v2.set_parent_of.unavailable](zxdg_imported_v2.set_parent_of.unavailable.wlfz) | 17 | same as v1 | `parentAfterInvalidation` | `parent-after-destroyed` |
| [zxdg_imported_v1.set_parent_of.cycle](zxdg_imported_v1.set_parent_of.cycle.wlfz) | 18 | a→b then b→a: silent acceptance, clean teardown | `cyclicParent` | `parent-cycle-error-attribution` |
| [zxdg_imported_v2.set_parent_of.cycle](zxdg_imported_v2.set_parent_of.cycle.wlfz) | 18 | same as v1 | `cyclicParent` | `parent-cycle-error-attribution` |

All triage keys are prefixed `xdg-foreign/`. The undefined v1 code is the
existing core deviation `xdg-foreign/v1-undefined-error-code`. The replay
does not diverge on it, because the v1 response is an open model gap.

## Remaining clauses

All ten target clauses are reached and end in a gap-inconclusive verdict
at the target operation. A `COVERED` row would need the XML to name a
disposition for these requests: an error code in v1, toplevel equivalence
after role-object destruction, a response after `destroyed`, and cycle
handling. The coordinator owns that model change.
