# Primary selection v1

The device manager creates sources and seat-bound devices. Each source
advertises a set of MIME types. Each server-created offer records the
device that introduced it, its seat and its MIME announcements. A
selection event activates a previously announced offer on that device.
A replacement, a null selection or an observed keyboard leave on its
seat expires a selected offer. Offer destruction retires the resource;
expiry retains its identity for the required client cleanup. Source
cancellation invalidates its contents and removes its ownership from
the shared selection table. The manager, devices, sources and offers
have independent destructors. [Protocol XML](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml)

## Serial and admission

The protocol description attaches a recent press serial to requesting the
primary data. The only serial-bearing operation is
`zwp_primary_selection_device_v1.set_selection`. Its argument description
says “serial of the event that triggered this request”. The offer-side
`receive` takes a MIME string and an FD. The model represents applied and
ignored selection requests as explicit compositor choices and separately
records a witnessed press with the same seat and serial. The XML leaves
the association with receiving and the policy for recency and acceptance
open. A keyboard-enter serial is sufficient for the selection and
subsequent transfer in 00738. [Serial description](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L52) · [Set selection](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L101) · [Receive](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L154) · [00738 recording](../runs/pilot/programs-all/00738/repro.log)

A generated control supplies a witnessed keyboard-press serial in
`set_selection` and completes a local transfer. The receive request carries
only MIME and FD, the matching `send` arrives at op 40, and the recorder
counts 128 bytes on each side. This gives a positive counterpart to the
archived control that uses keyboard enter. [Program](../generated/primary-selection/gap-transfer-serial.wlfz) · [Recording](../runs/phase4/primary-selection/gap-transfer-serial/result.json)

## Unusable offers and cancelled sources

The XML scopes the validity of a selected offer to the next selection or
loss of keyboard focus. It requires the client to destroy the previous
offer on replacement and describes the available MIME types. It leaves
the compositor's reaction to a receive from an inactive offer or for an
unadvertised MIME open. The model classifies both as gaps. The XML also
calls a cancelled source “no longer valid” and asks the client to destroy
it. Subsequent source advertisement or selection using that source
reaches a gap with the server's response open. [Offer lifetime](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L123) · [Offer MIME types](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L145) · [Source cancellation](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L219)

## Clause overlap

Most pairs dispatch on separate wire messages or separate interfaces.
The three selection effects (replace, clear, ignore) are disjoint by
source nullability and the admission choice, as proved by
`selectionEffectsDisjoint`. The press provenance guard can hold alongside
any of the three and adds evidence without changing state. Source
cancellation invalidates the guard for MIME advertisement and gates the
selection effects at the state phase. The invalid-source disposition is
open. The accepted receive requires both an advertised type and an active
offer, as proved by `receiveChecksDisjointFromAccept`. A reachable overlap
between the two receive gaps consists of creating a device, introducing an
offer for `text/plain`, selecting it, observing a null selection, then
requesting `image/png` on the expired offer. The checked construction in
`receiveGapOverlapReachable` enables both gaps. They share an unresolved
compositor disposition, with both clause IDs retained. The XML supplies
no ordering between these faults. [Request clauses](../model/Wayland/Proto/PrimarySelection.lean) · [Lean proofs](../model/Wayland/Proto/PrimarySelectionInvariants.lean)

## Observation limits

Connection-local replay observes device advertisement, wire ordering,
known seat input, and transfer messages. It leaves cross-connection
ownership and descriptor contents opaque. It cannot establish the
complete MIME list of a source from another connection or the sequence of
file writes, EOF and closes. A missing positive keyboard-focus witness
can result from a client without a keyboard object or from incomplete
observations. The model expires offers on a witnessed keyboard leave and
checks delivery on the correct device. The required focus restriction
remains open for non-null offers lacking a complete focus history.
The expired offer remains tracked for cleanup, whose wire deadline
the XML leaves open. The same-source reassignment and use of one source
across multiple seats lack archived examples. [Offer order and validity](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L123) · [Transfer semantics](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L154) · [Replay adapter](../model/Wayland/Proto/PrimarySelectionReplay.lean)

## Named-gap recordings (phase 4, s4g)

After a NULL clear, `offer` on the cancelled source is dropped silently
(`cancelledSource`). `receive("image/png")` on the cleared text/plain
offer (`inactiveAndUnadvertised`) is also dropped silently: no `send`
reaches the source. This contrasts with an active offer, where an unlisted
type is forwarded. [Programs](../generated/primary-selection/README.md#named-model-gaps-phase-4-s4g)
