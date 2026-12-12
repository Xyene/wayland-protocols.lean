# Data device replay triage

A native XDG, seat and data-device slice replayed 519 archived programs
selected by the data-device interfaces, including all 17 targeted
inputs. Counts are per connection prefix. The slice reported 703
consistent, 1,473 inconclusive and five divergent prefixes. The five
divergences were XDG role or serial findings. Four early stops named
unobserved drag admission. The targeted selection prefixes hit the
frontier bound, and the pointer probes encountered an unmodelled
virtual pointer request. Direct archived observations support the
findings below. [Replay output](../runs/phase3-data-device-worker/replay.tsv)

## Drag-actions source set as selection

**Deviation.** The client sent `set_actions(1)` at operation 27, then
`set_selection` with the received keyboard serial at operation 28.
The operation 29 roundtrip received a new offer and a clipboard
selection from it. The next two roundtrips completed without an
error. The source `set_actions` description says, “Attempting to use
the source other than for drag-and-drop will raise a protocol error.”
The model requires a terminal error and leaves its identity open.
[Program](../targeted/data-device/selection-with-actions.wlfz) ·
[Recording](../runs/data-device-review/targeted/data-device/selection-with-actions/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L849)

## Timing violation error identity

**Gap.** Calling `wl_data_source.set_actions(1)` and then
`set_actions(2)` reports `wl_data_source:0` at operation 6.
Both values are valid masks. Error 0 is named `invalid_action_mask`
and the timing rule says this request must be made just once, but
does not identify its error. The invalid-mask control sends 8 and
gets the same number for a different fault. Replay matches the
control with full attribution and the repeated call against its
mandatory-error gap. [Repeat program](../targeted/data-device/source-actions-repeat.wlfz) ·
[Repeat recording](../runs/data-device-review/targeted/data-device/source-actions-repeat/repro.log) ·
[Mask control](../runs/data-device-review/targeted/data-device/source-actions-mask/repro.log)

## Source reuse disposition

**Gap.** The reuse probe gets clipboard offer and cancellation, then
resends the same source at operation 31. The next three roundtrips
receive no error or selection from the reused source. The XML says
an attempt “may send a used_source error,” so the observed refusal is
compatible with that wording. [Program](../targeted/data-device/selection-source-reuse.wlfz) ·
[Recording](../runs/data-device-review/targeted/data-device/selection-source-reuse/repro.log)

## Drag admission and role fault overlap

**Gap.** Sending a keyboard press serial at operation 27 leads to
`wl_data_source.cancelled` on the next delivery. The serial names an
observed event but does not establish the required drag grab. In the
role-conflict probe the icon already has an XDG role and the input
serial is degraded at operation 31. The compositor reports
`wl_surface:0` on operation 32. The role error enum belongs to
`wl_data_device`. The role and grab rules give no precedence or
explicit recipient for this combined-fault request. Additional
pointer drag probes likewise degrade their serials. The touch probe
and released-touch control fail at `wl_seat.get_touch` before the
drag request.
[Keyboard program](../targeted/data-device/keyboard-drag-serial.wlfz) ·
[Keyboard recording](../runs/data-device-review/targeted/data-device/keyboard-drag-serial/repro.log) ·
[Role program](../targeted/data-device/drag-icon-role-conflict.wlfz) ·
[Role recording](../runs/data-device-review/targeted/data-device/drag-icon-role-conflict/repro.log)

## Multiple offer action faults

