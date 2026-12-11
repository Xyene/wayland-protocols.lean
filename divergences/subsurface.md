# Subsurface replay findings

The archived targeted sweep has 13 consistent and 9 inconclusive
connections, with zero divergent connections. The 1,099-input subsurface
slice includes 1,077 corpus inputs and all 22 targeted inputs. It contains
1,172 consistent, 3,573 inconclusive and 61 divergent connection prefixes
under the Subsurface, XDG and Seat adapter product. A diagnostic replay localizes the
61 eliminated frontiers to XDG error or configure records (59) and seat
error records (2). The subsurface audit has five recorded XML gaps, two
model fixes and zero independently confirmed compositor deviations. [Archived slice](../runs/phase3-subsurface-worker/final-replay.tsv)

## Gaps observed in the archive

| Finding | Program and observed behavior |
| --- | --- |
| Constructor with two faults | The second constructor reuses a child with its role resource still live and names that same child as parent. The compositor reports `wl_subcompositor.bad_surface` at op 9. Both fatal clauses apply, and the constructor XML does not order them. [Program](../targeted/subsurface/two-faults.wlfz) · [Recording](../runs/subsurface/verification/targeted/subsurface/two-faults/repro.log) · [XML](../../../protocols/wayland/wayland.xml#L3226) |
| Commit after parent loss | A bufferless child commit and later roundtrips complete after parent destruction. The description specifies unmapping after parent loss, and the commit description gives no disposition for an orphan. [Program](../targeted/subsurface/orphan-commit.wlfz) · [Recording](../runs/subsurface/verification/targeted/subsurface/orphan-commit/repro.log) · [XML](../../../protocols/wayland/wayland.xml#L3293) |
| Position after parent loss | Position and roundtrips complete with the parent gone. The position is defined in the parent's coordinate space, and the recording cannot show any change to applied layout on an unmapped child. [Program](../targeted/subsurface/orphan-position.wlfz) · [Recording](../runs/subsurface/verification/targeted/subsurface/orphan-position/repro.log) · [XML](../../../protocols/wayland/wayland.xml#L3316) |
| Placement after parent loss | An orphan is asked to restack against an unrelated live surface and the roundtrips complete. The ordinary stacking rule defines valid references within the parent layout. The XML leaves the treatment of that layout after parent loss open. [Program](../targeted/subsurface/orphan-placement.wlfz) · [Recording](../runs/subsurface/verification/targeted/subsurface/orphan-placement/repro.log) · [XML](../../../protocols/wayland/wayland.xml#L3335) |
| Mode after parent loss | Sync, desync, commits and subsequent role replacement complete. The mode rules describe propagation through an existing tree and leave the effect on the orphan's update queue open. [Program](../targeted/subsurface/orphan-mode.wlfz) · [Recording](../runs/subsurface/verification/targeted/subsurface/orphan-mode/repro.log) · [XML](../../../protocols/wayland/wayland.xml#L3273) |

The orphan cases reach named coverage stops. The two-fault case matches the
existence of a terminal error. The related child-first destruction probes
match code 4 only because the recording has lost the reporting object.

## Model fixes

A queued child commit now snapshots the buffer incarnation as well as its
presence. Applying the update writes both to the shared surface state,
and committing consumes both pending fields. The previous projection
could show a mapped child with a stale or missing buffer identity. The
offset path also checks the core version before allowing the role-specific
no-op. The archived placement probe uses version 6 and shows the supported
offset behavior. [Content update XML](../../../protocols/wayland/wayland.xml#L1726) · [Offset version](../../../protocols/wayland/wayland.xml#L1919) · [Rules](../model/Wayland/Proto/Subsurface.lean)

## Behavioral controls beyond the checker boundary

The five pointer-driven layout and content probes stop at the virtual-pointer
constructor in the isolated adapter. Their archived pointer entry
observations still show the following positive behavior.

| Probe | Recorded behavior |
| --- | --- |
| [Synchronized content](../runs/subsurface/verification/targeted/subsurface/sync-content/repro.log) | At op 38 the pointer enters the parent. After the parent commit at op 42, it enters the child at op 49. |
| [Cached desynchronization](../runs/subsurface/verification/targeted/subsurface/desync-cached/repro.log) | At op 40 the pointer enters the parent. After the child switches to desynchronized mode, the pointer enters it at op 51. |
| [Position](../runs/subsurface/verification/targeted/subsurface/position-commit/repro.log) | The pointer still enters the child at op 61 after the child's own commit. After the parent commit applies the new position, it enters the parent at op 72. |
| [Stacking and offset](../runs/subsurface/verification/targeted/subsurface/placement-commit/repro.log) | The old upper child is entered at op 56 before the parent commit. The new top child is entered at op 67, then again at op 81 after a child offset, attachment and both commits. |
| [Nested content](../runs/subsurface/verification/targeted/subsurface/nested-content/repro.log) | The pointer enters the intermediate child at ops 46, 60 and 72. The observation alone leaves the nested leaf's activation open. |

Operation numbers are zero-based. See the [clause audit and scope](../gaps/subsurface.md).

## Phase 4 controls

All 16 headless runs returned `compositor ok`. The composed checker found
seven consistent and nine inconclusive prefixes, with zero divergences.
All 20 XML-backed clause IDs keep their previous evidence grade. The replay
credits full single-fault attribution for two already covered IDs,
`wl_subcompositor.get_subsurface.invalid_parent` and
`wl_subcompositor.get_subsurface.live_role`. Three overlapping constructors
credit the existence of a required error with open identity. Each recording
reported `wl_subcompositor:0`. [Record summaries](../runs/phase4/subsurface/record.tsv) · [Composed replay](../runs/phase4/subsurface/replay.tsv) · [Constructor XML](../../../protocols/wayland/wayland.xml#L3220)

| Control | Recorded observation and checker evidence |
| --- | --- |
| Manager unbind | Destroying the manager leaves the existing child resource usable. The checker credits manager retirement at op 6, child position at op 8, and child role retirement at op 12. The client destroys the role before the child surface and completes a final roundtrip. [Program](../generated/subsurface/control-manager-unbind-keeps-child.wlfz) |
| Commit modes and placement | The checker credits synchronized commits at ops 8 and 16, a desynchronized commit at op 12, and valid stacking requests at ops 6 and 14. The client destroys the role and both surfaces before disconnecting. The syncs corroborate processing. Geometry and the visible stacking result would require separate observations. [Program](../generated/subsurface/control-commit-mode-and-placement.wlfz) |
| Existing role and invalid parent | The checker credits `live_role` and `invalid_parent` with open error identity in the combined case. The individual controls match fully attributed `wl_subcompositor:0` and `wl_subcompositor:1`. [Overlap](../generated/subsurface/overlap-live-child-and-parent.wlfz) · [Live role](../generated/subsurface/wl_subcompositor.get_subsurface.live_role.wlfz) · [Invalid parent](../generated/subsurface/wl_subcompositor.get_subsurface.invalid_parent.wlfz) |
| Conflicting role and invalid parent | Constructing a layer surface establishes the competing role in the composed model. The checker credits `conflicting_role` and `invalid_parent` with open error identity on the next constructor. [Program](../generated/subsurface/overlap-role-and-parent.wlfz) |
| Orphan request families | All eight controls complete their post-request roundtrips. The checker reaches `orphanCommit`, `orphanPlacement`, `orphanMode`, or `orphanPosition` at the chosen request. The XML specifies unmapping when the parent is destroyed and leaves those later effects open. The four associated IDs stay at zero full evidence. [Gap controls](../generated/subsurface/) · [Parent-loss XML](../../../protocols/wayland/wayland.xml#L3293) |
| Object argument validation | The remaining zero-full clause, `wl_subcompositor.get_subsurface.invalid_object`, stops at the raw request normalization boundary. The existing recording supplies no attributed model witness for that clause. [Composed replay](../runs/phase4/subsurface/replay.tsv) |
