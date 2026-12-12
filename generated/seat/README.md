# Seat conformance controls

The seat inventory rose from 29 of 44 clauses with full evidence to 32 of
44. Six headless programs completed with `compositor ok`. The combined
checker returned six consistent connections. It reached and corroborated
the targeted clauses through checked request or event transitions. The
controls release their owned resources, complete a sync and disconnect.
The touch programs were first recorded against a build without the test-only `synth` command, where the touch device was never created; they are now recorded against `builds/master-synth`, which has it.
[Recording summaries](../../runs/phase4/seat/record.tsv) ·
[Combined replay](../../runs/phase4/seat/replay.tsv)

| Program | Recorded evidence |
| --- | --- |
| [`wl_pointer.axis_discrete.one_per_axis`](wl_pointer.axis_discrete.one_per_axis.wlfz) | One wheel detent produced a single discrete event for axis 0, the paired axis event and the closing frame at op 28. [Recording](../../runs/phase4/seat/generated/seat/wl_pointer.axis_discrete.one_per_axis/repro.log) |
| [`wl_pointer.axis_discrete.version`](wl_pointer.axis_discrete.version.wlfz) | The same wheel input produced `axis_discrete(0, 1)` on the version-7 pointer and `axis_value120(0, 120)` on the version-8 pointer at op 30. Both pointers received the paired axis event. [Recording](../../runs/phase4/seat/generated/seat/wl_pointer.axis_discrete.version/repro.log) |
| [`wl_pointer.release.destroy`](wl_pointer.release.destroy.wlfz) | A virtual pointer established seat capability. The client released the pointer proxy at op 7 and completed a sync at op 8. [Recording](../../runs/phase4/seat/generated/seat/wl_pointer.release.destroy/repro.log) |
| [Fresh cursor role control](cursor-fresh-role-control.wlfz) | `set_cursor` used the latest observed enter serial on a fresh surface at op 26 and completed a sync at op 27. A later request cleared the cursor before surface destruction. [Recording](../../runs/phase4/seat/generated/seat/cursor-fresh-role-control/repro.log) |
| [Retained seat release](gap-seat-release-after-removal.wlfz) | The transient seat's global removal arrived at op 7. Release of its retained seat binding completed through the op 10 sync. This also covers `wl_registry.global_remove.transient_seat_inert`. [Recording](../../runs/phase4/seat/generated/seat/gap-seat-release-after-removal/repro.log) |
| [`wl_pointer.set_cursor.role`](wl_pointer.set_cursor.role.wlfz) | A virtual pointer enters a mapped layer surface; `set_cursor` at op 41 passes the latest enter serial and that same surface. Every request is fenced by a roundtrip, so the session stays within the frontier. The compositor reports the role conflict on `wl_surface` (code 0), not `wl_pointer.error.role`: the replay diverges at the op 42 sync ([deviation](../../divergences/seat.md)). The stale-serial overlap is documented separately. [Gap](../../gaps/seat.md#cursor-role-and-enter-serial) |
| [Touch environment](environment-touch.wlfz) | Recorded against `builds/master-synth`: `synth add touch` at op 3 adds touch to the capability mask (4). [Recording](../../runs/phase4/s5/final/generated/seat/environment-touch/result.json) |
| [Touch contacts](touch-down-motion-up-cancel.wlfz) | Over a focused layer surface, contact 0 goes down, moves and lifts, each in its own frame; contact 1 goes down and is cancelled; the touch proxy is released. [Recording](../../runs/phase4/s5/final/generated/seat/touch-down-motion-up-cancel/result.json) |

## Remaining clauses

| IDs | Boundary |
| --- | --- |
| `wl_keyboard.key.repeat` | The runtime advertises `wl_seat` version 9. The repeated keyboard state first appears at version 10. [Registry](../../runs/phase3-registry.tsv) · [XML](../../../../protocols/wayland/wayland.xml#L2658) |
| `wl_pointer.warp.mark_frame` | The warp event first appears at version 11. [XML](../../../../protocols/wayland/wayland.xml#L2557) |
| `wl_touch.orientation.require_contact`, `wl_touch.shape.require_contact` | The synthetic touch device sends no shape or orientation, so these events never arrive. The other six `wl_touch` clauses are covered by the touch contacts program. [XML](../../../../protocols/wayland/wayland.xml#L2076) |
| `wl_seat.get_device.removed_global` | A retained binding supports release after removal. The model leaves the constructor's new ID disposition open. The new run covers release; the typed constructor witness reaches the named gap. [Gap](../../gaps/seat.md#constructor-after-a-seat-global-is-removed) |

The partial missing-pointer result in archived `00628` is additional
evidence for `wl_seat.get_pointer.missing_capability`, which already
has full archived witnesses. The new suite leaves the archive's partial
attribution unchanged. [Original program](../../programs-all/00628.wlfz) ·
[Archived sweep](../../runs/phase3-final.tsv)

The local Lean fixtures check the touch lifecycle with synthetic input,
keyboard repeat and warp at the relevant versions, and the removed
seat's constructor disposition. All four `#print axioms` results are
`[propext, Classical.choice, Quot.sound]`. Synthetic events provide model
evidence only. [Fixtures](../../runs/phase4/seat/SeatWitnesses.lean) ·
[Axiom results](../../runs/phase4/seat/witness-axioms.txt)
