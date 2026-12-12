# Data-device conformance

All five drag inputs completed every operation with `compositor ok`. The
combined checker confirmed the target operations of the four positive
controls, moving data-device coverage from 13 of 27 to 17 of 27
XML-backed clauses. Every control uses a headless virtual pointer and a
mapped client surface. The drag request uses the serial of the first
recorded button press. Each program destroys the child resources and
then disconnects to release the version-3 manager.

| Control | Target operation | Evidence operation |
| --- | ---: | ---: |
| [Start](wl_data_device.start_drag.start.wlfz) | 42 | 43 |
| [Accept](wl_data_offer.accept.record.wlfz) | 45 | 46 |
| [Negotiate](wl_data_offer.set_actions.negotiate.wlfz) | 45 | 46 |
| [Finish](wl_data_offer.finish.complete.wlfz) | 52 | 53 |
| [Ask resolution](ask-finish-preferred-action.wlfz) | 43 | 44, recorded destination action |

The ask-resolution run exposes an extra destination action after the
drop. The fixed model refutes such an observation. The combined replay
remains bounded before a whole-prefix verdict on that run. The copy
control finishes consistently and delivers `wl_data_source.dnd_finished`
without a post-drop destination action.
[Finding](../../divergences/data-device.md#destination-action-after-resolving-a-dropped-ask) ·
[Recording results](../../runs/phase4/data-device/record.tsv) ·
[Replay results](../../runs/phase4/data-device/replay.tsv) ·
[Lean axiom audit](../../runs/phase4/data-device/proof.log)

The host advertises manager version 3. Version 4 is required to exercise
the manager `release` clause. Invalid grabs, offer-state and offer-action
faults, and repeated source actions have separate error and open-identity
requirements. The positive suite leaves those rows open. Phase 3
records the existing identity and precedence controls.
[Registry XML and gap audit](../../gaps/data-device.md) ·
[Existing targeted controls](../../targeted/data-device)

## Clipboard controls

All four additional inputs completed every operation with
`compositor ok`. A separate input connection supplies real key
serials, and all data-device client prefixes replay consistently. The
input connection in the longer transfer has a truncated stderr
prefix. The 512-wide replay of the original ask control still reaches
the frontier bound. Neither result changes the 17 of 27 full clauses.
[Record summaries](../../runs/phase4/data-device/session2-record.tsv) ·
[Replay](../../runs/phase4/data-device/replay.tsv) ·
[Ask retry](../../runs/phase4/data-device/ask-replay-width-512.tsv)

| Control | Recorded result |
| --- | --- |
| [Cross-client transfer](clipboard-focus-and-transfer.wlfz) | The new focused client receives the source's offer, successfully transfers 32,768 bytes through a pipe, and then replaces the version-2 source. That source is cancelled. Clearing also cancels the replacement version-3 source. |
| [Selection before keyboard enter](clipboard-selection-before-keyboard-enter.wlfz) | A preexisting selection is delivered after the destination keyboard enter. See the [ordering deviation](../../divergences/data-device.md#selection-delivered-after-keyboard-enter). |
| [Clear a version-2 source](clipboard-clear-version-two.wlfz) | Clearing without a replacement cancels the version-2 source. See the [version deviation](../../divergences/data-device.md#cancellation-when-clearing-a-version-2-selection). |
| [Focus another surface of one client](clipboard-same-client-focus.wlfz) | The compositor introduces a second offer for the unchanged selection. The XML leaves publication during this focus transition open. |

The clipboard programs use confirmed roundtrips at each focus change
and before resource teardown. Clipboard data and the relation between
a selection publisher and a separately focused subscriber are verified
in the recording. The combined checker models each client's prefix
independently.

## Error and misuse clauses (phase 4, session 4)

Each program puts the virtual pointer or keyboard on a second connection
and follows every request with a roundtrip. Both changes keep the checked
connection's frontier small. With a batched setup, or with the virtual
device on the same connection, the default and 4,096-wide searches hit the
frontier bound and mask the verdict at the target. The verdicts below
come from `--width 1024`
([replay](../../runs/phase4/data-device/s4/replay-w1024.tsv)). The
default-width run is kept for comparison
([replay](../../runs/phase4/data-device/s4/replay.tsv),
[record](../../runs/phase4/data-device/s4/record.tsv)).

| Program | Target op | Outcome |
| --- | ---: | --- |
| [set_selection.drag_source](wl_data_device.set_selection.drag_source.wlfz) | 51 | divergence: a new selection offer, no error ([selection-with-actions](../../divergences/data-device.md#drag-actions-source-set-as-selection)) |
| [start_drag.invalid_grab](wl_data_device.start_drag.invalid_grab.wlfz) | 75 | gap-inconclusive `dataDevice.unobservedGrab`; the source is cancelled after release ([drag admission gap](../../divergences/data-device.md#drag-admission-and-role-fault-overlap)) |
| [start_drag.role](wl_data_device.start_drag.role.wlfz) | 70 | divergence: `wl_surface:0` instead of `wl_data_device.role` ([finding](../../divergences/data-device.md#icon-role-conflict-reported-on-the-surface)) |
| [finish.untimely](wl_data_offer.finish.untimely.wlfz) | 77 | no error, drag completes; replay inconclusive at op 77 (`dataDevice.expiredOffer`, width 32768) since the grab fix ([finding](../../divergences/data-device.md#finish-before-the-drop)) |
| [finish.requests_after_finish](wl_data_offer.finish.requests_after_finish.wlfz) | 86 | no error; replay at the frontier bound even at width 131072 since the grab fix ([finding](../../divergences/data-device.md#requests-after-finish)) |
| [set_actions.invalid_action](wl_data_offer.set_actions.invalid_action.wlfz) | 73 | covered: `clause-error` `wl_data_offer:2` |
| [set_actions.invalid_action_mask](wl_data_offer.set_actions.invalid_action_mask.wlfz) | 73 | covered: `clause-error` `wl_data_offer:1` |
| [set_actions.ask_outside_source_mask](wl_data_offer.set_actions.ask_outside_source_mask.wlfz) | 82 | no error, `action(0)`; divergence at the target (width 32768) since the grab fix ([finding](../../divergences/data-device.md#ask-resolved-outside-the-source-actions)) |
| [wl_data_source.set_actions.timing](wl_data_source.set_actions.timing.wlfz) | 70 | covered: `clause-gap` with error `wl_data_source:0` ([timing gap](../../divergences/data-device.md#timing-violation-error-identity)) |

The three masked drag programs show their deviations in the recordings,
and the checker explains each prefix up to the target. They still do not
meet checker acceptance: the verdict names `dataDevice.invalidGrab` at
op 70 (the `start_drag`), not the target. Suspected cause (untested):
the drag's own `wl_pointer.leave` arrives in the `start_drag` roundtrip.
A branch that schedules it before `start_drag` ends the implicit grab,
so `dataDevice.invalidGrab` stops that branch at op 70. The role program,
which gets no leave, diverges cleanly. One attempt to confirm this
(releasing `wl_pointer` before `start_drag`) only moved the program to
the frontier bound at widths up to 4096, so it was not adopted.

The suspected cause was right: the replay ended the grab on that leave. It now
keeps the grab until the next pointer enter
(`data-device/model-grab-cleared-on-leave`). At width 32768 the
ask-resolution program diverges at its target, and a recorded prefix ending
before op 82 replays consistent. `finish.untimely` names `dataDevice.expiredOffer`
at op 77. `finish.requests_after_finish` still stops at the frontier bound,
even at width 131072.

### Remaining clauses

- `wl_data_device_manager.release.destroy`: needs manager version 4,
  and the registry advertises version 3. Unreachable.

## Named model gaps (phase 4, s4g)

Each program targets one named `dataDevice.*` gap decision that no earlier
recording reached. All seven recordings (six gap tests and one evidence run) are `compositor ok`
([record](../../runs/phase4/data-device/s4g/record.tsv)). Replays use
`replay-final` at `--width 1024`
([replay](../../runs/phase4/data-device/s4g/replay.tsv)). The three
clipboard programs with two `set_selection` requests hit the frontier
bound at 1024. They name their gap at `--width 8192`
([replay](../../runs/phase4/data-device/s4g/replay-w8192.tsv)).

| Program | Target op | Verdict | Compositor at the target |
| --- | ---: | --- | --- |
| [gap-unoffered-mime](gap-unoffered-mime.wlfz) | 52 | `dataDevice.unofferedMime` (1024) | forwards `wl_data_source.send("image/png")` to the source; no error |
| [gap-drag-role-and-grab](gap-drag-role-and-grab.wlfz) | 70 | `dataDevice.dragRoleAndGrab` (1024) | `wl_surface` error 0 (role); the role check wins over the grab check. The error identity matches [the role deviation](../../divergences/data-device.md#icon-role-conflict-reported-on-the-surface) |
| [gap-overlapping-drag](gap-overlapping-drag.wlfz) | 77 | `dataDevice.overlappingDrag` (1024) | ignored: one drag enter whose offer lists the first source's text/plain, not the second source's text/html; no error; the first source is cancelled after release |
| [gap-cancelled-source](gap-cancelled-source.wlfz) | 54 | bound at 1024; `dataDevice.cancelledSource` at 8192 | `offer` on the source cancelled by a NULL clear is ignored: no event, no error |
| [gap-expired-offer](gap-expired-offer.wlfz) | 54 | bound at 1024; `dataDevice.expiredOffer` at 8192 | `receive` on the offer retired by `selection(NULL)` is ignored: no `send`, no error |
| [gap-used-source](gap-used-source.wlfz) | 54 | bound at 1024; `dataDevice.usedSource` at 8192 | resetting the cleared, cancelled source is ignored: no offer, no error |

`gap-used-source` clears the selection before reusing the source. The
direct reuse in [gap-used-source-direct](gap-used-source-direct.wlfz)
sets the source, then sets it again at op 52. The compositor sends
nothing at op 52. The adapter keeps the branch where the first
`set_selection` was not applied, because the client's own `selection`
offer is not attributed to its source. That branch used to leave the
source unused, so the replay was `consistent`. The XML's reuse sentence
("The given source may not be used in any further set_selection or
start_drag requests") does not depend on whether the compositor applied
the request, so an ignored `set_selection` now uses the source too
(`ignoredSelectionUsesSource`), and the replay stops at
`dataDevice.usedSource` at op 52. With the NULL clear, both branches end
in that gap at the target as before. The overlapping
drag sends both `start_drag` requests in one batch, with the virtual
pointer on its own connection. With a fenced second `start_drag`, the
drag's own `wl_pointer.leave` is observed first, and the branch stops at
the grab check.

## Named gaps without programs

- `dataDevice.offerPurpose`: needs a request on an offer still in the
  `announced` phase. `data_offer` and its `selection` or `enter` arrive
  in the same delivery, so no client request can fall between them.
  Unreachable.
- `dataDevice.selectionWithActions`: reached by
  [set_selection.drag_source](wl_data_device.set_selection.drag_source.wlfz).
  The gap requires an error, the compositor sends none, and the verdict
  is the triaged
  [divergence](../../divergences/data-device.md#drag-actions-source-set-as-selection).
  It can never appear as an inconclusive gap against this compositor.
- `dataDevice.afterFinish` and `dataDevice.askActionMismatch`: reached by
  [finish.requests_after_finish](wl_data_offer.finish.requests_after_finish.wlfz)
  and
  [set_actions.ask_outside_source_mask](wl_data_offer.set_actions.ask_outside_source_mask.wlfz).
  Both are masked by `dataDevice.invalidGrab` at the `start_drag`. Both
  gaps require an error and the compositor sends none, so an unmasked
  replay would report a divergence (already triaged), not the gap. Since the
  grab fix the ask-resolution program diverges at its target, as predicted;
  the after-finish program is still at the frontier bound.
- `dataDevice.invalidGrab`: no program stops here since the grab fix. Before
  it, the gap was reached only through the leave schedule that the fix removed.
  A `start_drag` whose serial names a seen press but no live grab still reaches
  it. The release-first program
  [start_drag.invalid_grab](wl_data_device.start_drag.invalid_grab.wlfz) stops
  at `dataDevice.unobservedGrab` instead: the replay matches its serial to no
  press it saw.
