# Viewporter replay triage

The native first-batch product plus viewporter replayed 1,327 matching corpus programs and the 18 archived surface-timing probes in 41.04 seconds. All ten viewporter probes were consistent, including all five that terminate with a defined protocol error. The slice had 1,486 consistent, 4,453 inconclusive and 74 divergent connection prefixes. Seventy prefixes moved from inconclusive to consistent. All 74 divergent prefixes retain their first-batch verdict. Recorded prefixes exercised 13 of 14 clauses. No new viewporter deviation is confirmed. [Replay](../runs/phase3-viewporter-worker/replay.tsv) · [Before adding viewporter](../runs/phase3-first-batch.tsv) · [Overlap audit](../gaps/viewporter.md)

| Targeted program | Recorded behavior | Replay |
| --- | --- | --- |
| `viewport-duplicate` | The second constructor at op 6 gets `wp_viewporter:0` at op 7. | Consistent |
| `viewport-destroyed-surface` | The setter at op 6 gets `wp_viewport:3` at op 7. | Consistent |
| `viewport-fractional-source` | The commit at op 10 gets `wp_viewport:1` at op 11. | Consistent |
| `viewport-bounds` | The commit at op 10 gets `wp_viewport:2` at op 11. | Consistent |
| `viewport-transform-bounds` | The commit at op 13 gets `wp_viewport:2` at op 14. | Consistent |
| `viewport-transform-scale` | Rotating and scaling gives a 32×64 source extent, and the matching rectangle completes both roundtrips. | Consistent |
| `viewport-fractional-source-scaled` | A destination accompanies the fractional source and both roundtrips complete. | Consistent |
| `viewport-null-buffer` | The rectangle outside the ordinary extent is staged with a null attachment and both roundtrips complete. | Consistent |
| `viewport-manager-lifetime` | The original viewport remains usable after manager retirement and a new viewport can be created after the old viewport retires. | Consistent |
| `viewport-unset` | The source and destination unset sentinels replace pending updates before commit, and both roundtrips complete. | Consistent |

The target recordings are in [the surface-timing archive](../runs/surface-timing/targeted/surface-timing/). The native clause evidence includes a fully attributed `bad_value` from an invalid source setter in [program 00598](../programs-all/00598.wlfz) at op 5, observed at op 6. [Recording](../runs/pilot/programs-all/00598/result.json)

The machine-readable entries track the two error-identity gaps from checked model prefixes. The archived controls demonstrate the single-fault cases. [Proofs](../model/Wayland/Proto/ViewporterInvariants.lean) · [Findings](viewporter.json)
