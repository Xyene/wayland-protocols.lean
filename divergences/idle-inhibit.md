# Idle inhibition divergence triage

Two specification gaps and zero confirmed idle-inhibition deviations or remaining model bugs. The gaps concern the visibility threshold and when an inhibitor created on a hidden surface counts as established. [Gap and overlap audit](../gaps/idle-inhibit.md) · [Machine-readable findings](idle-inhibit.json)

The native XDG/Seat baseline and the same slice with idle inhibition each replayed 319 matching corpus recordings and 189 recorded targeted controls. No targeted program directly requested idle inhibition. The suite separately reported two unrecorded and two abnormal controls. The idle-inhibition slice took 12.69 seconds and the baseline took 20.50 seconds with zero tool failures in both. Three of eight clauses had coverage. [Replay](../runs/phase3-idle-inhibit-worker/replay.tsv) · [Baseline](../runs/phase3-idle-inhibit-worker/baseline.tsv) · [Timing](../runs/phase3-idle-inhibit-worker/time.log)

| Verdict | XDG and Seat | With idle inhibition |
| --- | ---: | ---: |
| Consistent | 396 | 400 |
| Inconclusive | 1,101 | 1,096 |
| Divergence | 7 | 8 |

The four newly consistent `c0` prefixes are `00263`, `00411`, `00636`, and `01584` in `programs-all`. The eighth divergent verdict moved from an unsupported inhibitor constructor at op 30 to the existing XDG duplicate-toplevel error in `01737`. A previously constructed `xdg_surface` receives a second `get_toplevel` at op 79. The archived error is `xdg_wm_base:0` at op 91. The relevant XDG finding is `xdg-shell/duplicate-role-error`, whose stand-alone control is `targeted/double-role.wlfz`. [Program](../programs-all/01737.wlfz#L80) · [Recording](../runs/pilot/programs-all/01737/repro.log) · [XDG triage](xdg-shell.md#d2-already-constructed-surface-reports-a-role-mismatch)

All 18 exported proofs compiled with axiom sets consisting of `propext`, `Classical.choice`, and `Quot.sound`. The generated declarations match the archived XML. [Axiom audit](../runs/phase3-idle-inhibit-worker/build.log) · [Wire types](../model/Wayland/Wire/IdleInhibit.lean)
