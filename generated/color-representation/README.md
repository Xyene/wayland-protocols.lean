# Color representation conformance

Seven headless programs completed every operation with
`compositor ok`. Five replayed consistently, and two reached
`colorRepresentation.chromaOnRgb` at the metadata commit. Full
coverage rose from 14/18 to 15/18 with the manager destructor. The
lifetime control also keeps a child alive and commits its metadata
after manager destruction.
[Generator result](wp_color_representation_manager_v1.destroy.keep_children.wlfz) ·
[Live child control](control-live-child-after-manager.wlfz) ·
[Replay](../../runs/phase4/color-representation/replay.tsv)

The three remaining clause IDs need different evidence.

- `wp_color_representation_manager_v1.bind.unsupported_version`
  requires a version-rejection control. The advertised v1 binding
  gives the successful counterpart.
- `wp_color_representation_surface_v1.commit.matrix_pixel_format`
  requires a buffer from an incompatible color family and an
  advertised selectable coefficient pair. The headless capability
  snapshot lists only identity/full and no known YCbCr buffers.
- `wp_color_representation_surface_v1.commit.chroma_pixel_format`
  needs a definitively incompatible chroma/format pair. The adapter
  recognizes 4:2:0 as compatible and keeps RGB in the named XML-open
  gap, so its live compatibility check supplies no definite false
  chroma condition.

The staged and committed values are model state. The recorder
observes client requests and confirmed operation completion, without
reading the final rendered color channels. The unchanged invariants
check the distinction between the pending reset and current metadata.
[Capability evidence](control-advertised-formats.wlfz) ·
[Staged reset](control-stage-commit-reset.wlfz) ·
[Axiom audit](../../runs/phase4/color-representation/proof.log) ·
[Gap analysis](../../divergences/color-representation.md#phase-4-capability-and-commit-controls)

## Named gap programs (s4g)

Recordings and replay: `runs/phase4/color-representation/s4g/`.

| Program | Gap | Target op | Compositor behaviour |
| --- | --- | --- | --- |
| [gap-subsurface-commit-state.wlfz](gap-subsurface-commit-state.wlfz) | `colorRepresentation.subsurfaceCommitState` | 14 | Identity/full coefficients staged on a synchronized subsurface with a single-pixel RGB buffer, then the subsurface and the parent commit. Accepted silently. |


## Named gaps without programs

- `pixelFormatEvidence`: evidence fallback: the committed buffer has no known pixel format family.
- `pixelFormatRecipient`: needs a YCbCr buffer (or a non-identity matrix on RGB) committed after the color object is gone; the compositor advertises only identity/full coefficients and RGB shm formats (no NV12 shm, no dmabuf), so an incompatible matrix cannot be staged.
- `unobservedCapabilities`: evidence fallback: the manager supported-* events were not observed.

