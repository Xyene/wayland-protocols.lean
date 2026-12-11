# Wayland fixes triage

The archived slice contains 195 inputs. Seat plus Fixes replay completed in
4.43 s and produced 213 consistent and 563 inconclusive connection prefixes,
with zero divergent prefixes or tool failures. The Seat-only control yielded
201 consistent and 575 inconclusive prefixes. Twelve previously inconclusive
prefixes became consistent. The isolated build passed 50 jobs and all twelve
exported theorem audits use `propext`, `Classical.choice` and `Quot.sound`.
The scoped checker and recording review found three XML gaps and zero confirmed
compositor deviations. [Replay](../runs/phase3-fixes-worker/replay-final.tsv) · [Baseline](../runs/phase3-fixes-worker/baseline.tsv) · [Build and axioms](../runs/phase3-fixes-worker/proofs.log)

| Recorded clause | Inputs | Evidence rows |
| --- | ---: | ---: |
| `wl_fixes.bind.version` | 27 | 27 |
| `wl_fixes.destroy.retire` | 5 | 5 |
| `wl_fixes.destroy_registry.retire_registry` | 19 | 29 |
| Shared `wl_display.get_registry.create` | 19 | 19 |

This reaches three of ten Fixes clauses. Unsupported bind version, malformed
registry argument, v2 request version, accepted, early and invalid
acknowledgment, and the v2 removal observer have no retained clause witness in
this slice. The `wl_display.delete_id` effect is specified for a known wire ID
and tested for a live recipient in Lean. No archive row directly captures its
delivery. [Clause and overlap audit](../gaps/fixes.md) · [Proofs](../model/Wayland/Proto/FixesInvariants.lean)

- `01014` operations 19–21 create and destroy a second registry and reach a
  confirmed roundtrip on `c3`. `01765` operations 18–21 destroy both registries
  and the fixes proxy before its barrier. The core constructor description
  leaves the lifetime of residual per-client server resources unclear once the
  fixes destructor is used. [01014 program](../programs-all/01014.wlfz) · [01014 recording](../runs/pilot/programs-all/01014/repro.log) · [01765 recording](../runs/pilot/programs-all/01765/repro.log)
- `01880` operation 77 binds v255 after a v1 advertisement. The record reports
  `wl_registry:0` at operation 79. XML identifies the offered version and omits
  a named version rejection. The scoped prefix stops before the request, and
  the raw archive establishes the error. [01880 program](../programs-all/01880.wlfz) · [01880 recording](../runs/pilot/programs-all/01880/repro.log)
- Successful global removal acknowledgment and peer-dependent reclamation are
  unobserved. `02323` op 12 is skipped for version before sending. The model
  checks version-2 behavior in reachable typed states. [02323 recording](../runs/pilot/programs-all/02323/repro.log) · [Acknowledgment XML](../../../protocols/wayland/wayland.xml#L3416)

## Generated lifecycle controls

Each of the three headless recordings returned `compositor ok` and a
consistent combined replay. The controls confirm processing of
`destroy_registry` at operation 4 via the next sync. The client can still use
the other registry for a new bind or receive an output removal on it. The
focused ID reuse control observes registry wire ID 4 in the advertisements,
then sees `wl_output` receive ID 4 at operation 7 and complete the following
sync. The XML specifies that the ID can be reused after `delete_id`. The
recorder does not dispatch that event to the test program as a separate row,
and it has no observation of per-client allocation lifetime. No new
divergent verdicts or full clause IDs resulted.
[Programs](../generated/fixes/README.md) ·
[ID reuse recording](../runs/phase4/fixes/generated/fixes/control-registry-id-reuse/repro.log) ·
[Combined replay](../runs/phase4/fixes/replay.tsv) ·
[Destruction XML](../../../protocols/wayland/wayland.xml#L3400)
