# XDG shell conformance triage

The archived headless recordings use sway `9912109a` and wlroots
`42c5c04d`. Operation indices are zero-based. The frontier checker
distinguishes a prefix with an explanation from an exhausted search and
from a prefix it can rule out. The finding classifications also use the
XML and, where indicated, a direct comparison with complete recordings.
A confirmed same-connection sync can disprove a mandatory terminal error
when the offending request went out. Deferred configure output has no
fixed deadline in the XML. [Pilot replay](../runs/pilot-final-replay.tsv) ·
[Initial frontier replay](../runs/phase3-conformance-targeted-final.tsv) ·
[Final combined controls](../runs/phase3-final-xdg-controls/) ·
[Focused controls](../runs/phase3-final-xdg-focused/) ·
[Wayland sync](../../../protocols/wayland/wayland.xml#L37)

| Finding | Pilot diagnostic on primary control | Final replay on primary control | Triage |
| --- | --- | --- | --- |
| [D1](#d1-invalid-configure-serial-on-the-wrong-interface) | Wrong error | Focused divergence, combined width bound | Deviation |
| [D2](#d2-already-constructed-surface-reports-a-role-mismatch) | Wrong error | Focused divergence, combined width bound | Deviation |
| [D3](#d3-attach-before-the-first-configure) | Missing error | Focused divergence, combined width bound | Deviation |
| [D4](#d4-child-grab-without-a-parent-grab) | Missing error | Focused virtual-keyboard metadata boundary, combined width bound | Deviation confirmed directly from the archived request and barriers |
| [D5](#d5-create-a-base-with-a-pending-buffer) | Missing error | Focused divergence, combined width bound | Deviation. Error identity remains a gap |
| [D6](#d6-recreate-the-base-of-a-permanently-roled-surface) | Missing error | Focused divergence for base recreation, combined width bound | Deviation |
| [D7](#d7-topmost-checks-skip-same-toplevel-siblings) | Missing error | Inconclusive at width bound | Destroy deviation confirmed directly from the record. Mapping case remains open |
| [D8](#d8-grab-after-a-popup-has-been-mapped-and-then-unmapped) | Missing error | Inconclusive at width bound | Gap in grab lifetime |
| [D9](#d9-initial-configure-under-an-unmapped-toplevel) | Missing configure | Consistent | Gap in configure timing |
| [D10](#d10-child-of-a-dismissed-grabbing-popup-receives-no-dismissal) | Missing dismissal | Combined consistent with a replayable witness | Gap in observable grab admission and dismissal timing |

The final combined sweep rejects seven more recorded manager errors with
code 4 at repeat acknowledgements (`00327`, `00521`, `00629`, `01310`,
`01473`, `02439`, and `03347`) and one manager role error at a repeated
toplevel constructor (`00495`). Six of these prefixes were consistent at
the fourth batch and two stopped at later workspace object resolution.
Earlier processing could explain an error with an open version-1 or
version-2 SHM pool error identity. That interpretation now requires a
compatible reporting interface. The fixtures below remain the smaller
controls for these two findings. [First rejecting observations](../runs/phase3-final-divergence-changes.txt)

## Recorded deviations

### D1. Invalid configure serial on the wrong interface

`xdg_surface.ack_configure` says that duplicate and superseded serials
“will raise an invalid_serial error.” `invalid_serial` is
`xdg_surface:4`. The request at operation 13 reused the serial from the
first acknowledgement. Sway sent `xdg_wm_base:4` at operation 14,
which denotes `invalid_surface_state` and names a different reporting
object. [XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L589) ·
[Program](../targeted/ack-twice.wlfz) · [Recording](../runs/pilot/targeted/ack-twice/repro.log)

### D2. Already-constructed surface reports a role mismatch

The `xdg_surface.already_constructed` entry describes a surface that
“was already constructed.” `xdg_wm_base.role` describes a surface
that “has another role.” At operation 10 the client sent a second
`get_toplevel` on the same base while its toplevel still existed. Both
constructors request the same role identity. Sway reported
`xdg_wm_base:0` with `role object still exists`. A request that
simultaneously conflicts with a different permanent role or an
incomplete positioner is covered separately by the constructor overlap
audit. [Base errors](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L459) ·
[Manager errors](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L43) ·
[Program](../targeted/double-role.wlfz) · [Recording](../runs/pilot/targeted/double-role/repro.log) ·
[Overlap audit](../gaps/xdg-shell-overlaps.md)

### D3. Attach before the first configure

The `xdg_surface` description says that attempts to “attach or
manipulate a buffer prior to the first xdg_surface.configure call must
also be treated as errors.” The client attached a non-null buffer at
operation 10 before any commit or configure. Both subsequent roundtrips
completed without error. The buffered-commit control reported
`xdg_surface:3`. Its error explains the control even though the
recording does not identify when the compositor first detected the
invalid attachment. [XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L431) ·
[Attach-only program](../targeted/early-attach.wlfz) ·
[Attach-only recording](../runs/pilot/targeted/early-attach/repro.log) ·
[Buffered-commit recording](../runs/pilot/targeted/early-commit/repro.log)

### D4. Child grab without a parent grab

`xdg_popup.grab` says “If the parent is a popup that did not take an
explicit grab, an error will be raised.” The keyboard recording shows a
key press on the requested seat at operation 25. The parent popup made
no grab request. The child used the received press serial at operation
38, and both roundtrips completed without error. This establishes the
deviation directly from the archived exchange. Focused replay reaches
an opaque keymap-contents boundary before the child request. The
XML leaves the error's identity open. The pointer and serial-zero
variants give weaker evidence of serial validity. [XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L1325) ·
[Keyboard program](../targeted/grab-child-key.wlfz) ·
[Keyboard recording](../runs/pilot/targeted/grab-child-key/repro.log) ·
[Error-identity gap](../gaps/xdg-shell.md#noparentgrab) ·
[Serial-zero gap program](../generated/xdg-shell/gap-no-parent-grab.wlfz) ·
[Recording](../runs/phase4/xdg-shell/s4g/generated/xdg-shell/gap-no-parent-grab/repro.log)

### D5. Create a base with a pending buffer

The `xdg_surface` description says “Creating an xdg_surface from a
wl_surface which has a buffer attached or committed is a client error.”
The client sent a non-null `attach` followed by `get_xdg_surface`
before any commit. After the constructor at operation 9, both same-client
roundtrips completed without error. The committed-buffer control
reported `xdg_wm_base:3`. The error is mandatory, while its identity
is unspecified. [XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L431) ·
[Pending attachment program](../targeted/pending-buffer-base.wlfz) ·
[Pending recording](../runs/pilot/targeted/pending-buffer-base/repro.log) ·
[Committed recording](../runs/pilot/targeted/current-buffer-base/repro.log)

### D6. Recreate the base of a permanently roled surface

The `get_xdg_surface` request says that creation for a surface which
“already has an assigned role” will result in a role error. Core
`wl_surface` says “Destroying the role object does not remove the role
from the wl_surface.” After destroying the first toplevel and XDG base,
the client created a second base for the same `wl_surface` at operation
12. Both roundtrips completed without error. A follow-up trace shows an
initial popup configure on a recreated base. The smaller base-recreation
trace establishes the deviation. [XDG XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L83) ·
[Core XML](../../../protocols/wayland/wayland.xml#L1493) ·
[Program](../targeted/role-permanence.wlfz) ·
[Base recreation recording](../runs/pilot/targeted/role-permanence/repro.log) ·
[Role switch recording](../runs/pilot/targeted/role-switch/repro.log)

### D7. Topmost checks skip same-toplevel siblings

The `xdg_popup` description stacks a newly created popup above earlier
ones associated with the same toplevel. Its destructor requires
`xdg_wm_base.not_the_topmost_popup` when destroying a popup below the
top. Both sibling popups in the control completed their configure and
buffered-commit handshakes. The newer one stayed alive and neither
received `popup_done`. The older popup's destroy at operation 37 was
followed by two completed roundtrips with no error. This establishes the
destructor deviation directly from the record despite the frontier
width cap. The nested control reports `xdg_wm_base:2` when the client
tries to destroy an ancestor first. [Stacking and destructor XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L1267) ·
[Sibling program](../targeted/sibling-order.wlfz) ·
[Sibling recording](../runs/pilot/targeted/sibling-order/repro.log) ·
[Nested recording](../runs/pilot/targeted/nested-order/repro.log)

A companion trace completes the older sibling's first buffered commit
after creating a newer sibling with no initial commit. The trace
establishes that the buffered request was processed. Whether the older
popup was mapped at that point and when the newer sibling enters the
mapping stack remain open in this comparison. [Error enum](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L43) ·
[Mapping control](../runs/pilot/targeted/map-older-sibling/repro.log)

## Open protocol cases

### D8. Grab after a popup has been mapped and then unmapped

`xdg_popup.invalid_grab` describes a popup that “tried to grab after
being mapped.” The test maps and then unmaps the popup with a null buffer,
receives a new key-press serial, and requests a grab at operation 38.
Both roundtrips complete with no error. “After being mapped” can refer to
any past mapping of the role object or to the current map cycle. The
control sends a grab while the popup is still mapped and reports
`xdg_popup:0`. The remap probe received a second initial configure,
which matters if the allowed grab window starts again each cycle. [XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L1276) ·
[After-unmap recording](../runs/pilot/targeted/grab-after-unmap/repro.log) ·
[Mapped control](../runs/pilot/targeted/late-grab/repro.log) ·
[Remap recording](../runs/pilot/targeted/popup-remap/repro.log)

### D9. Initial configure under an unmapped toplevel

The `xdg_surface` description says the compositor “will reply with
initial wl_surface state such as wl_surface.preferred_buffer_scale
followed by an xdg_surface.configure event.” In the unmapped-parent
recording, the child makes its first empty commit at operation 16 and
receives no configure by the following sync. The follow-up waits 100 ms
and completes another sync with the parent still unmapped. Once the
parent maps, the child receives `popup_done` at operation 26. Both finite
prefixes have a consistent explanation. The XML supplies no bound in
roundtrips or elapsed time for the initial reply. How dismissal affects
this pending reply is also unspecified. [XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L435) ·
[Unmapped recording](../runs/pilot/targeted/unmapped-parent/repro.log) ·
[Follow-up recording](../runs/pilot/targeted/unmapped-parent-then-map/repro.log)

### D10. Child of a dismissed grabbing popup receives no dismissal

`xdg_popup.grab` says “If the parent is a grabbing popup which has
already been dismissed, this popup will be immediately dismissed.” In the
recording, P requests a grab, maps, and receives `popup_done` after an
outside click. Q requests a grab using a newly received key-press serial
at operation 51 and receives neither `popup_done` nor an error by the
two recorded syncs. Grab admission for P is an unobserved compositor
choice. The recording has no positive acknowledgement of admission and
does not establish a sync deadline for the dismissal of Q. The checker
explores both admissions and the combined checker retains a consistent
explanation. The trace leaves open whether
the antecedent was met. [XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L1325) ·
[Recording](../runs/pilot/targeted/grab-child-after-dismiss/repro.log)

## Phase 4 controls

Four generated runs have divergent verdicts for three recorded findings.
Both unissued-serial controls report `xdg_wm_base:4`, confirming D1 on the
unissued branch of `ack_configure`. The duplicate popup constructor uses a
complete positioner and reports `xdg_wm_base:0`, confirming D2 for a live
popup role object. The buffered-base control sends a non-null attachment
and the constructor without a commit and completes its final roundtrip,
confirming D5. The existing findings quote the relevant XML and identify
the required outcome. [Unissued serial](../generated/xdg-shell/xdg_surface.ack_configure.invalid_serial.wlfz) ·
[Duplicate popup](../generated/xdg-shell/popup-duplicate-role.wlfz) ·
[Pending attachment](../generated/xdg-shell/gap-buffered-base.wlfz) ·
[Replay](../runs/phase4/xdg-shell/session2-replay.tsv)

## Previously linked findings

The positioner audit separates undefined anchor values and adjustment bits from invalid gravity. Sway reports error 0 for all three in `00868`. Only the gravity request names that disposition. The earlier checker treated invalid anchor and gravity alike. [Positioner evidence](../gaps/xdg-shell.md#invalidanchorvalue-and-unknownconstraintbits)

| Existing reference | Checker verdict | Triage |
| --- | --- | --- |
| `wlr/15` · `cyclic-parent` | `self-parent` inconclusive at `cyclicParent` | The constructor and a roundtrip complete when a popup names its own base as parent. The mapped-parent precondition does not establish a construction-time error. The descendant-parent probe stops at its earlier roleless-parent constructor. [Gap and controls](../gaps/xdg-shell.md#cyclicparent) |
| `wlr/1` · `grab-again` | `grab-repeat-key` inconclusive at the virtual-keyboard constructor | The original `grab-again` program is skipped. Its keyboard control sends both grabs before the initial commit using an observed key press. Both roundtrips complete without error or `popup_done`. The specification leaves repeat-grab behavior and acknowledgement open. [Gap and control](../gaps/xdg-shell.md#grabagain) |
| `wlr/2` · `initial-reposition` | `reposition-before-map` inconclusive at the frontier width cap | The original `initial-reposition` program is skipped. A control commits the empty initial state and then repositions before the first buffered commit. The compositor emits `repositioned(7)` and both configure events. The request describes an already-mapped popup and leaves the response to an unmapped request open. [Gap and control](../gaps/xdg-shell.md#repositionunmapped) |

The live-role destructor probes have consistent explanations for codes 4
and 6. Their retired proxy leaves the recorded error recipient unknown.
The checker can match the known numeric codes, and these recordings
cannot confirm the error interface or object. [Core destruction](../runs/pilot/targeted/live-core-role/repro.log) ·
[XDG destruction](../runs/pilot/targeted/live-xdg-role/repro.log)

The earlier model rejected a `10×0` positioner anchor as necessarily
incomplete, which was a model bug. Construction with that anchor survives
its roundtrips, while the `0×0` control reports `xdg_wm_base:5`. The model
now marks the one-zero-dimension case open pending clarification of
“non-zero anchor rectangle.” [Gap and controls](../gaps/xdg-shell.md#degenerateanchor)

## Typed teardown blocker

The model-only finding `xdg-shell/teardown-orphaned-role-projection`
records a live XDG toplevel whose base the unrestricted kernel lets a
client retire after a generic external role projection. The available
wire replay never decodes that projection. The finding has a checked
Lean prefix and no recorded program. [Teardown scope and witness](../gaps/xdg-shell-teardown.md)

The model also reaches competing core offset and XDG configure faults on
one attachment. The specifications give each fault a different reporting
interface. The error identity for the combined request is open.
[Lean witness and XML](../gaps/xdg-shell-overlaps.md#core-attachment-offset-and-xdg-initial-configuration)

## Phase 4 clause programs (s4)

Seven clause-named programs were recorded headlessly and replayed with
`--coverage`. Each recording completed every operation with no skipped
or degraded operation. [Replay](../runs/phase4/xdg-shell/s4/replay.tsv)

- `xdg-shell/duplicate-role-error` gains
  [get_toplevel.already_constructed](../generated/xdg-shell/xdg_surface.get_toplevel.already_constructed.wlfz)
  and [get_popup.already_constructed](../generated/xdg-shell/xdg_surface.get_popup.already_constructed.wlfz).
  The repeated constructor at operation 7 (toplevel) or 13 (popup) is
  answered at the next roundtrip with `xdg_wm_base:0` (role), message
  “Cannot reassign role … role object still exists”. The replay diverges.
  [Toplevel recording](../runs/phase4/xdg-shell/s4/generated/xdg-shell/xdg_surface.get_toplevel.already_constructed/repro.log) · [Popup recording](../runs/phase4/xdg-shell/s4/generated/xdg-shell/xdg_surface.get_popup.already_constructed/repro.log)
- `xdg-shell/nested-grab-no-error` and
  `xdg-shell/missing-parent-grab-error-identity` gain
  [grab.parent_never_grabbed](../generated/xdg-shell/xdg_popup.grab.parent_never_grabbed.wlfz).
  A child popup whose parent popup made no grab request grabs at
  operation 17 on a bound seat with serial 0. Two roundtrips complete with
  no error and no `popup_done`. The replay diverges. The same request with
  a real key-press serial (the shape of `targeted/grab-child-key.wlfz`)
  also gets no error, but its replay stops at the frontier width bound,
  even at width 1024. [Recording](../runs/phase4/xdg-shell/s4/generated/xdg-shell/xdg_popup.grab.parent_never_grabbed/repro.log) · [Key-serial recording](../runs/phase4/xdg-shell/s4/aux/grab-keyserial-recording/repro.log)
- `xdg-shell/undefined-anchor-value` gains
  [set_anchor.undefined_value](../generated/xdg-shell/xdg_positioner.set_anchor.undefined_value.wlfz):
  anchor 9 reports `xdg_positioner:0` (“invalid anchor value”). The replay
  stops inconclusive at `Gap.invalidAnchorValue`, operation 4.
- `xdg-shell/unknown-constraint-adjustment-bits` gains
  [set_constraint_adjustment.undefined_bits](../generated/xdg-shell/xdg_positioner.set_constraint_adjustment.undefined_bits.wlfz):
  mask 64 reports `xdg_positioner:0` (“invalid constraint_adjustment
  value”). The replay stops inconclusive at `Gap.unknownConstraintBits`,
  operation 4.

[get_toplevel.role](../generated/xdg-shell/xdg_surface.get_toplevel.role.wlfz)
replays consistently with a full `clause-error` row. The popup role
object is destroyed, and `get_toplevel` on the same base reports
`xdg_wm_base:0`. [xdg_wm_base.destroy.defunct_surfaces](../generated/xdg-shell/xdg_wm_base.destroy.defunct_surfaces.wlfz)
is consistent with a partial row only. See the
[README](../generated/xdg-shell/README.md#remaining-clauses).

`xdg-shell/constructor-error-precedence` gains
[toplevel-live-popup-and-incompatible](../generated/xdg-shell/toplevel-live-popup-and-incompatible.wlfz),
the toplevel mirror of popup-live-and-incompatible. It reports
`xdg_wm_base:0` and replays consistently, with open-identity rows for
`xdg_surface.get_toplevel.already_constructed` and
`xdg_surface.get_toplevel.role`. [Recording](../runs/phase4/xdg-shell/s4/generated/xdg-shell/toplevel-live-popup-and-incompatible/repro.log)
