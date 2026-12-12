# Image copy capture and capture source gaps

## Late malformed damage

`damage_buffer(0, 0, 0, 1)` after `capture` activates `invalid_buffer_damage` and `already_captured`. The XML requires an error for both conditions and supplies no precedence. `lateInvalidDamageOverlap` constructs a reachable state after a buffer attachment and capture, checks both reflected guards, and verifies that the decision requires a fatal error with open identity. The archive has a single-fault invalid-damage control at c0 op 24, delivered at op 27. [XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L243) · [Control](../programs-all/04111.wlfz) · [Recording](../runs/pilot/programs-all/04111/repro.log)

`captureErrorDisjoint` proves that a frame on which `capture` has already been processed retains an attachment. The `no_buffer` and duplicate `capture` guards therefore cannot overlap. `cursorSessionPartition` and `optionsPartition` check the corresponding success and error guards. `creationExcludesLiveFrame` excludes overlap between new frame allocation and the duplicate frame error. `acceptAfterFrameRetired` constructs a reachable duplicate request and checks that destroying the first frame restores the successful allocation case. The metadata, constraint-batch and cursor-event clauses dispatch on distinct wire opcodes. [Proofs](../model/Wayland/Proto/ImageCopyCaptureInvariants.lean)

## Source removal during session construction

`wl_registry.global_remove` leaves a bound `wl_output` resource valid. The capture-source manager accepts that resource as an argument, and `stopped` explicitly allows runtime source loss. The protocol gives no processing order for output removal and pending capture construction requests, or error precedence while a source ceases to be usable. The shared output-incarnation evidence exposes an inconclusive branch when the removal could precede processing a source, session or cursor factory request. `removedOutputRequiresEvidence` checks that the branch requires removal evidence for the referenced resource. [Wayland XML](../../../protocols/wayland/wayland.xml#L163) · [Capture source XML](../../../protocols/wayland-protocols/staging/ext-image-capture-source/ext-image-capture-source-v1.xml#L66) · [Capture XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L169)

In archived program `03134`, the harness unplugs output 55 at op 23. c1 binds the output at op 24, sends the source and capture factory calls at ops 25–29, then receives `global_remove(55)` and three `stopped` events during its op 30 roundtrip. The delivery order leaves the server-processing boundary open. The c0 session on the still-live output, before the unplug, supplies separate evidence for invalid options. [Program](../programs-all/03134.wlfz) · [Recording](../runs/pilot/programs-all/03134/repro.log)

## New frame after a stopped session

The `stopped` event says the client should destroy the session, and `create_frame` defines the duplicate-frame error. It gives no response for creating the first frame after `stopped` or after retiring the previous frame. The model handles the duplicate case and ends coverage with `imageCopyCapture.frameAfterStop` when the model sees a stopped session with no live frame. [XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L169)

## Observation limits

- The model checks a known attached buffer extent against the last complete constraint batch. Capture pixels, dma-buf file contents and modifiers, buffer format agreement, and the pixel coverage union of the first successful frame remain outside the recording projection. [Constraint XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L93) · [Frame damage XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L295)
- Cursor intersection, capture security policy, and image content are environmental or compositor choices. Delivered cursor metadata checks enter/leave order and applies a pending hotspot at the next successful cursor frame. [Cursor XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L405)
- The foreign-toplevel constructor requires a live shared `ext_foreign_toplevel_handle_v1`. The isolated capture slice stops at the constructor when it lacks that handle projection. [Capture source XML](../../../protocols/wayland-protocols/staging/ext-image-capture-source/ext-image-capture-source-v1.xml#L92)

## Clauses without attributed coverage

| Interface | Clause suffixes absent from the 128-width slice |
| --- | --- |
| `ext_foreign_toplevel_image_capture_source_manager_v1` | `create_source.toplevel`, `destroy.manager` |
| `ext_output_image_capture_source_manager_v1` | `destroy.manager` |
| `ext_image_copy_capture_manager_v1` | `create_session.invalid_option`, `destroy.manager` |
| `ext_image_copy_capture_session_v1` | `destroy.keep_frames`, `dmabuf_device.at_most_one`, `dmabuf_format.advertise`, `stopped.output_removal_timing` |
| `ext_image_copy_capture_cursor_session_v1` | `destroy.cursor` |
| `ext_image_copy_capture_frame_v1` | `attach_buffer.already_captured`, `damage_buffer.already_captured` |

The archive shows one `attach_buffer` after capture error in `01561`, beyond this slice's foreign-toplevel boundary. The output-removal timing clause produces an inconclusive prefix in `03134`, and the coverage report counts attributed successes and observed fatal errors. No archived run in the slice reports `invalid_option`, a dma-buf constraint event, a matched late malformed-damage error pair, or a frame request attributable to a stopped session with no live frame. [Attach recording](../runs/pilot/programs-all/01561/repro.log) · [Audit](../runs/phase3-image-copy-capture-worker/final-audit.log)

## Recorded named gaps (s4g)

- `imageCopyCapture.frameAfterStop`: [generated/image-copy-capture/gap-frame-after-stop.wlfz](../generated/image-copy-capture/gap-frame-after-stop.wlfz) op 12. Output capture session gets `stopped` when the output is unplugged; `create_frame` on the stopped session. The frame immediately gets `failed(2)` (`stopped`) without a `capture` request. (Destroying a captured toplevel instead sent only the handle `closed`, no session `stopped`; the XML says stopping "can happen" there, so not a deviation.) Recording: `runs/phase4/image-copy-capture/s4g/generated/image-copy-capture/gap-frame-after-stop/repro.log`.
