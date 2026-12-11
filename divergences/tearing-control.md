# Tearing control v1 triage

The expanded scoped replay visited all 325 matching archives in 10.36 s,
with 340 consistent, 972 inconclusive, and two divergent connection
prefixes. It used the XDG shell, subsurface, seat, layer-shell and
viewporter models alongside tearing control. The baseline took 9.50 s
and returned 339 consistent, 974 inconclusive and one divergent prefix.
Both runs had zero tool failures. The narrower tearing-only replay took
7.30 s, with 298 consistent and 1,016 inconclusive prefixes and no
divergence. [Scoped replay](../runs/phase3-tearing-control-worker/slice-replay.tsv)
· [Baseline comparison](../runs/phase3-tearing-control-worker/slice-compare.txt)
· [Proof audit](../runs/phase3-tearing-control-worker/proofs-build.log)

Two findings are protocol gaps and one is a shared-core model bug. There
are zero confirmed tearing-control deviations.

## Matched rule

- A duplicate association on c1 in `01232` sends its second constructor
  at operation 12 and obtains `wp_tearing_control_manager_v1:0` at 13.
  The checker matches the receiver, interface, and code. It changes the
  prefix from inconclusive to consistent.
  [Program](../programs-all/01232.wlfz) · [Recording](../runs/pilot/programs-all/01232/repro.log)
  · [Constructor rule](../../../protocols/wayland-protocols/staging/tearing-control/tearing-control-v1.xml#L58)

## Gaps

- `01653` sends the undefined hint 5 on a live control at operation 14,
  following its creation at 13. It commits the surface at 15 and completes
  the same-client roundtrip at 16. A raw survey found 15 undefined
  setters with a complete next same-client sync. Those observations
  establish processing and leave the effective presentation hint opaque.
  The expanded checker has 13 stops named `tearingControl.unknownHint`.
  [Program](../programs-all/01653.wlfz) · [Recording](../runs/pilot/programs-all/01653/repro.log)
  · [Survey](../runs/phase3-tearing-control-worker/survey.tsv) · [Gap analysis](../gaps/tearing-control.md)
- The specification leaves the disposition of a setter on an inert
  control open, including simultaneous use of an undefined value.
  Reachability and separate controls are proved in Lean. The archive
  survey found no inert setter or inert destroy.
  [Lifetime rule](../../../protocols/wayland-protocols/staging/tearing-control/tearing-control-v1.xml#L79)
  · [Overlap proof](../model/Wayland/Proto/TearingControlInvariants.lean)

## Unrelated divergence verdicts

- `00555` c0 moved from inconclusive to divergent after the constructor
  was supported. The first rejected observation is the core surface
  error at operation 30. The recording reports that the 300×199 buffer
  from operation 24 is indivisible by scale 100 on the commit at
  operation 27. This is the required `wl_surface.invalid_size` error.
  The shared core now predicts that error from the pending scale and
  recorded SHM extent. Combined replay is consistent and matches the
  error on the surface incarnation at operation 30. The tearing request
  preceding the earlier replay failure only created the association.
  [Program](../programs-all/00555.wlfz) · [Recording](../runs/pilot/programs-all/00555/repro.log)
  · [Core XML](../../../protocols/wayland/wayland.xml#L1529) · [Combined replay](../runs/phase3-core-integration/scale-00555.tsv)
- `02149` c3 remains divergent in both expanded runs. Its first
  unexplained observation is the XDG configure-serial error delivered
  as `xdg_wm_base:4` at operation 158. It is unrelated to tearing control.
  [Recording](../runs/pilot/programs-all/02149/repro.log)
  · [Existing XDG triage](xdg-shell.md#d1-invalid-configure-serial-on-the-wrong-interface)

## Clause coverage

The expanded executable reached two of eight clause IDs with retained
evidence. Five programs covered successful association and one covered
the exact duplicate error.

| Clause or group | Archived evidence |
| --- | --- |
| Associate and duplicate | Confirmed coverage, as above. |
| Stage a known hint | No retained coverage. The survey found 25 setters of hint 0 and 38 setters of hint 1 with a complete next roundtrip. The expanded slice can stop earlier on other extensions, unmodeled XDG requests or the search bound. |
| Live control and manager destructors | No retained coverage. Ten live control destructors and four manager destructors had a complete next sync in the raw survey. |
| Unknown hint | Thirteen named inconclusive stops. A gap stop carries no accepted-effect coverage. |
| Inert setter and inert destructor | No recorded witness. Their overlap and teardown behavior are checked by reachable model examples. |

`wp_tearing_control_manager_v1.tearing_control_exists` is the extension's
only declared error and was reached. Changes to actual display
presentation remain outside the observation contract.

## Phase 4 controls

- The inert destructor at operation 6 completes its roundtrip at 7 and
  adds full evidence for `wp_tearing_control_v1.destroy.inert`. The
  composed generator also reached this clause with a setup domain that
  included surface retirement. It expanded ten states and verified
  the witness through teardown. [Program](../generated/tearing-control/wp_tearing_control_v1.destroy.inert.wlfz)
  · [Search result](../runs/phase4/tearing-control/inert-destructor-search.jsonl)
- The live undefined hint at operation 6 passes the roundtrip at 7 and
  the subsequent commit and roundtrip at 8 and 12. The combined checker
  reaches `tearingControl.unknownHint`, which leaves the XML clause
  without full evidence. [Program](../generated/tearing-control/wp_tearing_control_v1.set_presentation_hint.unknown_hint.wlfz)
- The legal presentation control receives `discarded` for the first
  submission with `async` requested and `presented` for the submission
  after the control is destroyed. Both arrive during the roundtrip at
  operation 28. The XML says “The compositor is free to dynamically
  respect or ignore this hint based on various conditions like hardware
  capabilities, surface state and user preferences.” The events give
  the disposition of each feedback request. Whether the compositor
  changed its presentation mode remains unobserved. [Program](../generated/tearing-control/gap-presentation-policy.wlfz)
  · [Recording](../runs/phase4/tearing-control/generated/tearing-control/gap-presentation-policy/repro.log)
  · [Setter XML](../../../protocols/wayland-protocols/staging/tearing-control/tearing-control-v1.xml#L103)

Three recordings were usable and produced two consistent and one
inconclusive verdict with zero checker divergences. Two recordings had
an abnormal compositor summary and were skipped. [Combined replay](../runs/phase4/tearing-control/replay.tsv)
· [Skip list](../runs/phase4/tearing-control/skipped.txt)
