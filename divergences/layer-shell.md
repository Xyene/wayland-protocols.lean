# Layer-shell replay triage

These findings use the archived single-connection layer-shell probes.
Operations are zero-based. The LayerShell and XDG checker replayed
984 selected recordings, including all 30 layer-shell probes, in
27.78 seconds with zero tool failures. The targeted verdicts were
15 consistent, 3 divergent and 12 inconclusive. [Replay](../runs/phase3-layer-worker/replay.tsv) ·
[Counts and previous verdicts](../runs/phase3-layer-worker/summary.txt)

| Finding | Class | Recorded replay verdict |
| --- | --- | --- |
| `layer-shell/early-attach` | Deviation | `divergence` for pending and committed buffers |
| `layer-shell/get-popup-code` | Deviation | `inconclusive` at `layerShell.invalidPopupParent` |
| `layer-shell/attach-before-first-ack` | Deviation before the first configure | `divergence` |
| `layer-shell/pre-ack-error-identity` | Gap after configure and before acknowledgement | `inconclusive` for both the pending attach and buffered commit probes |

### Buffer state at construction

The pending-buffer probe attaches at op 7 and requests
`get_layer_surface` at op 8. Its roundtrips at ops 9–10 complete
without a protocol error. A second probe commits the buffer at op 8
before construction at op 9. Its roundtrips at ops 10–11 also complete
without an error. The requests were sent with valid shm buffers and
the probes report no skipped operations. Core `wl_surface.attach`
establishes the pending buffer and `wl_surface.commit` makes it the new
surface content. Layer-shell names either buffer state a client error
and defines `zwlr_layer_shell_v1.already_constructed` for it.
[Pending-buffer program](../targeted/layer-shell/attach-before-construction.wlfz) · [Pending-buffer recording](../runs/layer-shell/targeted/layer-shell/attach-before-construction/repro.log) · [Committed-buffer program](../targeted/layer-shell/committed-before-construction.wlfz) · [Committed-buffer recording](../runs/layer-shell/targeted/layer-shell/committed-before-construction/repro.log) · [Core attach XML](../../../protocols/wayland/wayland.xml#L1546) · [Constructor XML](../../../protocols/wlroots/wlr-layer-shell-unstable-v1.xml#L39)

### Error code from repeated popup parenting

The probe creates an XDG popup with a null parent, assigns the layer
parent at op 22 and repeats the assignment at op 23, all before the
popup's first commit. The compositor's result reports fatal error
`4294967295` on `zwlr_layer_surface_v1#9` at op 24 and skips the
following roundtrip after the connection dies. The number is outside
the receiving interface's error enum, which defines 0 through 4.
Core `wl_display.error` says the code is defined by the object's
interface. The `get_popup` prose leaves the disposition of a repeat
assignment open. The model reaches that gap before matching the
recorded error, so the checker is inconclusive. The positive
error record identifies the code and its interface independently
of that modeling choice. A control with one assignment gets both
popup and XDG surface configures.
[Program](../targeted/layer-shell/popup-parent-twice.wlfz) · [Recording](../runs/layer-shell/targeted/layer-shell/popup-parent-twice/repro.log) · [Single-assignment control](../runs/layer-shell/targeted/layer-shell/popup-parent/repro.log) · [Core error XML](../../../protocols/wayland/wayland.xml#L71) · [Popup parent XML](../../../protocols/wlroots/wlr-layer-shell-unstable-v1.xml#L287) · [Error enum](../../../protocols/wlroots/wlr-layer-shell-unstable-v1.xml#L365)

### Attachment before the initial handshake

The early probe creates a layer and sends a non-null attach at op 8
before any commit or configure. The pre-ack probe receives configure
at op 10 and sends a non-null attach at op 11 without acknowledging.
Both probes execute all operations and complete two later roundtrips
without error. The XML explicitly requires an error for an attempt before
the first configure. After configure, the XML says the client must
acknowledge it and is then allowed to attach a buffer to map the surface.
The post-configure probe leaves the attachment pending. The wording
leaves room to apply that rule when a buffer is actually used to map. The
buffered-commit control receives error 2 with “layer_surface has never
been configured” at op 13. Code 2 means `invalid_anchor`, and the XML
leaves the handshake failure’s error identity open. That recording
cannot identify which of its two buffer requests first triggered rejection.
[Early program](../targeted/layer-shell/early-attach.wlfz) ·
[Early recording](../runs/layer-shell/targeted/layer-shell/early-attach/repro.log) ·
[Pre-ack program](../targeted/layer-shell/before-ack-attach.wlfz) ·
[Pre-ack recording](../runs/layer-shell/targeted/layer-shell/before-ack-attach/repro.log) ·
[Buffered-commit control](../runs/layer-shell/targeted/layer-shell/before-ack-commit/repro.log) ·
[Handshake XML](../../../protocols/wlroots/wlr-layer-shell-unstable-v1.xml#L39)

### Remaining interpretations

The machine-readable findings preserve the constructor and popup error keys
and add the initial attachment deviation. The gap audit covers the
configure-serial domain, invalid updated layer reporting, unavailable
keyboard mode, exclusive-edge values, duplicate resources, malformed
post-close requests, and popup parent lifetime. The early constructor and
attach-only findings use positive processed-request evidence from confirmed
syncs. The corpus sweep also contains connection verdicts affected by other
protocols and partial normalized traces. Only independently reproducible
findings with archived evidence are classified as deviations here.
[Indexed findings](layer-shell.json) · [Gap audit](../gaps/layer-shell.md)

### Generated clause controls

The phase 4 programs in `generated/layer-shell/` add one control per
clause and extend the `programs` lists of the matching findings; no new
keys. The divergences are `already_constructed` (op 12) under
`layer-shell/early-attach` and `attach.before_configure` (op 11) under
`layer-shell/attach-before-first-ack`. For both, a copy truncated after
the confirming roundtrip still diverges. The other programs reach the
gaps already listed here.
[Programs and outcomes](../generated/layer-shell/README.md) ·
[Replay](../runs/phase4/layer-shell/s4/replay.tsv)

### Malformed changes after closed (model)

The closed event says “Further changes to the surface will be ignored.”
The model used to leave only an invalid anchor open after `closed`.
Invalid keyboard interactivity, layer and exclusive-edge values reached
`zwlr_layer_surface_v1.closed.ignore_changes`, which accepts them. A
compositor that rejected them would have been reported as divergent. The
same XML sentence covers all four requests, so they now share the gap
`layerShell.malformedChangeAfterClosed` under the clause
`zwlr_layer_surface_v1.closed.malformed_change`. The control sends keyboard
mode 3 after `closed`. Sway ignores it, as it does for the anchor case
documented in `layer-shell/malformed-change-after-closed`. [Program](../generated/layer-shell/gap-closed-malformed-interactivity.wlfz) · [Model](../model/Wayland/Proto/LayerShell.lean)
