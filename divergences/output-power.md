# Output power management triage

The scoped native checker replayed 337 archived programs in 8.79 seconds with zero tool failures. It reported 365 consistent and 1,113 inconclusive connection prefixes, with zero divergences. Ten of twelve clause IDs reached archived evidence. This slice tracks output power and shared output metadata. Many unrelated requests in a mixed-protocol connection are outside its scope.

| Finding | Class | Archived evidence |
| --- | --- | --- |
| Same-client duplicate control | Gap | [00839](../programs-all/00839.wlfz), operations 4–7 and 8–13. The first control gets `mode(1)`, while two more controls for the same output are refused. The failure description names another client as an exclusivity case and lists nonexhaustive reasons. |
| Invalid enum after failure | Gap | [00839](../programs-all/00839.wlfz), operations 10, 12 and 13. The control has already delivered `failed`, requests with out-of-range values produce no fatal error, and the roundtrip completes. The XML does not specify the disposition or precedence after failed control. |
| Repeated mode notices | Gap | [01097](../programs-all/01097.wlfz), operations 34–45. Repeated `on` and `off` requests are followed by repeated reported values. The recording cannot establish that each report had no intervening compositor-selected change. |
| Removal and failed notice order | Gap | [03355](../programs-all/03355.wlfz), operations 2–20. A roundtrip delivers an output removal followed by failures for two associated controls. A third control fails after the receipt of removal. The XML supplies no order or deadline against the shared registry notification. |

The checker matches a live control's `invalid_mode` error in [03345](../programs-all/03345.wlfz). The raw slice contains ten such errors. The other nine lack a retained full attributed explanation in this slice. Positive examples are `mode` initialization in [0073](../programs/0073.wlfz) and a control destructor in [00757](../programs-all/00757.wlfz). A covered nondeterministic effect means at least one retained explanation used that branch. It does not establish the hidden reason for `failed` or whether a successful command actually changed the hardware mode.

Four protocol gaps, zero confirmed compositor deviations and zero remaining identified model bugs. See [clause and overlap audit](../gaps/output-power.md), [coverage replay](../runs/phase3-output-power-worker/final-replay.tsv), and [axiom audit](../runs/phase3-output-power-worker/final-build.log).

## Generated controls

Six controls ran with `compositor ok`, no skipped operations and no protocol errors. All six connections replay consistently. A manager-only destructor fixture reaches the formerly uncovered retirement clause. A stronger lifecycle control destroys a manager that has a live child and receives `mode(0)` and `mode(1)` on that child after retirement. The removal control confirms registry removal at op 6, submits `set_mode(1)` at op 7 and receives `failed` at op 9 after physical unplug. Replay credits `set_mode.output_disappeared` through that barrier. Coverage rises from 10/12 to 12/12 XML-backed clauses. [Manager retirement](../generated/output-power/zwlr_output_power_manager_v1.destroy.keeps_controls.wlfz) · [Surviving control](../generated/output-power/control-survives-manager.wlfz) · [Disappeared output](../generated/output-power/zwlr_output_power_v1.set_mode.output_disappeared.wlfz) · [Combined replay](../runs/phase4/output-power/replay.tsv)

The new records extend the duplicate, repeated-mode and removal-order gaps. A same-client duplicate fails through a second proxy to the same output. Repeated ordinary power commands produce additional identical notices. Direct unplug delivers `failed` before registry removal. The earlier invalid-enum-after-failure finding retains its archived evidence. No generated replay diverges. [Gap controls and recordings](../gaps/output-power.md#gaps)

The composed generator verified each target and cleanup in its finite
recorded setup domain. [Generator inputs](../runs/phase4/output-power/generator-inputs.jsonl) · [Verified targets](../runs/phase4/output-power/generator-results.jsonl)
