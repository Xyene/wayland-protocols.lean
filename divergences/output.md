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
