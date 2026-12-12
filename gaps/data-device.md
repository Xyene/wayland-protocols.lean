# Core data device gaps

The model uses the current workspace `wayland.xml`. The archived Sway
registry advertises data device manager version 3. The model also
includes the version-4 manager release and retains distinct manager,
device, source, and server-created offer resources.

## Source use and selection

`wl_data_device.set_selection` says the request “asks the compositor”
and names a serial “of the event that triggered this request.” It
leaves the admissible event types, seat and focus constraints,
freshness, and disposition of an ineligible request open. The replay
retains both applying and refusing a selection, and the applying
branch writes the shared per-seat clipboard slot and enqueues
cancellation for a displaced live source. A source cancelled by the
compositor loses its slot if it still owns it. Versions 1 and 2 limit
`cancelled` to replacement by another source, so clearing one of those
sources has no modelled cancellation obligation.

The client may use a source only once. Both `set_selection` and
`start_drag` say an attempt to reuse it “may send a used_source
error.” The archived reuse probe first exports its MIME type and sees
the selection, then clears and observes the old source cancelled.
Sending the old source again gets neither a new offer nor a protocol
error through the recorded syncs. The XML permits an unspecified
refusal. A request that uses a source configured for drag actions as
the clipboard selection is stronger. The XML expressly requires an
error, and the archived client receives a selection. [Reuse probe](../targeted/data-device/selection-source-reuse.wlfz) ·
[Error finding](../divergences/data-device.md#drag-actions-source-set-as-selection) ·
[Core XML](../../../protocols/wayland/wayland.xml#L995)

The lifetime of a selection offer ends when its client loses keyboard
focus. A keyboard leave followed by enter on another surface of the
same client does not require a new offer. The headless control in this
case sees a fresh offer for the unchanged selection. The connection-local
adapter expires an offer when a new selection or null is delivered.
It needs a cross-client focus observation to distinguish loss of client
focus from a same-client focus transfer. A separate headless transfer
observes keyboard leave on the publisher, an offer on the subscriber and
32,768 bytes transferred. Clipboard file contents and file descriptor
lifetime are outside the projection.
[Same-client focus](../generated/data-device/clipboard-same-client-focus.wlfz) ·
[Cross-client transfer](../generated/data-device/clipboard-focus-and-transfer.wlfz)

## Drag admission and completion

The draft ties pointer admission to the first recorded press in the
current implicit grab, and touch admission to an observed touch-down
serial on a currently active contact on that seat and origin surface.
A numeric serial alone gives weaker evidence. The archived pointer
programs degrade their event-derived serials, and the touch programs
stop at the missing seat capability. The keyboard probe supplies a
real key serial and receives source cancellation. The XML requires a
matching implicit grab but leaves cancellation, refusal and errors
open for ineligible requests. It also leaves role grant ordering open
when the grab predicate fails and an icon already has another role.
[Keyboard recording](../runs/data-device-review/targeted/data-device/keyboard-drag-serial/repro.log) ·
[Touch recording](../runs/data-device-review/targeted/data-device/touch-drag/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L937)

The finish guards use a dropped offer, a non-null MIME type and a
final copy or move action. In the post-drop ask case, the last
`set_actions` preferred value resolves the ask without a new
`wl_data_offer.action` event. Which code applies to invalid
post-finish requests is open. The rules project descriptor delivery
and cross-client drop completion to observations and requirements on
a known local source. The archived pre-drop finish and receive-after-
finish probes skip those requests after failing to obtain a data
offer. [Finish recording](../runs/data-device-review/targeted/data-device/drag-finish-before-drop/repro.log) ·
[Receive recording](../runs/data-device-review/targeted/data-device/drag-receive-after-finish/repro.log) ·
[Core XML](../../../protocols/wayland/wayland.xml#L647)

## Clause overlaps

- `sourceFaultOverlapReachable` creates a version-3 source, sets mask
  1 and then supplies mask 8. Both the mask and timing clauses apply.
  The invalid mask has an error identity and the once-only clause
  requires an error with unspecified identity. The XML supplies no
  precedence. The targeted controls independently isolate both
  predicates.
- `selectionActionOverlapReachable` observes a valid selection offer
  then submits `set_actions(8, 2)`. The wrong offer-kind, invalid mask
  and invalid preferred-action clauses all hold. These three pairs can
  conflict; their selected error identity is open.
- `askActionOverlapReachable` observes a drag offer with a source mask
  of copy and ask, a selected ask action and a drop. A final
  `set_actions(8, 2)` violates the destination mask, preferred action
  and source mask. Each pair is reachable. The two mask enum errors
  and the unspecified error identity for ask can compete.
- `selectionAndAskDisjoint` proves the remaining pair disjoint. A
  selection offer cannot simultaneously be a dropped ask offer.
- `dragRoleAndGrab` is an unsupported ordering between role validation
  and failed or unobserved grab admission. The control reports a role
  diagnostic with a degraded serial. It does not isolate valid-grab
  role validation.

For the source and offer action overlaps a terminal error remains
mandatory. Error attribution within each explicit single-fault
clause follows the XML enum. [Proofs](../model/Wayland/Proto/DataDeviceInvariants.lean) ·
[Mask control](../targeted/data-device/source-actions-mask.wlfz) ·
[Timing control](../targeted/data-device/source-actions-repeat.wlfz)

## Named-gap recordings (phase 4, s4g)

These headless recordings show how the compositor resolves the XML-open
cases.

- **Unlisted MIME type (`unofferedMime`).** `receive("image/png")` on a
  text/plain selection offer is forwarded to the source as `send`.
- **Expired offer (`expiredOffer`).** `receive` on an offer retired by
  `selection(NULL)` is dropped silently.
- **Cancelled source (`cancelledSource`).** `offer` on a version-3
  source cancelled by a NULL clear is dropped silently.
- **Source reuse (`usedSource`).** Setting that cleared source again
  produces no selection and no error. This matches the earlier reuse
  probe.
- **Overlapping drag (`overlappingDrag`).** A second `start_drag` with
  the same press serial, sent before any reply, is ignored. The first
  drag proceeds.
- **Role and grab faults (`dragRoleAndGrab`).** An enter serial with a
  toplevel as icon raises the role error on `wl_surface` (code 0), so
  the role check precedes the grab check.

[Programs](../generated/data-device/README.md#named-model-gaps-phase-4-s4g)
