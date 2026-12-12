# Content type v1 conformance triage

The scoped checker combined ContentType with XDG Shell, Subsurface,
Viewporter, AlphaModifier and TearingControl. It replayed 413 matching
archived programs in 8.54 s, with 419 consistent, 1,364 inconclusive and
one divergent connection prefix. Seven prefixes became consistent
relative to the same checker with the content adapter omitted. The
divergence in `00555` was already present in that baseline. There were
zero tool failures and zero confirmed content-type deviations.
[Replay](../runs/phase3-content-type-worker/replay-adjacent.tsv) ·
[Baseline comparison](../runs/phase3-content-type-worker/compare.tsv) ·
[Axiom audit](../runs/phase3-content-type-worker/proof-build.log)

## Recorded cases

- `01232` exercises two constructors for the same surface on connection
  `c2`. The second request at operation 19 reports manager error 0 at the
  sync at operation 20, exactly matching `already_constructed`.
  [Program](../programs-all/01232.wlfz) · [Recording](../runs/pilot/programs-all/01232/repro.log)
- `00591` sends all four legal enum values and the live child destructor.
  Wider replay corroborates setters at operations 37, 44, 51 and 58 and
  the child and manager destructors at operations 70 and 74. The archive
  exposes the processing of these requests through same-connection
  roundtrips. It has no event reporting the content hint itself.
  [Program](../programs-all/00591.wlfz) · [Wider replay](../runs/phase3-content-type-worker/wide-00591.tsv)
- `03787` completes the first `c0` sync after sending unlisted value 9.
  The XML supplies no disposition for the value. `04125` separately
  records `wl_registry:0` after an unsupported manager bind, whose error
  identity the registry XML leaves open.
  [Gap audit](../gaps/content-type.md) · [Findings](content-type.json)

## Recorded clause coverage

Six of ten clause IDs have full evidence, and one has an open-identity
error match. Counts below refer to coverage rows in the 413-input sweep.

| Clause | Evidence |
| --- | ---: |
| `wp_content_type_manager_v1.bind.manager` | 46 accepted |
| `wp_content_type_manager_v1.bind.unsupported_version` | 5 open error identity |
| `wp_content_type_manager_v1.get_surface_content_type.associate` | 11 accepted |
| `wp_content_type_manager_v1.get_surface_content_type.already_constructed` | 1 exact error |
| `wp_content_type_manager_v1.destroy.keep_children` | 4 accepted |
| `wp_content_type_v1.set_content_type.pending` | 19 accepted |
| `wp_content_type_v1.destroy.reset_pending` | 4 accepted |
| `wp_content_type_v1.set_content_type.unlisted_type` | no retained checker evidence |
| `wp_content_type_v1.set_content_type.inert` | no retained checker evidence |
| `wp_content_type_v1.destroy.inert` | no retained checker evidence |

`01347` and `01068` contain setters sent after surface destruction. A raw
request cuts typed replay before the next corroborating barrier. The
subsequent child destroy in both programs is skipped by the recorder.
The inert behavior is covered by the checked Lean trace.
[01347 recording](../runs/pilot/programs-all/01347/repro.log) ·
[01068 recording](../runs/pilot/programs-all/01068/repro.log)

## Phase 4 session 4 programs

[Record](../runs/phase4/content-type/s4/record.tsv) · [Replay](../runs/phase4/content-type/s4/replay.tsv)

- [Unsupported bind version](../generated/content-type/wp_content_type_manager_v1.bind.unsupported_version.wlfz):
  `bind!` at version 2 while the registry advertises version 1 ends with
  `wl_registry:0`, “invalid version for global wp_content_type_manager_v1
  (35): expected at most 1, got 2”. The replay covers the clause as a
  `clause-gap` (`contentType.unsupportedBindVersion`; the model leaves the
  reporter open), consistent with `content-type/unsupported-bind-error-identity`.
- [Unlisted content type](../generated/content-type/wp_content_type_v1.set_content_type.unlisted_type.wlfz):
  `set_content_type(7)` on a live surface at op 6 and the following
  commit are accepted with no error (`content-type/unlisted-content-type`).
  The replay stops at the target with `contentType.unlistedType`.
