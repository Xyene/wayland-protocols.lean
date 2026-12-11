# Pointer gesture interpretation gaps

The model includes manager versions 1–3 and the swipe, pinch and hold
subscriptions. Each live subscription carries an optional open begin payload.
Updates require an open swipe or pinch, and an end clears its open phase.
Cancellation accepts the two wire values in the XML. Version gates use the
declared `since` attributes. Accepted `wl_seat.get_pointer` requests supply
the shared seat key, with pointer incarnation available when the key is unknown.

## Physical gesture identity across subscriptions

The swipe, pinch and hold descriptions say, “There cannot be multiple
simultaneous hold, pinch or swipe gestures on a same pointer/seat, how
compositors prevent these situations is implementation-dependent.” The manager
description also says, “All gestures are identified by a unique id.” The XML
gives each subscription its object ID and each begin and end a serial. It
leaves the identity mapping between one physical gesture and deliveries to
multiple subscriptions open, including what ordering binds the end on one
subscription to a begin of another kind on the same seat. Require a shared
identity or specify which deliveries bound the cross-subscription ordering.
[Manager description](../../../protocols/wayland-protocols/unstable/pointer-gestures/pointer-gestures-unstable-v1.xml#L28) · [Swipe description](../../../protocols/wayland-protocols/unstable/pointer-gestures/pointer-gestures-unstable-v1.xml#L87)

The projection allows same-kind subscriptions to coexist and checks that a new
kind can start only after the prior kind closes on the observed domain. A
conflicting delivery ends checker coverage at `pointerGestures.overlappingDelivery`.
`crossKindOverlapWitness` proves the first swipe reaches an open state and a
pinch begin on a second pointer resource with the same seat attempts the
overlap. `newKindAfterEndWitness` checks the same sequence with a cancelled
swipe end first. `reachableExclusive` proves the corresponding projection
invariant across lifecycle and framed shared actions. The two checks are model
witnesses. The headless corpus has no captured gesture delivery for them.
[Checked witnesses](../model/Wayland/Proto/PointerGesturesInvariants.lean)

## Subscription lifetime after pointer release

The manager's release description says, “Swipe, pinch and hold objects created
via this gesture object remain valid.” Each constructor has a `wl_pointer`
argument. The extension leaves the fate of an ongoing gesture and continued
delivery after release of that pointer resource open. Specify whether a
subscription survives pointer release, whether an open gesture must end, and
which output order is required if it ends.
[Manager release](../../../protocols/wayland-protocols/unstable/pointer-gestures/pointer-gestures-unstable-v1.xml#L67) · [Pointer release](../../../protocols/wayland/wayland.xml#L2306)

Manager release preserves children in both private and shared tables.
After pointer release, child destruction still retires its own resource.
The checker stops at `pointerGestures.releasedPointerDelivery` if gesture
output arrives while the linked pointer incarnation is retired.

## Evidence limits

Gesture detection, cancellation triggers and timestamps depend on the
implementation and input device. Update geometry is wire-typed and projected
out of the control-state checker. Program `04196` reached a pinch constructor
and a confirmed roundtrip. Its synthetic input controls failed in the
recording. No gesture delivery was captured. [Program](../programs-all/04196.wlfz) · [Recording](../runs/pilot/programs-all/04196/repro.log)
