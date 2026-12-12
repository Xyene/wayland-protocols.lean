# Core and XDG output conformance

Seven headless programs completed with `compositor ok`. Six replayed
consistently, and one reached the named open disposition on construction
after global removal. Full evidence rose from 17/20 to 19/20.

| Clause with new full evidence | Program | Confirming operation |
| --- | --- | ---: |
| `zxdg_output_manager_v1.destroy.retire` | [Manager destructor](zxdg_output_manager_v1.destroy.retire.wlfz) | 4 |
| `zxdg_output_v1.wl_output_done.publish` | [Initial v3 batch](zxdg_output_v1.wl_output_done.publish.wlfz) | 5 |

The remaining clause, `zxdg_output_v1.done.accept_deprecated`, covers an
optional destination-side legacy event on a version-3 child. The
`zxdg_output_v1.done` XML description says compositors are not required
to send that event in v3 and requires core `wl_output.done`. The
tested compositor consistently uses core `done` at v3 and the
legacy event at v2. The model accepts an optional legacy event in a
synthetic v3 batch with a subsequent core `done`; that is model evidence
only. The two proofs in the local model check reach their target clause
and explicitly retire the manager, source and child.
[XML](../../../../protocols/wayland-protocols/unstable/xdg-output/xdg-output-unstable-v1.xml#L150) ·
[Lean model check](ModelCheck.lean) ·
[Axiom audit](../../runs/phase4/output/proof.log)

Three standalone gap cases exercise version-3 logical output with a
version-1 source, property updates on a child after the source is released,
and a constructor with a retained binding after output removal.
[Gap findings](../../divergences/output.md#phase-4-headless-controls) ·
[Recorded summaries](../../runs/phase4/output/record.tsv) ·
[Combined replay](../../runs/phase4/output/replay.tsv)


## Named gap programs (s4g)

Recordings and replay: `runs/phase4/output/s4g/`.

| Program | Gap | Target op | Compositor behaviour |
| --- | --- | --- | --- |
| [gap-unknown-bind-version.wlfz](gap-unknown-bind-version.wlfz) | `output.unknownBindVersion` | 1 | `bind!` of `wl_output` at version 5 (advertised 4). `wl_registry` error 0, "invalid version for global wl_output (55): expected at most 4, got 5" (libwayland). |