**Gap.** The native replay matches two corpus errors against the
mandatory `offerActionOverlap` clause combination. Distinct XML
requirements constrain offer kind, destination mask and preferred
action. The checked overlap witnesses in the model establish the
conflicts independently of these recordings. Valid selection
`set_actions(1, 1)` isolates the wrong-offer-kind fault and receives
`wl_data_offer:3`. The separate selection-finish control receives
`wl_data_offer:0`. [Overlap proof and controls](../gaps/data-device.md#clause-overlaps) ·
[Selection actions recording](../runs/data-device-review/targeted/data-device/selection-set-actions/repro.log) ·
[Selection finish recording](../runs/data-device-review/targeted/data-device/selection-finish/repro.log)

## Ask resolved without a new action event

**Corrected model bug.** The old model checked the last delivered
offer action when validating finish, so it would keep seeing ask
after a valid final `set_actions` chose copy or move. The XML says
the client honors the last preferred action for ask after drop.
The model now uses that requested action. This branch has a checked
state theorem and no completed archived probe.
[Proof](../model/Wayland/Proto/DataDeviceInvariants.lean) ·
[Core XML](../../../protocols/wayland/wayland.xml#L726)

## Destination action after resolving a dropped ask

**Deviation.** An ordinary drag advertises copy and ask. The destination
accepts its MIME type and receives action 4. On the operation 42 roundtrip
the destination receives `drop` and `leave`. Its final `set_actions(1, 1)`
at operation 43 gets a new destination `wl_data_offer.action(1)` on the
same offer at operation 44. Finishing the copy also delivers
`wl_data_source.dnd_finished`. The XML says, “This event will no longer
be emitted after wl_data_device.drop happened on the drag-and-drop
destination”. The rule is for the destination offer event. The
source-side `action(1)` in the same roundtrip is expected for an ask.

The Phase 3 observer accepted the destination event and overwrote its
selected action after the drop. The corrected observer refutes this
delivery once the offer records a drop. The theorem
`Wayland.DataDevice.destinationActionStopsAtDrop` checks the effect
of a drop on destination action delivery and checks that the guard
still admits source action delivery. The axiom audit reports
`[propext, Classical.choice, Quot.sound]`. Combined replay confirms the
ordinary setup through action negotiation and remains inconclusive on
the whole recording at the frontier width bound. The recorded order
and offer identity establish the deviation directly.
[Standalone program](../generated/data-device/ask-finish-preferred-action.wlfz) ·
[Recording](../runs/phase4/data-device/generated/data-device/ask-finish-preferred-action/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L718)

## Selection delivered after keyboard enter

**Deviation.** The source client publishes a nonempty clipboard selection
at operation 29, confirmed by its offer and selection at operation 30.
The destination creates its keyboard and data device before committing
its first mapped surface. The operation 52 roundtrip on the destination
delivers `wl_keyboard.enter` at stderr row 263, then introduces the
clipboard offer and delivers `wl_data_device.selection` at row 267.
The source receives its keyboard leave on operation 53. No replacement
selection request occurs between publication and the focus transfer.
The XML says, “The selection event is sent to a client immediately
before receiving keyboard focus and when a new selection is set while
the client has keyboard focus.” The longer transfer control delivers
the same order and then reads the 32,768 bytes from that offer.
[Standalone program](../generated/data-device/clipboard-selection-before-keyboard-enter.wlfz) ·
[Recording](../runs/phase4/data-device/generated/data-device/clipboard-selection-before-keyboard-enter/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L1058)

## Cancellation when clearing a version-2 selection

**Deviation.** A client binds data-device manager version 2, sets its
only source, and receives a clipboard offer at operation 30. A fresh
key serial authorizes `set_selection(NULL)` at operation 38. The next
roundtrip delivers `wl_data_source.cancelled` for that source at stderr
row 183 and then `selection(NULL)`. No second source exists in the
program. The XML says, “For objects of version 2 or older,
wl_data_source.cancelled will only be emitted if the data source was
replaced by another data source.” A separate transfer control replaces
a version-2 source with another source and observes cancellation.
[Standalone program](../generated/data-device/clipboard-clear-version-two.wlfz) ·
[Recording](../runs/phase4/data-device/generated/data-device/clipboard-clear-version-two/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L833)

Both isolated programs replay consistently. The checker accepts the
requests and ordered data-offer announcements. Checking the two event
rules also needs shared clipboard ownership and the cause of a
cancellation across connections. The recorder supplies those facts for
these controlled sessions, while the connection-local model allows
unobserved changes initiated by other clients.
[Combined replay](../runs/phase4/data-device/replay.tsv)

### Checker status after the ordering checks

Both deviations are now checker divergences. The data-device projection
keeps, per device, whether a selection arrived since the seat's last
keyboard enter or leave, and refutes a `wl_keyboard.enter` on a seat whose
existing device has not seen one. In the standalone program the
destination's own first enter after mapping already diverges; a prefix
ending before the map replays consistent. Other connections cannot make
this enter legal, because the XML requires the selection immediately
before it.

A cancelled selection source of version 2 or older (not a drag source)
now owes a replacement: until the seat's next keyboard enter or leave, a
`selection(NULL)` to the client while it holds keyboard focus is refuted,
and a non-null selection discharges it. A replacement by another client
while this client is focused would arrive as a non-null selection, so
only a clear is refuted. The program was fenced with a roundtrip after
every request (the unfenced version stayed at the frontier width bound)
and now creates its data device after keyboard focus, so the keyboard
enter check does not fire first. It diverges, and a prefix ending before
the clear replays consistent. `wl_data_device.set_selection.unset`
already expected no `cancelled` for a version-2 source. One ordering is
not covered: if a replacing selection reached the client before the
cancellation, a later legitimate clear would be refuted. The recorded
compositor sends the cancellation first.

The keyboard-enter check makes every program that creates a data device
before its client gains focus diverge at that enter. Seven generated
programs whose targets are other clauses (the four used/expired/cancelled/
unoffered gap programs, the direct reuse control, the drag-source
selection and the version-2 clear) now create their device after focus;
they reach the same named gaps as before. The same-client focus program
exercises this ordering on purpose and diverges at its first enter, which
masks its later gap. The focus-transfer program stops at the frontier
width bound, also at width 32,768.

The check also demands a fresh selection before an enter that follows a
leave within the same client. The same-client focus gap treats that case
as open in the XML, so this is stricter than intended. No recorded
verdict depends on it, because every affected trace already fails at its
first enter.
[Model](../model/Wayland/Proto/DataDeviceReplay.lean) · [Program](../generated/data-device/clipboard-clear-version-two.wlfz) · [Replay](../runs/phase4/s5/generated-s5.tsv)

## Selection publications within a client

**Gap.** A second surface of the same client gains keyboard focus on
operation 44. That roundtrip delivers leave and enter on the same
keyboard and introduces a fresh offer for the unchanged clipboard
source. The XML says, “Switching surface with keyboard focus within
the same client doesn't mean a new selection will be sent.” Both
offers can be retired normally after the second enter. This control
records the compositor's choice to reissue the offer.
[Program](../generated/data-device/clipboard-same-client-focus.wlfz) ·
[Recording](../runs/phase4/data-device/generated/data-device/clipboard-same-client-focus/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L1062)

## Icon role conflict reported on the surface

**Deviation.** The origin `xdg_toplevel` surface is passed as the drag
icon at operation 70, with the serial of the first recorded button press
of an active implicit grab (the pointer is held over the surface by a
virtual pointer on a second connection). The compositor answers with
`wl_display.error` on the `wl_surface`, code 0. The checker reports a
divergence at the target; the highest explained request is operation 68.
The XML says, “If the icon surface already has another role, it raises a
protocol error,” and defines `wl_data_device.error.role` for it.
[Program](../generated/data-device/wl_data_device.start_drag.role.wlfz) ·
[Recording](../runs/phase4/data-device/s4/generated/data-device/wl_data_device.start_drag.role/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L955)

## Finish before the drop

**Deviation.** A client drags its own `text/plain` source over its own
surface, sets copy as its action and accepts the MIME type. Before the
button is released it sends `wl_data_offer.finish` at operation 77. The
next roundtrip delivers `wl_data_source.dnd_finished`, a data-device
`leave`, `selection(NULL)` and `wl_data_source.cancelled`; no error
arrives. The `invalid_finish` entry reads “finish request was called
untimely”. The combined replay explains the prefix through operation 76.
The verdict is inconclusive, not a divergence: it names
`dataDevice.invalidGrab` at operation 70. The suspected (untested) cause
is a branch in which the drag's own pointer `leave`, delivered in the
`start_drag` roundtrip, ends the grab before `start_drag` is processed.
The XML basis is the `invalid_finish` entry summary only. The `finish`
description names errors for finish after a NULL accept or with no
action, and calls finish the notice that the destination “successfully
finished the drag-and-drop operation”. It does not separately forbid
finish before the drop.
[Program](../generated/data-device/wl_data_offer.finish.untimely.wlfz) ·
[Recording](../runs/phase4/data-device/s4/generated/data-device/wl_data_offer.finish.untimely/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L583)

## Requests after finish

**Deviation.** A dropped copy is received and finished at operation 84,
and `dnd_finished` and `cancelled` arrive. `receive` on the same offer at
operation 86 is accepted and the roundtrip at operation 87 completes. The
XML says, “It is a client error to perform other requests than
wl_data_offer.destroy after this one.” It names no error code. The replay
is masked the same way (`dataDevice.invalidGrab` at operation 70) as the
untimely finish.
[Program](../generated/data-device/wl_data_offer.finish.requests_after_finish.wlfz) ·
[Recording](../runs/phase4/data-device/s4/generated/data-device/wl_data_offer.finish.requests_after_finish/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L659)

## Ask resolved outside the source actions

**Deviation.** The source offers copy and ask (`source_actions(5)`), the
destination prefers ask, and both sides receive `action(4)` before the
drop. After `drop`, `set_actions(move, move)` at operation 82 is answered
with `action(0)` on the source and the offer and no error. The XML says,
“If the preferred action is not in the wl_data_offer.source_actions mask,
an error will be raised.” The replay is masked the same way
(`dataDevice.invalidGrab` at operation 70).
[Program](../generated/data-device/wl_data_offer.set_actions.ask_outside_source_mask.wlfz) ·
[Recording](../runs/phase4/data-device/s4/generated/data-device/wl_data_offer.set_actions.ask_outside_source_mask/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L695)

## Named-gap programs (phase 4, s4g)

None of the named-gap programs diverges. Two of them add evidence to
existing gap entries:

- [gap-used-source](../generated/data-device/gap-used-source.wlfz) adds
  evidence to [source reuse disposition](#source-reuse-disposition). The
  client sets a source, clears with NULL (the source is cancelled), then
  sets the source again at op 54. Neither a selection nor an error
  follows. The replay names `dataDevice.usedSource` at `--width 8192`.
- [gap-drag-role-and-grab](../generated/data-device/gap-drag-role-and-grab.wlfz)
  adds evidence to
  [drag admission and role fault overlap](#drag-admission-and-role-fault-overlap).
  An enter serial is sent with the toplevel as icon. The compositor
  raises `wl_surface` error 0 at op 70. The replay names
  `dataDevice.dragRoleAndGrab`.

### Implicit grab cleared on leave (model)

The replay's input projection ended a seat's pointer grab on `wl_pointer.leave`.
A successful `start_drag` sends that leave to the origin in the same roundtrip,
so a schedule that delivers it before `start_drag` is processed left no active
grab. Every drag program then stopped at `dataDevice.invalidGrab` on the
`start_drag`. A leave releases no button, so the grab now persists until the
next pointer enter. After the fix
`wl_data_offer.set_actions.ask_outside_source_mask` diverges at its target
(`data-device/ask-resolution-outside-source-actions`), and a prefix ending
before op 82 replays consistent. Key: `data-device/model-grab-cleared-on-leave`.
[Projection](../model/Wayland/Replay.lean)
