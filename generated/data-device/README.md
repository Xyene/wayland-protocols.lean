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
