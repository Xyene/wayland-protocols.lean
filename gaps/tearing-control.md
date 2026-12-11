# Tearing control v1 gaps

## Undefined hint values

The XML lists `vsync` (0) and `async` (1) on a wire `uint`. It gives
no disposition for an undefined value and no dedicated error code for
one. A request using a reserved value could be ignored, mapped to a
fallback, or rejected under a general invalid-argument policy. In archive
`01653`, connection c1 sends `set_presentation_hint(5)` on a live control
at operation 14, sends the associated surface's commit at 15, then
completes the roundtrip at 16. That confirms processing and leaves any
effective hint or downgrade unobservable. The checker stops at
`tearingControl.unknownHint`.
[Enum and setter](../../../protocols/wayland-protocols/staging/tearing-control/tearing-control-v1.xml#L83)
· [Program](../programs-all/01653.wlfz)
· [Recording](../runs/pilot/programs-all/01653/repro.log)

Phase 4 replicated the passing roundtrip with a short single-client
control. The combined replay reaches the same named gap. [Program](../generated/tearing-control/wp_tearing_control_v1.set_presentation_hint.unknown_hint.wlfz)
· [Replay](../runs/phase4/tearing-control/replay.tsv)

## Setter on an inert control

The XML says the control becomes inert when its associated surface is
destroyed and that the client should destroy it. The destructor remains
legal and removes the association. The XML leaves the wire disposition
of a non-destructor request on an inert control open. The checker stops
at `tearingControl.inertHint`. A setter carrying an undefined enum on
the same object simultaneously enables both gap guards and stops at
`tearingControl.inertUnknownHint`. The Lean witness creates a surface and
control, destroys the surface, and sends hint 5 on the retained control.
The two single-condition controls use a live control with hint 5 and an
inert control with hint 1. No matching archived setter on an inert
control was found. [Lifetime rule](../../../protocols/wayland-protocols/staging/tearing-control/tearing-control-v1.xml#L79)
· [Overlap witness](../model/Wayland/Proto/TearingControlInvariants.lean)

## Clause-pair analysis

| Phase and comparable guards | Analysis and proof |
| --- | --- |
| Constructor association and duplicate error | `constructorPartition` proves exclusivity after typed surface and fresh-ID validation. `duplicateThroughOtherManager` constructs the duplicate across two manager bindings. |
| Known live setter and either gap | `acceptedHintExcludesGaps` proves the staging guard excludes both gap guards. |
| Undefined value and inert recipient | `inertUnknownOverlapReachable` constructs both guards at once. `invalidHintGapControls` exercises the separate cases. Both effects are coverage boundaries, and the XML gives no precedence or concrete disposition. |
| Resetting and inert destructors | `destructorPartition` proves exclusivity based on whether the surface is live. `inertControlCanRetire` checks a reachable instance of inert destruction. |

Actions with different request opcodes or receiver interfaces are
disjoint by dispatch. The constructor checks core receiver and argument
liveness before forming a protocol context. This structural check
covers malformed references, whose treatment is delegated to core.

## Presentation boundary

The compositor may respect or ignore the hint dynamically. The model
checks staging, reset, and application through ordinary and synchronized
commits. An archive's roundtrip confirms request processing without
establishing buffer scanout, tearing, or a choice to honor the hint.
[Policy grant](../../../protocols/wayland-protocols/staging/tearing-control/tearing-control-v1.xml#L103)
· [Reset and synchronized-commit proofs](../model/Wayland/Proto/TearingControlInvariants.lean)

The Phase 4 control requests presentation feedback for a first mapped
submission after staging `async` and for a second submission after
destroying the control. It receives `discarded` and `presented`,
respectively. Sway's choice to apply the hint remains unobserved.
[Program](../generated/tearing-control/gap-presentation-policy.wlfz)
· [Recording](../runs/phase4/tearing-control/generated/tearing-control/gap-presentation-policy/repro.log)
