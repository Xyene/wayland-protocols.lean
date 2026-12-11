# Keyboard shortcuts inhibition replay triage

The native XDG and keyboard shortcuts inhibition product replayed 415
archive programs in 17.44 seconds with zero tool failures. The XDG
baseline took 13.44 seconds. The filter matched 6 programs in
`programs/` and 409 in `programs-all/`. No targeted program matched.

| Verdict | XDG baseline | XDG with inhibition |
| --- | ---: | ---: |
| Consistent | 452 | 461 |
| Inconclusive | 1,362 | 1,353 |
| Divergence | 6 | 6 |

Nine prefixes moved from inconclusive to consistent when the checker
reached and attributed error 0 to the second constructor on the same
pair. The six existing divergence prefixes have the same verdict in both
runs. The finding inventory has three gaps and zero confirmed deviations
or model bugs. [Replay](../runs/phase3-keyboard-shortcuts-worker/replay-final.tsv) · [Comparison](../runs/phase3-keyboard-shortcuts-worker/comparison.txt) · [Gaps](../gaps/keyboard-shortcuts-inhibit.md)

## Direct observations

- `00490` creates an inhibitor at operation 33 and repeats the request
  on its seat and surface at operation 34. Operation 35 delivers
  `active` to the first inhibitor and manager error 0. In `01370` the
  second constructor at operation 24 receives the same error at
  operation 25 without a delivered `active` notice. The XML conditions
  the error on shortcuts already being inhibited for the pair.
  [00490 program](../programs-all/00490.wlfz) · [00490 recording](../runs/pilot/programs-all/00490/repro.log) · [01370 recording](../runs/pilot/programs-all/01370/repro.log) · [Constructor XML](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L55)
- `00163` sends an inhibitor constructor at operation 51, follows it
  with the Sway shortcut-inhibitor disable control at operation 52, and
  receives both `active` and `inactive` at operation 54 on the same
  object. The XML provides `inactive` when the compositor restores
  regular shortcuts. The XDG slice reaches an unsupported keyboard
  constructor earlier, so these notices are confirmed by the raw
  recording outside the slice's retained explanations.
  [00163 program](../programs-all/00163.wlfz) · [Recording](../runs/pilot/programs-all/00163/repro.log) · [Inactive event](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L136)
- `01629` creates the inhibitor at operation 46, destroys the manager
  at operation 47 and destroys the inhibitor at operation 60 without a
  protocol error. The manager XML calls for retiring the manager and leaves
  its effect on children implicit.
  [01629 program](../programs-all/01629.wlfz) · [Recording](../runs/pilot/programs-all/01629/repro.log) · [Manager destructor](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L49)

## Clause coverage

| Clause | Recorded evidence rows in the XDG slice |
| --- | ---: |
| Constructor association | 10 |
| Duplicate pair `already_inhibited` | 9 |
| Manager destruction | 0 |
| Inhibitor destruction | 1 |
| Active grant | 8 |
| Inactive withdrawal | 0 |

The retained explanations reached four of six protocol clauses. The raw
archive scan found 164 `active` notices across 103 programs, 13 `inactive`
notices across 12 programs, and manager error 0 in 13 programs. Native
coverage counts the clauses enabled by a retained explanation. [Coverage comparison](../runs/phase3-keyboard-shortcuts-worker/comparison.txt)

## Phase 4 controls

The fresh focus control delivers an initial `active`, a confirmed focus
loss and return without a new authorization notice, and an explicit
seat-wide withdrawal that delivers `inactive`. Keyboard shortcut routing
after refocus remains unobserved. A lifetime control destroys the
manager and a seat binding while keeping the inhibitor live, then
destroys the inhibitor and creates a replacement on the same logical
seat. The replacement remains destroyable after surface retirement.
[Focus control](../generated/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices.wlfz)
· [Lifetime control](../generated/keyboard-shortcuts-inhibit/control-lifetime-and-replacement.wlfz)

The surface-first retirement control receives `inactive` immediately
after sending the surface destructor in three independent runs. The
inhibitor-first control receives no such notice in three runs. The XML
expressly excludes this notice when the surface is destroyed. The
combined replay places the notice before the hidden processing of the
surface destructor, so the observed ordering remains consistent and the
cause of the notice is unconfirmed.
[Surface-first control](../generated/keyboard-shortcuts-inhibit/control-surface-retirement-notice.wlfz)
· [Inhibitor-first control](../generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz)
· [Recordings and replay](../generated/keyboard-shortcuts-inhibit/README.md)
