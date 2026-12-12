# Pointer gestures replay triage

The isolated Seat, XDG shell and pointer-gestures product replayed all 414
archived corpus programs mentioning this family, with 545 consistent, 1,184
inconclusive and two divergent connection prefixes. The divergences in
`00992` and `02795` concern wrong configure serial errors on `xdg_wm_base`,
already indexed in XDG shell. No pointer gesture deviation was established.
[Replay](../runs/phase3-pointer-gestures-worker/replay-final.tsv) · [00992 log](../runs/pilot/programs-all/00992/repro.log) · [02795 log](../runs/pilot/programs-all/02795/repro.log) · [XDG triage](xdg-shell.md)

The 16 XML-backed clauses have two fully exercised IDs. A manager bind
appears in eight distinct covered programs. The pinch constructor is
corroborated by the roundtrip at operation 104 in `04196`, after bind at
102 and constructor at 103. The following synthetic control operations,
including pinch begin and update at 106 and 107, failed. A check of all
4,357 archived corpus logs found zero swipe, pinch or hold event deliveries.
The remaining clauses, including all event cases and the manager-release
and version branches, lack coverage evidence in this sweep.
[Program](../programs-all/04196.wlfz) · [Recording](../runs/pilot/programs-all/04196/repro.log)

Two specification gaps concern identity and ordering across subscriptions,
and delivery after release of the underlying pointer. They have
machine-readable entries and independent model or XML justification.
[Gap analysis](../gaps/pointer-gestures.md)

## Targeted conformance probes

All nine probes completed with `compositor ok` and consistent replay.
Each uses a virtual pointer to negotiate pointer capability before calling
`wl_seat.get_pointer`. The complete recordings cover all eight modeled
request clause IDs, up from two. These six IDs gained evidence through
completed roundtrips.
[Record statuses](../runs/phase4/pointer-gestures/record-final.tsv) · [Replay](../runs/phase4/pointer-gestures/replay.tsv)

| Newly covered clause | Targeted program |
| --- | --- |
| `zwp_pointer_gestures_v1.get_swipe_gesture.create` | [Swipe subscription](../generated/pointer-gestures/zwp_pointer_gestures_v1.get_swipe_gesture.create.wlfz) |
| `zwp_pointer_gestures_v1.get_hold_gesture.create` | [Hold subscription](../generated/pointer-gestures/zwp_pointer_gestures_v1.get_hold_gesture.create.wlfz) |
| `zwp_pointer_gestures_v1.release.retain_children` | [Release and destroy all three subscriptions](../generated/pointer-gestures/zwp_pointer_gestures_v1.release.retain_children.wlfz) |
| `zwp_pointer_gesture_swipe_v1.destroy.retire` | [Swipe destructor](../generated/pointer-gestures/zwp_pointer_gesture_swipe_v1.destroy.retire.wlfz) |
| `zwp_pointer_gesture_pinch_v1.destroy.retire` | [Pinch destructor](../generated/pointer-gestures/zwp_pointer_gesture_pinch_v1.destroy.retire.wlfz) |
| `zwp_pointer_gesture_hold_v1.destroy.retire` | [Hold destructor](../generated/pointer-gestures/zwp_pointer_gesture_hold_v1.destroy.retire.wlfz) |

The cross-subscription probe and its ordered control create two pointer
objects on one seat and focus both on a mapped layer surface. The pointer
release probe confirms destruction of a swipe subscription after its
pointer has been released. These three probes received `wl_pointer.enter`.
Their device creation and synthetic gesture operations failed. All nine
recordings contain zero gesture deliveries. The effect of pointer release
on an active swipe and the order of deliveries across subscriptions remain
open. [Overlap probe](../generated/pointer-gestures/gap-cross-subscription-identity.wlfz) · [Ordered control](../generated/pointer-gestures/control-new-kind-after-end.wlfz) · [Pointer release probe](../generated/pointer-gestures/gap-pointer-release-delivery.wlfz)

The eight remaining IDs require gesture-producing input. They are the
begin, update and end clauses for swipe and pinch, and the begin and end
clauses for hold. The headless virtual-pointer protocol supplies motion,
button and axis requests. The new recordings exercise its pointer focus
path, while the gesture event targets remain beyond the available input
controls. [Gesture XML](../../../protocols/wayland-protocols/unstable/pointer-gestures/pointer-gestures-unstable-v1.xml) · [Virtual pointer XML](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml)

## Recordings with synthetic input devices

The gesture probes were re-recorded against `builds/master-synth`, which has
the test-only `synth` command (see the tablet-v2 triage). A new program,
[gestures-swipe-pinch-hold](../generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz),
runs a complete swipe, pinch and hold and a cancelled hold over a focused
layer surface and replays consistent. All 16 pointer-gesture clause IDs now
have full evidence. The pointer-release probe now reaches its named gap
(`pointerGestures.releasedPointerDelivery`, op 37). The cross-subscription
probe stays a control: `synth` refuses a second gesture on a device while one
is in progress, so its `pinch begin` and `pinch end cancel` are `ctl_failed`.
[Replay](../runs/phase4/s5/generated-merged.tsv)
