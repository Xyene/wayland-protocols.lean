# Pointer constraints

The three wire interfaces are generated from the unstable v1 XML. The model keeps the lock and confinement objects in one component. A slot is the pair of a surface incarnation and a seat key, so two `wl_pointer` objects from separate bindings of the same seat share one slot. Waiting and active constraints reserve it. The constraint manager does not own the children's lifetime. [XML](../../../protocols/wayland-protocols/unstable/pointer-constraints/pointer-constraints-unstable-v1.xml)

## Clause overlap

| Applicable rules | Result |
| --- | --- |
| Lock versus confinement constructors | The request supplies one kind. Accepted constructor effects exclude both the occupied-slot guard and unknown-lifetime guard (`createEffectsExcludeFaults`). |
| Occupied slot and valid lifetime | `Overlap.sameSeatDuplicateAcrossBindings` constructs a waiting lock and a different pointer from another binding of the same seat. The second constructor yields manager error 1 once pointer capability has been observed. |
| Occupied slot and unknown lifetime | `Overlap.invalidLifetimeAndDuplicateReachable` constructs both guards together. The lifetime enum defines no invalid-value error or ordering. Replay can reach an inconclusive boundary for the combination. |
| Occupied slot and absent or unobserved pointer capability | `Overlap.duplicateWithoutCapabilityReachable` checks the combined Seat × PointerConstraints model. The core permits historical capability to explain the pointer constructor, and the extension does not say when the slot is reserved on an inactive pointer. |
| Occupied slot following persistent `unconfined` | The confinement description says the object is defunct on `unconfined`. The event and lifetime descriptions say the same object may reactivate. The model retains the persistent branch and leaves a competing constructor inconclusive while the confinement is waiting to reactivate. `Overlap.persistentConfinementDuplicateReachable` constructs this state and checks the decision. |
| Child teardown, `set_region`, and `set_cursor_position_hint` | Operation and kind route to separate effects. The setter effects for a reserving child and the gap for an ended child use complementary guards. Retiring a child releases its slot and makes the object ineligible for later modeled protocol steps (`retiredReceiverCannotStep`). |
| `locked`, `unlocked`, `confined`, and `unconfined` | `lifecycleEventsAreExclusive` proves mutual exclusion for all pairs, even outside reachable states. `oneshotCannotReactivate` and `persistentCanReactivate` identify the transitions once an active constraint deactivates. |
| Surface commit and destruction effects | The accepted shared requests are distinct. A commit consumes pending snapshots and hints (`surfaceCommitAppliesPending`). Destruction removes the old surface incarnation from eligible slots. A waiting lock becomes defunct (`waitingLockBecomesDefunct`). |

`slotExclusivity` holds for every component state. `privateFrame` states that the protocol rules return `none` on other protocols' receivers. Updates taken through the product only change this private component and the shared object table. The witness uses accepted Seat pointer creation and observed seat capability updates. [Proofs](../model/Wayland/Proto/PointerConstraintsInvariants.lean)

## Observation limits

- Activation and deactivation are compositor decisions. A request can stay pending indefinitely. The locked or confined event witnesses a change of state. The retained wire trace lacks a reliable account of the compositor's logical pointer focus, current input region and exact position at that change.
- The model retains region revisions and cursor hints. It does not infer rectangle membership, coordinate transforms, warps, relative motion or whether a move was caused by unlocking. A direct surface commit applies the queued fields. For synchronized subsurfaces, the adapter has no shared signal for when a cached application becomes visible and its state is a commit-level projection.
- The XML gives no deadline for observed deactivation after destroying the target surface and no clear rule for a waiting confinement in the same situation. The model detaches the slot from the destroyed surface and permits an already active constraint to report deactivation while its own proxy survives. The XML also leaves `set_region` and `set_cursor_position_hint` on an ended child unspecified.
- The manager's destroy applies only to its receiver. The protocol text does not specify that release of a `wl_pointer` proxy releases a seat-wide constraint, so the child retains its recorded seat association. Further requests need a live pointer and an observed relationship to its seat.
- Locking forbids regular `wl_pointer.motion` across the seat. A trace with a motion delivered during an explained lock reaches an observation boundary, because the checker cannot equate the event's delivery with its compositor send time. Buttons and axes keep their existing Seat semantics.
