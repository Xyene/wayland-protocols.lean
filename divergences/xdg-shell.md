# Headless replay results

The replay compares programs recorded on sway `9912109a` with wlroots
`42c5c04d` against the checked-in XML. Each program link points to the
input. Its trace is at `runs/pilot/<program without .wlfz>/repro.log`.
The complete diagnostic stream is `runs/pilot-final-replay.tsv`.
An error is identified by recipient, interface and code. Indices below
are zero-based program operations.

## Sway deviations

### D1. Invalid configure serial on the wrong interface

`xdg_surface.ack_configure` says “Acking a configure event that was never
sent raises an invalid_serial error” and says a duplicate or superseded
serial “will raise an invalid_serial error.” `invalid_serial` is
`xdg_surface:4`. sway sent `xdg_wm_base:4` (`invalid_surface_state`)
with `wrong configure serial`. The wire code happens to be 4 on both
interfaces. [Duplicate-serial control, op 13](../targeted/ack-twice.wlfz)

The corpus also reproduced this on [0010, op 55](../programs/0010.wlfz),
[0015, op 85](../programs/0015.wlfz), [0019, op 83](../programs/0019.wlfz),
[0021, op 81](../programs/0021.wlfz), [0026, op 83](../programs/0026.wlfz),
and [0061, op 42](../programs/0061.wlfz).

### D2. Already-constructed surface reports a role mismatch

The `xdg_surface` interface says “The wl_surface for any given
xdg_surface can have at most one role,” with `xdg_surface.already_constructed`
(code 2) defined as “Surface was already constructed.” The model applies
that enum to duplicate role constructors while the role object exists.
sway reports `xdg_wm_base:0` with `role object still exists` for a
second constructor of the **same** role.
[Duplicate toplevel, op 10](../targeted/double-role.wlfz)

The corpus reproduced the toplevel case in [0001, op 67](../programs/0001.wlfz)
and [0007, op 57](../programs/0007.wlfz), and the popup case in
[0056, op 34](../programs/0056.wlfz).

### D3. Attach before the first configure

The `xdg_surface` description says “any attempts by a client to attach or
manipulate a buffer prior to the first xdg_surface.configure call must also
be treated as errors.” Its `unconfigured_buffer` entry describes
“Attaching a buffer to an unconfigured surface.” After attaching a non-null
buffer before any commit or configure, sway completed the roundtrips and
sent no error. Adding the buffered commit caused sway to send the
expected `xdg_surface:3`, which locates the check at commit in these
traces. [Attach only, op 10](../targeted/early-attach.wlfz) · [Attach and commit](../targeted/early-commit.wlfz)

### D4. Child grab without a parent grab

