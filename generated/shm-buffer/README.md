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
