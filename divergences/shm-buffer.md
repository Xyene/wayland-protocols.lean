# Shared memory pools and buffers

No compositor deviation was confirmed. The entries in [shm-buffer.json](shm-buffer.json) record specification gaps and one corrected attribution bug.

| Finding | Observed behavior and disposition |
| --- | --- |
| Non-growing resize | A version-2 pool shrink from 8,192 to 4,096 bytes ends with `wl_shm_pool:1`. Three requests equal to the existing mapping size in a second recording are followed by a separate buffer creation error. The XML permits clients only to request growth and leaves the server's response to this misuse open. [Shrink program](../programs-all/02259.wlfz) · [shrink recording](../runs/pilot/programs-all/02259/repro.log) · [equal-size program](../programs-all/01330.wlfz) · [equal-size recording](../runs/pilot/programs-all/01330/repro.log) |
| Older pool error attribution | A version-1 pool reports code 1 after a buffer creation with width 2,147,483,647, height 100 and stride 100. The supplied XML describes the error enum at version 3. [Program](../programs-all/01452.wlfz) · [recording](../runs/pilot/programs-all/01452/repro.log) |
| Competing errors | Reachable Lean prefixes separately enable invalid geometry and invalid advertised format on buffer creation, invalid size and failed mapping on pool creation, and a non-growing request and failed mapping on resize. The XML leaves the competing effects unresolved. [Overlap witnesses](../model/Wayland/Proto/ShmBufferInvariants.lean) |
| Uncertain buffer extent | Final-row padding and nonstandard format layout can change the extent or pitch needed for the same request. The XML's buffer description leaves these details outside the core layout rules. [Clause](../model/Wayland/Proto/ShmBuffer.lean) |
| Outstanding buffer uses | The XML explicitly leaves release delivery undefined after committing the same pending buffer to multiple surfaces. It also leaves the result of committing a destroyed pending buffer unspecified. The model makes both boundaries explicit. [Scope and overlap audit](../gaps/shm-buffer.md) |

The archived manager control reports `wl_shm:1` for a zero size and for a negative size. A separate archive reports `wl_shm:2` after a mapping failure. These controls agree with the model's named single faults. [Size controls](../runs/pilot/programs-all/02259/repro.log) · [mapping control](../runs/pilot/programs-all/01386/repro.log)

An early combined run treated the XDG `role object still exists` report in `double-role` as the open-identity error from an earlier SHM pool request. The SHM adapter now permits known `wl_shm`, `wl_shm_pool`, and generic `wl_display` reporters for that gap. The XDG error cannot confirm the pool alternative. [Program](../targeted/double-role.wlfz) · [Recording](../runs/pilot/targeted/double-role/repro.log) · [Adapter](../model/Wayland/Proto/ShmBufferReplay.lean)

## Phase 4 session 4 programs

Each program binds `wl_shm` version 2 (the advertised version), creates
one 4,096-byte pool and sends one buffer or resize request. Each pool or
buffer request has exactly one candidate reporter. None of the programs
show a deviation.
[Record](../runs/phase4/shm-buffer/s4/record.tsv) · [Replay](../runs/phase4/shm-buffer/s4/replay.tsv)

| Program | Observed | Replay |
| --- | --- | --- |
| [invalid_bounds](../generated/shm-buffer/wl_shm_pool.create_buffer.invalid_bounds.wlfz) | 64 rows of stride 256 in a 4,096-byte pool: `wl_shm_pool:1` | `clause-gap` through `shm.legacyPoolError` (the pool enum is since version 3) |
| [unadvertised_format](../generated/shm-buffer/wl_shm_pool.create_buffer.unadvertised_format.wlfz) | `c8` (not advertised): `wl_shm_pool:0` | `clause-gap` through `shm.legacyPoolError` |
| [extent_unresolved](../generated/shm-buffer/wl_shm_pool.create_buffer.extent_unresolved.wlfz) | `rgb565`, offset 2, 64 rows of stride 64 (2 bytes past the pool): `wl_shm_pool:1` | `clause-gap` `shm.bufferExtentUnresolved` |
| [overlapping_rows](../generated/shm-buffer/wl_shm_pool.create_buffer.overlapping_rows.wlfz) | `xrgb8888`, 64 pixels wide, stride 128 (shorter than a row): `wl_shm_pool:1` | inconclusive at the target, `shm.overlappingRows` |
| [non_growing](../generated/shm-buffer/wl_shm_pool.resize.non_growing.wlfz) | shrink 4,096 to 2,048: `wl_shm_pool:1` | inconclusive at the target, `shm.nonGrowingResize` |
| [unmapped_extent](../generated/shm-buffer/wl_shm_pool.resize.unmapped_extent.wlfz) | growth to 65,536 bytes over a 4,096-byte file is accepted, as is the pool destroy that follows | consistent, `wl_shm_pool.resize.grow` |

On this runner the compositor reports the version-3 pool codes even on
version-2 pools.