`xdg_popup.grab` says “If the parent is a popup that did not take an
explicit grab, an error will be raised.” The code remains a
[protocol gap](../gaps/xdg-shell.md#noparentgrab). sway completed both roundtrips
without any protocol error after the child asked for a grab using a
received key-press serial. [Keyboard probe, op 38](../targeted/grab-child-key.wlfz)

The same missing error was reported in [pointer probe, op 41](../targeted/grab-child-valid.wlfz)
and [serial-zero probe, op 31](../targeted/grab-no-parent-grab.wlfz). The
pointer probe also received a `popup_done` for the **parent** after the
outside click, and its pointer serial was unavailable. The keyboard probe
isolates the parent-grab requirement more cleanly.

### D5. Create a base with a pending buffer

The `xdg_surface` description says “Creating an xdg_surface from a
wl_surface which has a buffer attached or committed is a client error.”
The code remains a [protocol gap](../gaps/xdg-shell.md#bufferedbase). sway completed
both roundtrips after creating the base for a surface with an uncommitted
non-null attach. Committing the buffer first triggers a protocol error.
[Pending attachment, op 9](../targeted/pending-buffer-base.wlfz) · [Committed-buffer control](../targeted/current-buffer-base.wlfz)

### D6. Recreate the base of a permanently roled surface

`xdg_wm_base.get_xdg_surface` says “It is illegal to create an xdg_surface
for a wl_surface which already has an assigned role and this will result
in a role error.” Core `wl_surface` says “Destroying the role object does
not remove the role from the wl_surface.” After destroying the toplevel
role object and the first base, sway accepted a second base on the same
`wl_surface` through two roundtrips. Another run created a popup on that
base and received its initial popup and base configures. With the first
base still alive, sway rejected the role change with `xdg_wm_base:0`.
[Recreate base, op 12](../targeted/role-permanence.wlfz) · [Switch to popup, op 24](../targeted/role-switch.wlfz) · [Retained-base control](../targeted/role-switch-live-base.wlfz)

### D7. Topmost checks skip same-toplevel siblings

The `xdg_popup` description says “A newly created xdg_popup will be
stacked on top of all previously created xdg_popup surfaces associated
with the same xdg_toplevel.” `xdg_popup.destroy` says “If this xdg_popup
is not the "topmost" popup, the xdg_wm_base.not_the_topmost_popup
protocol error will be sent.” The error enum also describes a client
that “tried to map or destroy a non-topmost popup.” sway accepts the
older sibling's destroy while a newer mapped sibling remains. It also
accepts the older sibling's first buffered commit after both
constructors have run. This latter comparison reads the enum's mapping
condition together with the creation-order stacking rule. The nested
control reports `xdg_wm_base:2` when destroying an ancestor first.
[Destroy older sibling, op 37](../targeted/sibling-order.wlfz) · [Map older sibling, op 29](../targeted/map-older-sibling.wlfz) · [Nested control](../targeted/nested-order.wlfz)

### D8. Grab after a popup has been mapped and then unmapped

`xdg_popup.invalid_grab` describes a client that “tried to grab after
being mapped.” The model applies this to any prior map of the same role
object. sway rejects a grab while mapped with `xdg_popup:0`. After a
null-buffer commit unmaps the popup, sway completes two roundtrips
following the grab without error or `popup_done`. This comparison
depends on reading “after being mapped” as a lifetime condition.
[After unmap](../targeted/grab-after-unmap.wlfz) · [Still mapped control](../targeted/late-grab.wlfz)

### D9. Initial configure under an unmapped toplevel

The `xdg_surface` description says that following the initial bufferless
commit “The compositor will reply with initial wl_surface state such as
wl_surface.preferred_buffer_scale followed by an xdg_surface.configure
event.” `xdg_popup` requires the parent to map before the popup maps.
The model allows the initial bufferless configure handshake to precede
that mapping precondition. sway sent neither popup nor base configure
after the child's bufferless commit. In a follow-up with an extra wait
and roundtrip, sway still sent neither. On mapping the toplevel it sent
the popup's `popup_done`. The negative event finding is bounded by the
trace and the completed roundtrips. The XML gives no fixed time deadline.
[Initial commit, op 16](../targeted/unmapped-parent.wlfz) · [Map parent later, op 16](../targeted/unmapped-parent-then-map.wlfz)

### D10. Child of a dismissed grabbing popup receives no dismissal

`xdg_popup.grab` says “If the parent is a grabbing popup which has
already been dismissed, this popup will be immediately dismissed.”
The `xdg_popup` description says dismissal sends `popup_done`. The
program requests P's grab after a key press, maps P, dismisses it with an
outside click, creates Q with P as parent, then requests Q's grab with a
second key-press serial. sway
sent P's `popup_done` and completed the roundtrips without Q's
`popup_done` or an error. The replay projects P's initial grab as
admitted because it had a matching input event and sway did not
immediately dismiss P. The wire has no affirmative grab acknowledgement,
so this finding depends on that inference. [Program](../targeted/grab-child-after-dismiss.wlfz)

## Protocol gaps

Each replay `GAP` maps to the matching [XML and probe in the XDG gap report](../gaps/xdg-shell.md).
The corpus and targeted counts below are by occurrence, which includes
multiple programs testing the same state and request. The three
`noParentGrab` and the pending-buffer `bufferedBase` occurrences also
report a missing **mandatory** error and are included in the sway
deviations above.

| Gap | Occurrences | Additional corpus instances |
| --- | ---: | --- |
| [`bufferedBase`](../gaps/xdg-shell.md#bufferedbase) | 2 | |
| [`secondBase`](../gaps/xdg-shell.md#secondbase) | 1 | |
| [`baseOnlyDestroy`](../gaps/xdg-shell.md#baseonlydestroy) | 1 | |
| [`cyclicParent`](../gaps/xdg-shell.md#cyclicparent) | 1 | |
| [`rolelessParent`](../gaps/xdg-shell.md#rolelessparent) | 3 | |
| [`missingParent`](../gaps/xdg-shell.md#missingparent) | 1 | |
| [`unmappedParent`](../gaps/xdg-shell.md#unmappedparent) | 1 | |
| [`parentEnds`](../gaps/xdg-shell.md#parentends) | 7 | [0003, op 89](../programs/0003.wlfz) |
| [`grabAgain`](../gaps/xdg-shell.md#grabagain) | 1 | |
| [`grabNotTop`](../gaps/xdg-shell.md#grabnottop) | 2 | |
| [`noParentGrab`](../gaps/xdg-shell.md#noparentgrab) | 3 | |
| [`nullParentGrab`](../gaps/xdg-shell.md#nullparentgrab) | 6 | [0005, op 48](../programs/0005.wlfz), [0046, op 46](../programs/0046.wlfz), [0066, op 49](../programs/0066.wlfz), [0071, op 46](../programs/0071.wlfz), [0077, op 49](../programs/0077.wlfz) |
| [`invalidGrabSerial`](../gaps/xdg-shell.md#invalidgrabserial) | 3 | |
| [`repositionUnmapped`](../gaps/xdg-shell.md#repositionunmapped) | 1 | |
| [`dismissedPopup`](../gaps/xdg-shell.md#dismissedpopup) | 3 | |
| [`degenerateAnchor`](../gaps/xdg-shell.md#degenerateanchor) | 2 | |
| [`popupReconfigure`](../gaps/xdg-shell.md#popupreconfigure) | 2 | |

## Model bugs and limits of the record

The initial comparison treated a `10×0` anchor rectangle as necessarily
incomplete. The XML leaves “non-zero” unclear, and the `0×0` control
does receive the expected invalid-positioner error. The model now
returns [`degenerateAnchor`](../gaps/xdg-shell.md#degenerateanchor) when exactly one
dimension is zero. This resolved one false conformance claim. The
model also now cancels obsolete configure obligations after a popup
is dismissed or its object is destroyed, while preserving comparisons
already supported by completed roundtrips.

The two `WEAK_ERROR` records are destructor controls. The numeric
codes match `wl_surface.defunct_role_object` (4) and
`xdg_surface.defunct_role_object` (6), respectively. The reporting
proxy is unavailable in the client trace. [Core destructor](../targeted/live-core-role.wlfz) · [XDG destructor](../targeted/live-xdg-role.wlfz)

`COVERAGE` means a connection could only be checked through the prefix
with enough evidence. Reasons include trimmed log prefixes, unresolved
wire IDs, raw requests, unconfirmed syncs and effects outside the model.
A wire ID can be reused after deletion, so the decoder tracks object
incarnations. `RETIRED_EVENT` would indicate delivery in the log after
the modeled destructor, with possible earlier server send time. No such
delivery was recorded. The retirement check can only see dispatched
events because a client library may discard messages for a destroyed proxy.
Programs in [skipped.txt](../skipped.txt) were excluded by the compositor
summary.
