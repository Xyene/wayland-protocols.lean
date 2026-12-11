# Single-pixel buffer gaps

## Premultiplied component domain

The constructor says “Unless specified in another protocol extension, the RGBA values use pre-multiplied alpha.” The same description gives every channel the full `uint32` range and specifies no response when a color component exceeds alpha. The model preserves the four encoded values and creates a 1×1 buffer throughout the wire domain. The factory sends no event that reports how the pixel will be rendered. [Protocol XML](../../../protocols/wayland-protocols/staging/single-pixel-buffer/single-pixel-buffer-v1.xml#L51)

In `01152.wlfz`, request 8 creates `(7, 4294967295, 4294967295, 0)` and request 10 destroys the resulting buffer. Roundtrip 15 completes with capture and processing confirmed. The result records all 26 operations executed and zero protocol errors. This establishes acceptance of the encoded values in this run. [Program](../programs-all/01152.wlfz#L9) · [Recording](../runs/pilot/programs-all/01152/repro.log)

## Clauses and overlap audit

| Phase | Clause | Witness count |
| --- | --- | ---: |
| Receiver | `wp_single_pixel_buffer_manager_v1.bind.manager` | 21 |
| Arguments | `wp_single_pixel_buffer_manager_v1.create_u32_rgba_buffer.create` | 31 |
| Effect | `wp_single_pixel_buffer_manager_v1.destroy.keep_buffers` | 0 |

`factoryClauses_haveDistinctPhases` proves all three pairs occupy different phases. Each is also dispatched by a different action, so bind, construction and manager destruction cannot compete on one request. The constructor's fresh and nonfresh paths are complementary. `create_requires_fresh` proves the successful path's guard, and `liveChildCannotBeRecreated` exhibits the duplicate branch in the kernel. No precedence edge is needed. [Model](../model/Wayland/Proto/SinglePixelBuffer.lean) · [Proofs](../model/Wayland/Proto/SinglePixelBufferInvariants.lean)

The scoped replay produced no witness for the manager destructor. `managerDestroy_preservesChild` proves that a different object's liveness, dimensions and pixel description survive manager destruction. `child_remainsReachableAfterFactoryDestroy` constructs a successful bind, create and manager destroy. `coreCanRetireChildAfterFactory` extends that state with a successful generic `wl_buffer` destroy. No selected replay reached the duplicate-incarnation error or an unsupported bind version as a covered factory decision. The factory XML declares no protocol-specific errors or server events.
