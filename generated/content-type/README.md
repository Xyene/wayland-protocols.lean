# Content-type conformance controls

Three headless programs completed every operation with `compositor ok`
and replayed as consistent. The inert setter and inert destructor
raise full evidence from 6 of 10 to 8 of 10 clause IDs.
[Combined replay](../../runs/phase4/content-type/replay.tsv)

| Program | Recorded and modeled outcome | Client time |
| --- | --- | ---: |
| [Inert setter](wp_content_type_v1.set_content_type.inert.wlfz) | The barrier at op 6 confirms surface destruction. The listed `video` hint at op 7 completes through op 8 and takes the inert setter branch. The child then retires normally. [Recording](../../runs/phase4/content-type/wp_content_type_v1.set_content_type.inert/repro.log) | 2 ms |
| [Inert destructor](wp_content_type_v1.destroy.inert.wlfz) | With the associated surface already retired, the destructor at op 7 completes through the barrier at op 9 and takes the inert retirement branch. [Recording](../../runs/phase4/content-type/wp_content_type_v1.destroy.inert/repro.log) | 2 ms |
| [Synchronized content hints](control-synchronized-content-hints.wlfz) | The child commits `photo`, then stages `video` before the parent applies the first cached child commit. A second child-parent commit applies the newer hint in the model. Destroying the child content object stages `none` across creation of a replacement. The replacement stages `game` after manager retirement, then completes orderly teardown. [Recording](../../runs/phase4/content-type/control-synchronized-content-hints/repro.log) | 3 ms |

The XML states that the object becomes inert after surface retirement
and that hints and the destructor reset are double-buffered.
`surfaceRetirementMakesChildInert` checks the inactive setter and
destructor semantics. `synchronizedCommitSnapshotsContentType` checks that
the parent applies the older cached child state while leaving the newer
hint pending. `destructionStagesResetThroughReplacement` checks that a
replacement leaves the previous child's staged reset in place. The
recordings confirm request processing. Current hint state and rendering
policy are outside the wire evidence.
[Content-type XML](../../../../protocols/wayland-protocols/staging/content-type/content-type-v1.xml#L63)
· [Proofs](../../model/Wayland/Proto/ContentTypeInvariants.lean)
· [Axiom output](../../runs/phase4/content-type/invariants.log)

The unlisted hint clause still has an open response. The unsupported
manager bind still has only open-identity evidence. The headless registry
advertises version 1, and the positive controls negotiate that version.
[XML gaps](../../gaps/content-type.md) · [Existing triage](../../divergences/content-type.md)

Each program ran through `tools/run-program.sh` and the combined
`replay --coverage` executable. There were zero new divergences,
skipped operations, degraded operations or abnormal summaries.

## Session 4 clauses

[Record](../../runs/phase4/content-type/s4/record.tsv) ·
[Replay](../../runs/phase4/content-type/s4/replay.tsv) ·
[Triage](../../divergences/content-type.md#phase-4-session-4-programs)

| Program | Target op | Outcome |
| --- | ---: | --- |
| [bind.unsupported_version](wp_content_type_manager_v1.bind.unsupported_version.wlfz) | 1 | covered (`clause-gap`, open identity); `wl_registry:0` |
| [set_content_type.unlisted_type](wp_content_type_v1.set_content_type.unlisted_type.wlfz) | 6 | gap-inconclusive `contentType.unlistedType`; accepted |

### Remaining clauses

None of the assigned clauses remain.
