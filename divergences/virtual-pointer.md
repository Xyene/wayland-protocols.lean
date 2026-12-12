# Virtual pointer replay triage

The Seat × VirtualPointer checker ran the archived traces for all 24
matching pilot programs, all 1,319 matching extended programs, and 16 of
the 17 matching targeted programs. The suite marked the archived
`targeted/grab-again.wlfz` run abnormal. This projected replay took
75.94 seconds with zero runner failures. There were no divergence
verdicts. The matching targeted prefixes were inconclusive because of
boundaries elsewhere in the projection or missing observations.
[Replay output](../runs/phase3-virtual-pointer-worker/replay.tsv)

The checker confirmed eight `invalid_axis` and seven
`invalid_axis_source` fault observations. For example,
`programs-all/00684.wlfz` sends an invalid axis to `axis_stop` and the
recording returns extension error 0. `programs-all/01645.wlfz` sends
source 9 and returns extension error 1. These match the declared
enumeration errors. [Axis evidence](../runs/pilot/programs-all/00684/summary.txt) · [Source evidence](../runs/pilot/programs-all/01645/summary.txt) · [XML](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L32)

Eight extended programs led to `virtualPointer.absoluteOutOfRange`.
For example, `programs-all/00539.wlfz` sends x=100 against extent 0
and y=256 against extent 255. The archive reports no protocol error.
The sentence “Value of x can range from 0 to x_extent, value of y can
range from 0 to y_extent.” gives the coordinate ranges while leaving
server handling of invalid input open. This is one protocol gap.
[Program](../programs-all/00539.wlfz#L7) · [Recording](../runs/pilot/programs-all/00539/summary.txt) · [XML](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L50)

Replay confirmed 13 of 17 clause IDs. Both destructor effects and the
v2 constructor's invalid-method branch lack coverage. The absolute-range
gap was reached in eight replay verdicts and yielded no witness-based
coverage. The bad-button-state, ambiguous constructor error, and opaque
binding branches received no confirmed outcome. [Coverage evidence](../runs/phase3-virtual-pointer-worker/replay.tsv) · [Other gaps](../gaps/virtual-pointer.md)

## Phase 4 headless controls

- Repeating `axis_source` with finger then wheel before a standalone
  detent yields one source event for wheel, one discrete event and one
  axis event at operation 29. Sending a subsequent empty group yields
  a standalone core `frame` at operation 31.
  [Group control](../generated/virtual-pointer/gap-frame-group-rules.wlfz)
- A v1 virtual-pointer child sends wheel-tilt source 3, which reaches
  the v7 core pointer as source 3 with a horizontal discrete step and
  axis event at operation 28.
  [Version control](../generated/virtual-pointer/gap-wheel-tilt-version.wlfz)
- A virtual pointer created for `HEADLESS-2` moves to (960, 540)
  inside that output's layer surface at operation 41. After output
  removal at operation 46, the same normalized center request delivers
  a motion at (640, 400) on the remaining output at operation 49.
  [Mapping control](../generated/virtual-pointer/gap-requested-output-routing.wlfz)

These recordings resolve local behavior for the existing grouping,
wheel-tilt and routing gap keys. No new compositor divergence or model
bug was observed. [Combined replay](../runs/phase4/virtual-pointer/replay.tsv) ·
[Gap and overlap audit](../gaps/virtual-pointer.md)

## Phase 4 session 4 programs

- [Out-of-range absolute motion](../generated/virtual-pointer/zwlr_virtual_pointer_v1.motion_absolute.out_of_range.wlfz)
  adds a minimal witness for the absolute-range gap (`virtual-pointer/absolute-range-disposition`).
  x=1500 with `x_extent` 1280 at op 5 is accepted with no error through
  the frame and teardown. The replay stops at the target with
  `virtualPointer.absoluteOutOfRange`.
- [Version-2 constructor on a version-1 manager](../generated/virtual-pointer/zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.since_version_2.wlfz)
  sends `create_virtual_pointer_with_output` with `rawreq` (a typed request
  is `skip:since`). sway posts `wl_display.invalid_method`, “invalid
  version for zwlr_virtual_pointer_manager_v1#5.create_virtual_pointer_with_output
  (1, need at least 2)”. That matches the model's `badMethod`, but the
  decoder makes every `rawreq` opaque (`op=6: rawreq bypasses typed
  protocol checks`).

[Record](../runs/phase4/virtual-pointer/s4/record.tsv) · [Replay](../runs/phase4/virtual-pointer/s4/replay.tsv)
