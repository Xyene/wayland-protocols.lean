# Subcompositor and subsurface

The model tracks the parent graph and the stacking and position state of each
parent incarnation. Child construction and restacking change pending layout.
A content update snapshots that layout and the pending buffer attachment. The
model applies eligible dependency graphs immediately in the projection where
other protocols contribute no content-update constraints. Effective mode
inherits through synchronized ancestors, including across a locally
desynchronized intermediate surface. The shared root-commit hook applies
queued updates after the root-owning protocol accepts the commit.
[Rules](../model/Wayland/Proto/Subsurface.lean) · [Core commit XML](../../../protocols/wayland/wayland.xml#L1726)

## Constructor errors and overlaps

`get_subsurface` evaluates the three state guards together after object
argument validation. The candidate parent is checked against the topology
with the existing link for the proposed child removed. This gives the
parent clause its own guard when a child already has a subsurface.

| Pair | Result |
| --- | --- |
| Conflicting permanent role and existing subsurface | `childFaultsCompatible` proves the two effects equal for every context. |
| Existing subsurface and invalid parent | `liveChildAndParentOverlap` reaches a live subsurface and attempts a new construction using that surface as its own parent. The effects differ by code. The recorded probe reports `bad_surface`. |
| Conflicting permanent role and invalid parent | `roleAndParentOverlap` reaches both guards using the model's external role-grant action, then asks for a self-parented child. The effects differ by code. This synthetic prefix belongs to the local typed projection. |

The XML prescribes `bad_surface` for a conflicting role or existing
subsurface and `bad_parent` for a self-parent or descendant. It gives no
ordering for simultaneous state faults. The model therefore requires a fatal
error and leaves its identity open where the codes differ. The individual
faults have separate recorded controls. [Constructor XML](../../../protocols/wayland/wayland.xml#L3220) · [Overlap](../targeted/subsurface/two-faults.wlfz) · [Existing live role](../targeted/subsurface/duplicate-role.wlfz) · [Self-parent](../targeted/subsurface/self-parent.wlfz) · [Descendant parent](../targeted/subsurface/descendant-parent.wlfz) · [Other role](../targeted/subsurface/other-role.wlfz)

Synchronization and desynchronization guards on child commits are logically
disjoint by `commitModesDisjoint`. `place_above` and `place_below` select
distinct operations. The invalid-reference guard applies only in the
live-parent interpretation, and the orphan branch identifies the ambiguity
before evaluating placement effects. Successful construction and placement
require the corresponding validation phase to succeed.

## Requests after the parent is destroyed

> If the parent wl_surface object is destroyed, the sub-surface is
> unmapped.

The child stays live in the recorded runs. The XML specifies the unmapping
effect and leaves the disposition of subsequent child commit, position and
mode requests open. A stacking request adds a further question. The
reference must ordinarily be one of the sibling surfaces or the parent. The
parent is gone when the orphan probe names an unrelated live surface, and the
XML leaves open whether the stacking rule or the effect of parent loss
governs that request. The probes exercise accepted processing through sync
without observable changes to the hidden child. These branches remain
`inconclusive` in the checker. [Orphan rule](../../../protocols/wayland/wayland.xml#L3293) · [Commit](../targeted/subsurface/orphan-commit.wlfz) · [Position](../targeted/subsurface/orphan-position.wlfz) · [Placement](../targeted/subsurface/orphan-placement.wlfz) · [Mode](../targeted/subsurface/orphan-mode.wlfz)

The orphan child destruction control reports code 4 and a message that the
underlying surface was destroyed before its role object. The reporting
proxy is retired at delivery, leaving only partial error attribution.
[Control](../targeted/subsurface/orphan-child-destroy.wlfz)

## Content update and observation limits

The model exposes queueing versus application, nested activation, pending
layout, the mapping predicate and the applied buffer incarnation. Output
scale hints and pointer entry in the existing probes provide positive
evidence for selected effects. The checker currently weakens claims at
unmodeled virtual-pointer creation and does not independently validate
screen geometry or pixel content. Absence of pointer entry for a leaf
does not establish the timing of activation on a recording alone.
[Replay results](../divergences/subsurface.md)

Role retirement removes links from pending and applied layouts and cached
layout snapshots. The fate of queued surface content across parent loss
or role teardown remains a modeling boundary. The XML describes
unmapping immediately, but does not describe in detail how the update graph
survives role replacement with a retired parent. Replay retains this
uncertainty where the parent is gone. The protocol also never gives a
subsurface keyboard focus. The adapter checks known focus recipients and
weakens replay coverage when that event cannot be explained by its tracked
tree. [Role destructor XML](../../../protocols/wayland/wayland.xml#L3302) · [Keyboard focus text](../../../protocols/wayland/wayland.xml#L3296)
