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
