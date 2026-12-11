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
