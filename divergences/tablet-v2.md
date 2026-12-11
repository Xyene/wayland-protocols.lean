# Tablet v2 replay triage

The tablet-only checker replayed 569 tablet-related corpus programs and
eight targeted archival programs. Across their connection streams it
reported 563 consistent and 1,989 inconclusive prefixes, with zero
divergences and zero tool failures. The inconclusive streams most often
lost a stderr prefix or reached a request outside this standalone projection.
The targeted smoke controls cover manager and seat resource lifecycle.
[Replay table](../runs/phase3-tablet-worker/replay.tsv) · [Proof audit](../runs/phase3-tablet-worker/invariants-build.log)

| Confirmed clause | Distinct programs |
| --- | ---: |
| `zwp_tablet_manager_v2.bind` | 11 |
| `zwp_tablet_manager_v2.get_tablet_seat.create` | 7 |
| `zwp_tablet_manager_v2.destroy.retire` | 4 |
| `zwp_tablet_seat_v2.destroy.retire` | 4 |

These are four of 25 request and shared-surface clause IDs. Through
`get_tablet_seat`, the controls exercise creating a child and using it
after destroying the manager or releasing the core seat binding. The
v1 global was advertised. The version 2 bus-type and dial events are in
the generated wire declarations and version-checked in the adapter.
[Manager control](../runs/tablet-v2/current/targeted/tablet-v2/bind-teardown/repro.log) · [Core-seat control](../runs/tablet-v2/current/targeted/tablet-v2/core-seat-release/repro.log) · [Wire metadata](../model/Wayland/Wire/TabletV2.lean)

The 4,357 corpus archives and eight targeted archives supplied zero
`tablet_added`, `tool_added` or `pad_added` deliveries in captured stderr.
The cursor reuse and stale-serial probes skipped the event-derived
requests. The pad frame probe skipped its unresolved device operations,
and the input control logged two failed tablet operations. Those runs
establish an evidence boundary for the device, tool, pad, group and axis
clauses, including the tool role error.
[Cursor reuse result](../runs/tablet-v2/current/targeted/tablet-v2/cursor-per-tool/result.json) · [Stale serial result](../runs/tablet-v2/current/targeted/tablet-v2/cursor-stale/result.json) · [Pad result](../runs/tablet-v2/current/targeted/tablet-v2/pad-frames/result.json) · [Input control result](../runs/tablet-v2/current/targeted/tablet-v2/headless-input-control/result.json)

The JSON catalog records four protocol gaps. Cursor role activation,
serial ordering, and cursor sharing have checked model witnesses. The
version 2 cleanup question follows from the XML's removal list. There
are zero attributed compositor deviations in the available recordings.
[Gap and overlap details](../gaps/tablet-v2.md) · [Finding catalog](tablet-v2.json)
