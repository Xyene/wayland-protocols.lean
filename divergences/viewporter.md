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

### Indivisible buffer committed without `invalid_size`

`viewporter/indivisible-buffer-no-invalid-size` (deviation). `wl_surface.attach`
says “at commit time the supplied buffer size must be an integer multiple of
the buffer_scale. If that's not the case, an invalid_size error is sent.” A
role-less surface (wl_compositor v6) commits a 3×3 SHM buffer at buffer scale
2 at op 15. Both following roundtrips complete without an error. With a
`wp_viewport` integer 1×1 source the same commit at op 21 also completes.
For that case the model combines viewporter's `bufferGeometry` site with
the core size rejection; the combined site keeps the `bufferGeometry` name
and still requires an error, so the replay is divergent at the commit. Earlier
recordings show sway does send `invalid_size` for role surfaces (see the
tearing-control and session-lock notes).
[Control](../generated/core/control-invalid-size-roleless.wlfz) ·
[Recording](../runs/phase4/core/s4g/generated/core/control-invalid-size-roleless/repro.log) ·
[Viewport program](../generated/viewporter/control-attached-buffer-geometry.wlfz) ·
[Recording](../runs/phase4/viewporter/s4g/generated/viewporter/control-attached-buffer-geometry/repro.log)
