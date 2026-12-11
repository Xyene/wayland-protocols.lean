# Gamma control replay triage

The gamma-control slice replayed 881 matching archived programs in 24.23 s. The 4,222 connection verdicts were 874 consistent and 3,348 inconclusive, with zero divergences and zero execution failures. Across 27 programs, the checker reached 8 of 11 clause IDs. The prior sweep returned the same verdicts and coverage. No targeted program names this interface.

| Finding | Class | Recorded evidence |
| --- | --- | --- |
| Size when a control is refused | Gap | [01723](../programs-all/01723.wlfz), c1 op 13 and c3 op 30. The first control reports size 512. The second reports `failed` and the roundtrip completes. [Run](../runs/pilot/programs-all/01723/repro.log) |
| Request to a failed control | Gap | In the same [program](../programs-all/01723.wlfz), c1 op 14 and c3 op 31 send `set_gamma` after receiving `failed`, with confirmed syncs at ops 15 and 32. Five prefixes reach the named model gap. [Normalized evidence](../runs/phase3-gamma-control-worker/01723.ndjson) |
| FD length units and failure disposition | Gap | In [01723](../programs-all/01723.wlfz), c0 reports `invalid_gamma` at op 6 after an undersized SHM recipe and c2 reports it at op 23 after `devnull`. In [01437](../programs-all/01437.wlfz), c1 receives `failed` at op 15 after a pipe request. [Run](../runs/pilot/programs-all/01437/repro.log) |

Nine programs supply eleven full error matches for code 1, `invalid_gamma`. Eight reached clauses include the admission and refusal branches, both observations, all three active FD outcomes and the inactive destructor. A covered FD outcome is a surviving explanation of a prefix. The archive projects the handle but cannot establish the actual submitted ramp bytes.

Three clause IDs lack full evidence. The two destruction effects `zwlr_gamma_control_manager_v1.destroy.preserve_controls` and `zwlr_gamma_control_v1.destroy.restore` lack a retained confirmation. `zwlr_gamma_control_v1.set_gamma.inactive` is reached as the five named stops and produces no successful or terminal-error witness.

The [replay rows](../runs/phase3-gamma-control-worker/final-corpus.tsv), [axiom audit](../runs/phase3-gamma-control-worker/final-build.log) and [XML gaps](../gaps/gamma-control.md) provide the counts and proof scope. The [findings JSON](gamma-control.json) contains three gaps and zero confirmed compositor deviations.

## Phase 4 controls

The fresh alias control observes refusal without a size after the first
owner's manager retires, then a size for the replacement after the owner
retires. This gives full recorded evidence for both lifetime effects.
A separate output-removal test receives `global_remove` without a
`failed` notice through the barrier, then obtains a new control after
re-enabling the output. A 3,072-byte SHM descriptor for an advertised
512-element ramp receives `failed` without a fatal error. All three
controls replay as consistent, and the post-failure setter remains an
open disposition. [Programs, recordings and evidence](../generated/gamma-control/README.md)
