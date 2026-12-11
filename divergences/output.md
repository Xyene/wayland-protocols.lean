# Output replay and triage

The output-only replay visited 1,951 matching programs in both normalized corpora in 73.81 seconds. It produced 1,806 consistent and 6,621 inconclusive connection verdicts, with zero divergence verdicts. The additional layer-shell, session-lock, and surface-timing fixture replays visited 69 targeted programs and contributed 1 consistent and 67 inconclusive connection verdicts. Unsupported requests from other protocols and missing stderr prefixes limit the isolated replay. It establishes clause coverage for each reported supported prefix.

## Protocol gaps

- `output/version-three-legacy-source`. `programs-all/03535.wlfz` binds an XDG output manager at v3 and its core output at v1. At the first roundtrip the recording shows child's `name`, `description`, `logical_position`, and `logical_size`, with neither version of `done`. The XDG interface description requires `wl_output.done` for v3 children, but core XML introduces that event at v2. Neither protocol specifies a compatible fallback or constructor error. Replay treats the properties as pending. [Program](../programs-all/03535.wlfz) · [Recording](../runs/pilot/programs-all/03535/repro.log)
- `output/source-release-publication`. The XDG description prescribes core `done`; core `release` retires the source resource. The XML gives no replacement terminator or child disposition. This lifetime gap has no isolated archived reproduction.
- `output/constructor-after-removal`. The registry text keeps the existing `wl_output` valid and says requests to that object are ignored after its global is removed. The factory accepts the output as an argument and has no versioned error or prescribed result for that case. The model leaves this as a named inconclusive condition. The available archive shows removal and release, without a subsequent XDG constructor using the retained output. [Program](../programs-all/01953.wlfz) · [Recording](../runs/pilot/programs-all/01953/repro.log)

## Corroborating observations

- Core v4 bindings `out` and `out_alias` both report `HEADLESS-1` with separate completed event batches. The similar later session-lock behavior is triaged in the session-lock findings. [Program](../targeted/session-lock/duplicate-output-alias.wlfz) · [Recording](../runs/session-lock/targeted/session-lock/duplicate-output-alias/repro.log)
- An XDG v1 child gets a legacy `done` even when its core source supports `wl_output.done`. [Program](../programs-all/01543.wlfz) · [Recording](../runs/pilot/programs-all/01543/repro.log)

No output behavior in the checked recordings met the bar for a compositor deviation.

## Phase 4 headless controls

- The v3 publication control receives the logical geometry and the
  exact source's core `done` at operation 5. The v2 comparison receives
  the child's own `done`. A v3 child on a v1 source receives its initial
  properties with neither completion event.
  [V3 publication](../generated/output/zxdg_output_v1.wl_output_done.publish.wlfz) ·
  [V2 comparison](../generated/output/control-legacy-done.wlfz) ·
  [V1 source](../generated/output/gap-version-three-legacy-source.wlfz)
- A live child after source release changes logical size from 1280×800
  to 640×400. The remaining alias of the same output global receives
  core `done`. The composed checker preserves the child and credits
  publication only when the exact source binding delivers `done`.
  [Source-release control](../generated/output/gap-source-release-publication.wlfz)
- The constructor control receives global removal at operation 5 and
  sends the constructor at operation 6. The new object delivers no
  properties and can be destroyed. The composed checker stops at the
  XML-open constructor disposition.
  [Constructor after registry removal](../generated/output/gap-constructor-after-removal.wlfz)
- The child still receives the changed logical size and the exact
  source still completes the batch after the manager is destroyed.
  [Manager-destruction control](../generated/output/control-manager-destruction-keeps-child.wlfz)

The results corroborate the three existing gap keys. All runs reported
`compositor ok`. Combined replay returned six consistent prefixes and
one inconclusive prefix at `output.constructorAfterRemoval`. The
audited competing guards are disjoint or their effects compose.
[Replay](../runs/phase4/output/replay.tsv) ·
[XML and overlap audit](../gaps/output.md)
