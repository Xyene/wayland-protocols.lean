# Pointer constraints conformance controls

All nine programs ran on the headless recorder with `compositor ok`. The
composed checker returned nine complete consistent connections. Every recorded
operation completed without a client-side skip. The programs end with
destructors where the interfaces provide them, a roundtrip, and disconnect.
[Replay](../../runs/phase4/pointer-constraints/replay.tsv)

| Program | Model and recorded evidence |
| --- | --- |
| [Unconfined on unmap](zwp_confined_pointer_v1.unconfined.deactivate.wlfz) | The oneshot confinement activates at op 37. The null attachment takes effect at the commit at op 39 and the surviving child reports `unconfined` at op 40, earning event coverage. |
| [Waiting lock surface retirement](zwp_locked_pointer_v1.surface_destroy.retire_waiting.wlfz) | A bare, unfocused surface has a waiting lock. Destroy at op 14 earns the waiting-lock retirement effect. The client then destroys the lock resource. |
| [Motion while locked](zwp_locked_pointer_v1.locked.blocks_motion.wlfz) | Identical virtual motion produces both relative and regular motion at ops 40 and 50, before activation and after destruction. During the observed lock, op 45 has relative motion and no `wl_pointer.motion`. Each sample completes through a confirmed sync. |
| [Persistent confinement refocus](control-persistent-confine-refocus.wlfz) | Switching workspaces ends the active confinement at op 39. Returning reactivates the same child at op 41. At that op the `confined` delivery precedes the `wl_pointer.enter` delivery. |
| [Oneshot confinement refocus](control-oneshot-confine-refocus.wlfz) | The old child reports `unconfined` on departure and stays ended through refocus. After the client destroys it, another oneshot confinement reports `confined`. |
| [Constraint after pointer capability loss](control-constraint-after-pointer-capability-loss.wlfz) | An observed pointer capability falls from 1 to 0 at op 13. A single new lock on the surviving pointer proxy is processed as a waiting constraint at op 16. |
| [Slot across pointer bindings](control-reclaim-slot-across-pointer-bindings.wlfz) | Once a waiting lock on one pointer is destroyed, a confinement through a second pointer on the same seat successfully claims the slot. |
| [Manager destroyed first](control-manager-destroy-keeps-child.wlfz) | The waiting lock accepts a position hint after its manager retires, and the next surface commit applies the pending hint in the model. |
| [Region snapshot](control-region-snapshot-outlives-proxy.wlfz) | The model credits queueing the region and applying it on commit when the region proxy had retired between the two operations. The wire verifies completion of that lifecycle. |

The checker adds full evidence for two baseline clauses, taking pointer
constraints from 13 of 20 to 15 of 20. The motion rule also has a direct
bounded check. The standard reporter gives no credit for this absence
predicate because its `locked.blocks_motion` guard fires only on a delivered
motion with an active lock. The local checker requires matching relative
motion with a confirmed sync for all three injections and regular motion in
the two control windows. Run the verification from the Lean job directory.

```sh
python3 -I generated/pointer-constraints/check-locked-motion.py \
  runs/phase4/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion
```

| Other baseline clause still without full evidence | Reason |
| --- | --- |
| `zwp_pointer_constraints_v1.create.duplicate_after_unconfined` | The same persistent child reactivates in the new control. The XML leaves the disposition of a competing constructor during the inactive window open. The model stops at that overlap. |
| `zwp_pointer_constraints_v1.create.unavailable_pointer_duplicate` | The new control isolates the accepted first request after capability loss. The archived duplicate cases reach the unspecified disposition of the second request on an inactive pointer. |
| `zwp_pointer_constraints_v1.create.unknown_lifetime` | The XML defines oneshot and persistent lifetimes and supplies no disposition for an unknown value. The two refocus controls exercise both defined values. |
| `zwp_pointer_constraints_v1.update.ended_constraint` | Setters on an already ended child have open effects. The new oneshot control exercises its documented destruction and accepts a replacement. |

The across-binding test exercises release of an owned slot before another
legitimate claim. The comparisons leave the simultaneous duplicate and
unknown-lifetime overlap open. Missing region or seat metadata are checker
boundaries. The normal constructor and snapshot tests supply both.
[Gap and overlap inventory](../../gaps/pointer-constraints.md) ·
[Phase 3 findings](../../divergences/pointer-constraints.md) ·
[Protocol XML](../../../../protocols/wayland-protocols/unstable/pointer-constraints/pointer-constraints-unstable-v1.xml)

## Named gap programs (s4g)

Recordings and replay: `runs/phase4/pointer-constraints/s4g/`.

| Program | Gap | Target op | Compositor behaviour |
| --- | --- | --- | --- |
| [gap-unknown-lifetime.wlfz](gap-unknown-lifetime.wlfz) | `pointerConstraints.unknownLifetime` | 12 | `lock_pointer` with lifetime 7 on an unfocused surface. Accepted: no error, no event (the lock just waits). |
| [gap-duplicate-unknown-lifetime.wlfz](gap-duplicate-unknown-lifetime.wlfz) | `pointerConstraints.duplicateUnknownLifetime` | 14 | Second `lock_pointer` (lifetime 7) while a waiting lock holds the slot. Manager error `already_constrained` (1); the duplicate check wins over the lifetime value. |
| [gap-duplicate-after-persistent-unconfined.wlfz](gap-duplicate-after-persistent-unconfined.wlfz) | `pointerConstraints.duplicateAfterPersistentUnconfined` | 47 | Persistent confinement gets `unconfined` (+ `leave`) on a workspace switch; a second `confine_pointer` on the same surface and pointer. Manager error `already_constrained` (1): the inactive persistent child still holds the slot. (replay at the prescribed width 1024 ends in `frontier width bound`: the frontier is truncated before the target and the checker's sticky first loss masks the gap reached at the target; `runs/phase4/pointer-constraints/s4g/replay-w4096.tsv` at width 4096 names the gap) |
| [gap-update-after-constraint-ended.wlfz](gap-update-after-constraint-ended.wlfz) | `pointerConstraints.updateAfterConstraintEnded` | 47 | Oneshot confinement gets `unconfined` on a workspace switch; `set_region(null)` on the ended child. Accepted silently (no error, no event). (replay at the prescribed width 1024 ends in `frontier width bound`: the frontier is truncated before the target and the checker's sticky first loss masks the gap reached at the target; `runs/phase4/pointer-constraints/s4g/replay-w4096.tsv` at width 4096 names the gap) |
| [gap-overlapping-duplicate-gaps.wlfz](gap-overlapping-duplicate-gaps.wlfz) | `pointerConstraints.overlappingDuplicateGaps` | 51 | Persistent confinement gets `unconfined` on a workspace switch, then the only pointer device (a virtual pointer on c1) is destroyed (`capabilities(0)`), then a second `confine_pointer` on the same surface and pointer. Accepted silently (no error, no event), unlike the same duplicate with the capability present (error 1 in the program above). (replay at the prescribed width 1024 ends in `frontier width bound`: the frontier is truncated before the target and the checker's sticky first loss masks the gap reached at the target; `runs/phase4/pointer-constraints/s4g/replay-w4096.tsv` at width 4096 names the gap) |


## Named gaps without programs

- `missingPointerSeat`: evidence fallback: the checker lacks the `wl_pointer` to seat association (every ordinary `get_pointer` supplies it).
- `missingRegionRevision`: evidence fallback: the checker lacks a revision for the `wl_region` argument (every ordinary `create_region` supplies it).

