# Image copy capture conformance controls

The headless runner completed all 15 recordings with `compositor ok`. The
Phase 3 composed checker produced 12 consistent and three inconclusive
connection verdicts. Fourteen programs executed every operation. The
shortest cursor-destroy generator path encountered `wl_seat:0` before its
target because the seat announced no pointer capability. The independent
control creates a virtual input device, receives pointer capability, and
credits the same cursor-destroy clause.
[Combined replay](../../runs/phase4/image-copy-capture/replay.tsv) ·
[Cursor generator output](ext_image_copy_capture_cursor_session_v1.destroy.cursor.wlfz) ·
[Cursor environment control](control-cursor-destroy-with-virtual-pointer.wlfz)

The recordings add full evidence for seven baseline IDs, taking the
protocol from 27 of 40 to 34 of 40.

| Newly covered effect | Witness |
| --- | --- |
| `ext_foreign_toplevel_image_capture_source_manager_v1.destroy.manager` | [Destroy the toplevel source factory, then use its existing source](control-toplevel-source-outlives-factory.wlfz) |
| `ext_output_image_capture_source_manager_v1.destroy.manager` | [Destroy the output source factory, then use its existing source](control-output-source-outlives-factory.wlfz) |
| `ext_image_copy_capture_manager_v1.destroy.manager` | [Destroy the capture manager and allocate a frame from its existing session](control-output-source-outlives-factory.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.destroy.cursor` | [Bind an active pointer and destroy its cursor session](control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_session_v1.destroy.keep_frames` | [Model-generated session destroy](ext_image_copy_capture_session_v1.destroy.keep_frames.wlfz) |
| `ext_image_copy_capture_frame_v1.destroy.frame` | [Retire a frame and allocate a new one on the same session](control-frame-retire-before-reallocation.wlfz) |
| `ext_image_copy_capture_frame_v1.damage_buffer.accumulate` | [Two damage rectangles cover the first buffer before the frame is captured](control-output-frame-reuse.wlfz) |

The generator's session-destruction case has no live frames. A stronger
control destroys a session with a live editable frame, then receives
`failed(2)` on that frame before the client destroys it. The resource
lifetime is visible directly. The notification before a capture attempt
is documented as a protocol interpretation boundary.
[Live frame control](control-session-keeps-live-frame.wlfz) ·
[Triage](../../divergences/image-copy-capture.md)

## Inconclusive recording boundaries

- **Removal before factories.** A confirmed barrier delivers
  `global_remove(55)` at operation 7. The retained output is used at
  operation 8 to construct a source, and a subsequent session reports
  `stopped` at operation 11. The composed checker stops at its named
  removal-timing gap. In the comparison, a session sends an initial batch
  before output removal and later emits `stopped`. Cleanup completes
  through a confirmed roundtrip and replay is consistent.
  [Removal before factories](gap-output-removal-before-factory.wlfz) ·
  [Removal after the initial batch](control-output-removal-after-batch.wlfz)
- **Frame survives session destruction.** Both the combined projection and
  the focused Seat × Output × Image Copy Capture projection reach the
  pre-capture `failed(2)` at operation 11. The combined replay with an early
  output-bind barrier reaches this observation at the normal frontier
  width.
  [Control](control-session-keeps-live-frame.wlfz) ·
  [Focused replay](../../runs/phase4/image-copy-capture/control-session-keeps-live-frame/focused.tsv)
- **Capture-buffer release.** The first output-backed copy produced
  transform, full damage, presentation time and `ready`, then released its
  SHM buffer at operation 22. The combined checker can credit the capture
  observations and then stops at `shm.releaseUseEvidence`. The SHM projection
  learns uses from accepted surface commits, and this buffer was used solely
  by image copy. The focused checker accepts the complete capture trace,
  including allocation of a second frame after retirement of the first.
  The XML allows the next copy to wait for source content to change.
  [Control](control-output-frame-reuse.wlfz) ·
  [Focused replay](../../runs/phase4/image-copy-capture/control-output-frame-reuse/focused.tsv)

## Remaining baseline clauses

| Clause | Reason |
| --- | --- |
| `ext_image_copy_capture_frame_v1.attach_buffer.already_captured` | This is a rejection branch. The positive first-frame and frame-retirement controls cover the live-buffer and fresh-frame paths. |
| `ext_image_copy_capture_frame_v1.damage_buffer.already_captured` | This is a rejection branch. Applying two valid, disjoint rectangles before capture demonstrates the successful counterpart. The overlap with malformed damage is covered by the existing model witness. |
| `ext_image_copy_capture_manager_v1.create_session.invalid_option` | The headless output controls exercise defined flag values 0 and 1. Phase 3 records the server accepting an undefined bitfield. |
| `ext_image_copy_capture_session_v1.dmabuf_device.at_most_one` | The XML allows zero device announcements. The headless output, cursor and toplevel constraints observed here have SHM and no DMA-BUF device announcement. |
| `ext_image_copy_capture_session_v1.dmabuf_format.advertise` | The XML permits zero DMA-BUF formats. None is advertised by the tested headless sources. |
| `ext_image_copy_capture_session_v1.stopped.output_removal_timing` | The dedicated removal control reaches the request gap and observes the stopped session. A named inconclusive stop does not provide a full-evidence row. |

The stopped-session control follows the XML teardown advice by destroying
the session after the notification. The frame-reallocation control verifies
the accepted transition after retirement of an ordinary frame.
[Gap and overlap inventory](../../gaps/image-copy-capture.md) ·
[Capture XML](../../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml) ·
[Source XML](../../../../protocols/wayland-protocols/staging/ext-image-capture-source/ext-image-capture-source-v1.xml)

## Named gap programs (s4g)

Recordings and replay: `runs/phase4/image-copy-capture/s4g/`.

| Program | Gap | Target op | Compositor behaviour |
| --- | --- | --- | --- |
| [gap-frame-after-stop.wlfz](gap-frame-after-stop.wlfz) | `imageCopyCapture.frameAfterStop` | 12 | Output capture session gets `stopped` when the output is unplugged; `create_frame` on the stopped session. The frame immediately gets `failed(2)` (`stopped`) without a `capture` request. (Destroying a captured toplevel instead sent only the handle `closed`, no session `stopped`; the XML says stopping "can happen" there, so not a deviation.) |


## Named gaps without programs

- `unknownPointer`: evidence fallback: `get_pointer_cursor_session` with a pointer argument the checker does not know as a `wl_pointer`.
- `unknownToplevel`: evidence fallback. `targetExists` only checks that the handle object is live with the right interface. A probe called `create_source` on a handle whose toplevel was destroyed (handle `closed`, proxy still live) and replayed consistent, so the gap needs a handle id the checker has no record of.

