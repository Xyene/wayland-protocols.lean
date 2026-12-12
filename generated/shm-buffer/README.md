# Shared-memory conformance controls

Three positive controls completed every operation with `compositor ok`
and replayed as consistent. The version-2 lifetime control independently
covers `wl_shm.release.retire`, taking the archived 12 of 20 full clause
count to 13 of 20. The generator also emits a shorter control for the
same clause.
[Combined replay](../../runs/phase4/shm-buffer/replay.tsv)
· [Generated manager release](wl_shm.release.retire.wlfz)

| Program | Recorded behavior | Client time |
| --- | --- | ---: |
| [Version-2 pool survives manager release](control-v2-pool-survives-manager-release.wlfz) | Manager release at op 4 leaves the pool usable. The client grows the mapping at op 6, allocates a buffer entirely in the newly mapped range at op 7, and retires the pool at op 8. A surface commits that buffer at op 19 and detaches it at op 24. Release arrives at op 25. [Recording](../../runs/phase4/shm-buffer/control-v2-pool-survives-manager-release/repro.log) | 47 ms |
| [Version-1 packed formats with padding](control-v1-packed-padded-stride.wlfz) | A fully backed pool grows from 32 to 64 bytes. A packed ARGB buffer and a packed XRGB buffer use disjoint regions and a 16-byte padded stride for two-pixel rows. Both constructors and the growth complete through op 7. [Recording](../../runs/phase4/shm-buffer/control-v1-packed-padded-stride/repro.log) | 2 ms |
| [Buffer shared with a synchronized subsurface](control-buffer-shared-with-subsurface.wlfz) | A single buffer commits to a child at op 17 and to its parent at op 19. Detaching both produces one observed release at op 27. The checker credits `wl_buffer.release.multiple_surfaces`. The client neither reuses nor mutates the storage. The XML leaves release delivery undefined for this use, so the observed single release is one permitted outcome. [Recording](../../runs/phase4/shm-buffer/control-buffer-shared-with-subsurface/repro.log) | 45 ms |

The fresh registry advertises `wl_shm` version 2. The checked-in XML
introduces the named pool error enum in version 3, leaving
`create_buffer.invalid_bounds` and `create_buffer.unadvertised_format`
without version-3 error attribution on this runner. The
`create_buffer.extent_unresolved` and `create_buffer.overlapping_rows`
clauses still depend on layout or padding behavior outside the standard
packed controls. `resize.non_growing` and `resize.unmapped_extent` still
reach open dispositions, and `wl_surface.commit.destroyed_pending_buffer`
explicitly leaves the result unspecified. The positive programs keep
mapping extents backed and pending buffers live.
[Core XML](../../../../protocols/wayland/wayland.xml#L227)
· [Gap audit](../../gaps/shm-buffer.md)
· [Model proofs](../../model/Wayland/Proto/ShmBufferInvariants.lean)

Each program ran through `tools/run-program.sh` and the combined
`replay --coverage` executable. There were no skipped or degraded
operations, protocol errors, or new divergences.

## Error and layout clauses (phase 4, session 4)

[Record](../../runs/phase4/shm-buffer/s4/record.tsv) ·
[Replay](../../runs/phase4/shm-buffer/s4/replay.tsv) ·
[Triage](../../divergences/shm-buffer.md#phase-4-session-4-programs)

| Program | Target op | Outcome |
| --- | ---: | --- |
| [create_buffer.invalid_bounds](wl_shm_pool.create_buffer.invalid_bounds.wlfz) | 5 | covered (`clause-gap`, open identity via `shm.legacyPoolError`); `wl_shm_pool:1` |
| [create_buffer.unadvertised_format](wl_shm_pool.create_buffer.unadvertised_format.wlfz) | 5 | covered (`clause-gap`, open identity via `shm.legacyPoolError`); `wl_shm_pool:0` |
| [create_buffer.extent_unresolved](wl_shm_pool.create_buffer.extent_unresolved.wlfz) | 5 | covered (`clause-gap` `shm.bufferExtentUnresolved`); `wl_shm_pool:1` |
| [create_buffer.overlapping_rows](wl_shm_pool.create_buffer.overlapping_rows.wlfz) | 5 | gap-inconclusive `shm.overlappingRows`; `wl_shm_pool:1` |
| [resize.non_growing](wl_shm_pool.resize.non_growing.wlfz) | 5 | gap-inconclusive `shm.nonGrowingResize`; `wl_shm_pool:1` |
| [resize.unmapped_extent](wl_shm_pool.resize.unmapped_extent.wlfz) | 5 | not reached: the compositor maps the larger extent (`resize.grow` covered) |

### Remaining clauses

- `create_buffer.invalid_bounds` and `create_buffer.unadvertised_format`
  can't reach full identity: the pool error enum is `since="3"` and the
  registry advertises `wl_shm` version 2, so the model keeps the
  reporter open (`shm.legacyPoolError`).
- `resize.unmapped_extent` needs a resize whose remap fails. Growing past
  the file's size is accepted, because the remap succeeds and the client
  only learns of the short file when the memory is read. The harness has
  no fd kind that makes a valid pool's remap fail.

## Named gaps without programs (gap round)

- `shm.resizeExtentUnknown`: `ShmBufferReplay` decodes every resize as both `canMap` true and false. For a growing resize the true branch accepts, so the gap is named only when sway rejects a growth. [wl_shm_pool.resize.unmapped_extent](wl_shm_pool.resize.unmapped_extent.wlfz) grows a 4096-byte file's pool to 65536, sway accepts it, and the replay is consistent. The program format's fd kinds are `shm`, `keymap`, `pipe_w`, `pipe_w_slow`, `listen_sock` and `closed`. None maps at create and then fails on growth.
- `shm.resizeFaultPrecedence`: not reached by replay. The decoder used to offer both `canMap` values for every resize, so a non-growing size had a hidden `canMap = false` branch whose name the verdict never showed (the first branch, `shm.nonGrowingResize`, was reported). The decoder now offers a failed remap only for a growing size: the pool's mapping already covers a non-growing one, and the XML makes the file's size the client's responsibility. `reachableResizeFaultOverlap` still shows the name at the step level. [wl_shm_pool.resize.non_growing](wl_shm_pool.resize.non_growing.wlfz) reaches this op: sway sends `wl_shm_pool` error 1 and replay reports `shm.nonGrowingResize`.
- `shm.destroyedPendingBuffer` (clause `wl_surface.commit.destroyed_pending_buffer`): no
  program. The XML leaves the commit of a destroyed pending buffer unspecified, so a test
  could only reach the gap. Such a program would also make the session depend on
  compositor-chosen behaviour for every later commit.
