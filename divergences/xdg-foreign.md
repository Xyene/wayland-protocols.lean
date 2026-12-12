# XDG foreign replay triage

The isolated XDG Shell and XDG foreign replay processed 919 archived
programs in 21.85 seconds with zero tool failures. It produced 928
consistent, 2,966 inconclusive and 14 divergent connection prefixes.
All 14 divergences localize to separately scoped `xdg_wm_base` error
records. Fourteen of 30 XDG foreign clause IDs have full recorded
evidence. [Replay](../runs/phase3-xdg-foreign-worker/replay.tsv) · [Divergence localization](../runs/phase3-xdg-foreign-worker/localized.tsv) · [Axiom audit](../runs/phase3-xdg-foreign-worker/validation.log)

## Undefined v1 error code

Program 02990 executes 13 operations before its connection terminates.
It constructs a bare `wl_surface` and requests v1 export at operation
10. The roundtrip at operation 12 reports `4294967295` on
`zxdg_exporter_v1#4`, with the message “surface must be an xdg_toplevel.”
The v1 interface defines no error enum. The core contract says the code
is defined by the reporting object’s interface, and its global error
enumeration does not include this value. The replay remains
inconclusive at the open v1 response. The error identity in the archived
record establishes the core deviation independently. The archive also
records the same undefined value on v1 importer references in programs
01171 and 02243. [Small corpus program](../programs-all/02990.wlfz) · [Recording](../runs/pilot/programs-all/02990/repro.log) · [Core error XML](../../../protocols/wayland/wayland.xml#L71)

## Recorded controls and interpretation gaps

- V2 export of an XDG base before its role constructor raises
  `zxdg_exporter_v2.invalid_surface`, code 0. A v2 parent request with
  an invalid child also raises the declared code 0 on the imported
  reference. [Export control](../runs/pilot/programs-all/01276/repro.log) · [Parent control](../runs/pilot/programs-all/01333/repro.log)
- V2 re-export after retiring the toplevel resource raises the same
  export error. This leaves the meaning of the permanent role in the
  phrase “xdg_toplevel equivalent” open. [Recording](../runs/pilot/programs-all/01544/repro.log) · [XML](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml#L80)
- An already invalidated reference accepts a later parent request
  through a same-client roundtrip. The XML explains invalidation and
  leaves the later request disposition open. [Recording](../runs/pilot/programs/0018/repro.log) · [XML](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml#L190)

The [gap and overlap audit](../gaps/xdg-foreign.md) covers the two
reachable combinations of parent faults and the cycle reporting
boundary.

## Phase 4 replay

All nine controls returned `compositor ok` in 6.06 s. The final replay
took 0.28 s and returned ten consistent connections and one
inconclusive connection. The composed model search supplied five
destructor programs. Recorded handles and invalidation events support
the v1 `set_parent_of.assign` case. These tests add full evidence for
six clause IDs, taking coverage from 14 to 20 of 30. [Record summary](../runs/phase4/xdg-foreign/final-record.tsv) · [Replay](../runs/phase4/xdg-foreign/replay.tsv) · [Lifetime controls](../gaps/xdg-foreign.md#phase-4-lifetime-controls)

The follow-up v1 control creates a core surface and its XDG base, then
exports the surface at op 6. The roundtrip at op 7 receives the same
undefined fatal code on the live exporter as the archived bare-surface
control. The older XDG Shell desktop-window interface and the current
role-neutral base both use the term `xdg_surface`. Before the model
change this control diverged because replay assumed the current-base
reading. Replay now admits that reading and flags the historical
terminology as open when the export is rejected. A synthetic success
trace checks the exported handle and explicit teardown under the
current-base reading. This fixture supplies model evidence. [Control](../generated/xdg-foreign/control-v1-export-xdg-base.wlfz) · [Recording](../runs/phase4/xdg-foreign/generated/xdg-foreign/control-v1-export-xdg-base/repro.log) · [Expected trace](../runs/phase4/xdg-foreign/v1-export-base-expected.jsonl) · [Expected replay](../runs/phase4/xdg-foreign/v1-export-base-expected.tsv) · [Axiom audit](../runs/phase4/xdg-foreign/phase4-axioms.log)

The repeated v2 export and import control completes all 36 operations.
Both connections replay consistently. One export's destructor invalidates
the two imports of its handle together. The other import remains live
until its own export is destroyed. [Control](../generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) · [Recording](../runs/phase4/xdg-foreign/generated/xdg-foreign/control-v2-repeat-export-and-import/repro.log)

## Phase 4 clause programs (s4)

Ten clause-named single-connection programs completed every operation
with no skipped or degraded operation. Each replay stops inconclusive at
the target operation on the model gap named below.
[Replay](../runs/phase4/xdg-foreign/s4/replay.tsv)

- `xdg-foreign/v1-undefined-error-code` and
  `xdg-foreign/v1-invalid-surface-disposition` gain the v1 export of a
  bare `wl_surface` ([program](../generated/xdg-foreign/zxdg_exporter_v1.export.invalid_surface.wlfz))
  and the v1 `set_parent_of` on a bare `wl_surface` ([program](../generated/xdg-foreign/zxdg_imported_v1.set_parent_of.invalid_surface.wlfz)).
  Both report code `4294967295` (“surface must be an xdg_toplevel”) on the
  receiving v1 object. Gaps `v1ExportErrorUnspecified` and
  `v1ParentErrorUnspecified`.
- `xdg-foreign/retired-role-equivalence` gains four programs in which the
  surface's `xdg_toplevel` is destroyed while its base stays alive. The v1
  export ([program](../generated/xdg-foreign/zxdg_exporter_v1.export.retired_role.wlfz))
  and the v1 parent request ([program](../generated/xdg-foreign/zxdg_imported_v1.set_parent_of.retired_role.wlfz))
  report `4294967295`, so they also go under `v1-undefined-error-code`. The v2 export
  ([program](../generated/xdg-foreign/zxdg_exporter_v2.export_toplevel.retired_role.wlfz))
  and the v2 parent request ([program](../generated/xdg-foreign/zxdg_imported_v2.set_parent_of.retired_role.wlfz))
  report `invalid_surface` (0). Gaps `retiredExportRole` and
  `retiredChildRole`.
- `xdg-foreign/parent-after-destroyed` gains
  [v1](../generated/xdg-foreign/zxdg_imported_v1.set_parent_of.unavailable.wlfz) and
  [v2](../generated/xdg-foreign/zxdg_imported_v2.set_parent_of.unavailable.wlfz)
  programs. The same-client export is revoked at operation 15, and
  `destroyed` arrives at the roundtrip at operation 16. `set_parent_of` at
  operation 17 is accepted silently through teardown. Gap
  `parentAfterInvalidation`.
- `xdg-foreign/parent-cycle-error-attribution` gains
  [v1](../generated/xdg-foreign/zxdg_imported_v1.set_parent_of.cycle.wlfz) and
  [v2](../generated/xdg-foreign/zxdg_imported_v2.set_parent_of.cycle.wlfz)
  programs. Toplevel a becomes the imported parent of b, then b's import
  is set as the parent of a at operation 18. No error is raised and
  teardown completes. Gap `cyclicParent`.
