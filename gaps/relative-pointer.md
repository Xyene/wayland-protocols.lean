# Relative pointer v1

The manager creates a child given a live `wl_pointer` and the core seat
associated with that pointer. Construction admits several children from
the same pointer. Each child keeps the original pointer incarnation and
seat key. The manager and children have separate destructors. Destroying
a manager preserves every child and destroying a child preserves its
siblings. The model checks the shared seat's pointer focus when accepting
a relative motion observation. [Relative-pointer XML](../../../protocols/wayland-protocols/unstable/relative-pointer/relative-pointer-unstable-v1.xml#L52) · [Core seat XML](../../../protocols/wayland/wayland.xml#L2061)

## Source pointer retirement

The relative-pointer description says, “It shares the same focus as
wl_pointer objects of the same seat and will only emit events when it has
focus.” The constructor takes a particular pointer resource. The motion
description permits the client to get focus state from “a wl_pointer
object of the same seat.” The XML leaves child lifetime and event delivery
after the constructor's original pointer resource is released implicit.
The model keeps the copied seat key through pointer release and accepts
positive focus evidence from another pointer of that seat. The archives
contain no motion following a relative pointer constructor. [Relative-pointer XML](../../../protocols/wayland-protocols/unstable/relative-pointer/relative-pointer-unstable-v1.xml#L72) · [Core pointer release](../../../protocols/wayland/wayland.xml#L2306)

The generated control receives relative motion with both pointers live at op
31 and again after manager destruction at op 36. It then releases the source
`wl_pointer` at op 37 and confirms it at op 38. The surviving pointer of the
same seat receives core motion and frame at op 41. The relative child emits
no event at that barrier and its destructor succeeds later. This exchange
records how sway handles source release with a live peer pointer. The XML
leaves that behavior open. [Program](../generated/relative-pointer/gap-source-pointer-retirement.wlfz) · [Recording](../runs/phase4/relative-pointer/gap-source-pointer-retirement/repro.log) · [Replay](../runs/phase4/relative-pointer/gap-source-pointer-retirement/replay.tsv)

## Constructor overlap

Manager bind, constructor and destructor dispatch are disjoint by
operation. Child destruction dispatches on a different receiver. Motion
is an observation on a live child. The typed construction guard requires
a fresh child ID, a live `wl_pointer` argument and an established seat
association. `invalidArgumentsExcludeCreation` and
`missingSeatExcludesCreation` show the exclusion between successful
construction and each failed check. If both the output ID and pointer
argument are invalid, they share a mandatory error with open identity in
this projection. The XML supplies no additional error precedence. The
frame lemmas check that the constructor and destructor preserve other
children. [Lean proofs](../model/Wayland/Proto/RelativePointerInvariants.lean)

## Observation limits

The extension delivers relative motion independently of absolute
`wl_pointer.motion`. The model imposes no matching absolute event,
order, or equality of accelerated and unaccelerated deltas. The two
timestamp words reconstruct one microsecond count. Physical motion and
clipping information are absent from the normalized evidence needed to
check delta correctness. An absent focus witness yields an inconclusive
result because a connection can have incomplete focus history. [Motion description](../../../protocols/wayland-protocols/unstable/relative-pointer/relative-pointer-unstable-v1.xml#L86)
