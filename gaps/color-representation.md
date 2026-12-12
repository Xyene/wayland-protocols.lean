# Color representation v1 gaps and clause audit

The model owns `wp_color_representation_manager_v1` and
`wp_color_representation_surface_v1`. Each manager collects a capability
snapshot and seals it at `done`. Each child associates one color metadata
producer with a `wl_surface` incarnation. The association carries no permanent
surface role. The current and pending metadata use shared surface properties.
The shared buffer formats identify known RGB and 4:2:0 examples for ordinary
commit validation. XML defines reconstruction on surfaces without explicit
metadata as implementation-defined and assumes electrical premultiplication
when alpha mode is unset.
[XML](../../../protocols/wayland-protocols/staging/color-representation/color-representation-v1.xml#L123)
· [Model](../model/Wayland/Proto/ColorRepresentation.lean)

## Inert setter with an unsupported argument

Each setter requires `inert` when the base surface has retired. Each also
requires its own error for an unsupported or invalid argument. The same
request can enable both requirements. `inertAndInvalidOverlap` reaches all
three pairs on a child whose underlying surface was destroyed. The outcome
requires an error and leaves attribution open. `overlapControls` checks
the three separate value errors and the inert-only path. In archive
`03351` the matrix pair is undefined, and the server reports the inert
error at operation 16 after the setter at operation 14. A client can depend
on the fatal outcome. The XML supplies no ordering for the two errors.
[Request XML](../../../protocols/wayland-protocols/staging/color-representation/color-representation-v1.xml#L374)
· [Program](../programs-all/03351.wlfz)
· [Recording](../runs/pilot/programs-all/03351/repro.log)

## Chroma location on content without subsampled chroma

The chroma-location enum describes sample positions for 4:2:0 YCbCr. The
commit requirement says to verify compatibility and does not define the
disposition where the pixel format has no subsampled chroma. The location
could be ignored when inapplicable, or rejected because the format has no
such sample. Archive `03910` commits an XRGB8888 SHM buffer, then stages a
supported identity matrix and a valid chroma location. The new metadata
commit at operation 27 survives roundtrip 28. A later XDG teardown ends
the connection independently. The adapter keeps this commit inconclusive
with `colorRepresentation.chromaOnRgb` when pixel evidence and the request
prefix are available.
[Chroma enum](../../../protocols/wayland-protocols/staging/color-representation/color-representation-v1.xml#L309)
· [Commit requirement](../../../protocols/wayland-protocols/staging/color-representation/color-representation-v1.xml#L420)
· [Program](../programs-all/03910.wlfz)
· [Recording](../runs/pilot/programs-all/03910/repro.log)

## Clause pairs and evidence boundaries

| Clauses | Resolution |
| --- | --- |
| Supported alpha, supported coefficients and done | The event tags are disjoint. A sealed snapshot disables all three guards. |
| Version 1 bind and unsupported bind | Complementary guards. Version 0 is an open disposition. Unsupported higher versions require an error with open attribution. |
| Create and duplicate child | Complementary guards. The duplicate witness uses two manager binds on one surface. |
| Inert and any setter argument error | All three pairs reachable with distinct mandatory errors. The identity remains open. |
| Two setter argument errors, or two staging effects | Each pair requires a different request tag. |
| Accepted setter and a live-object or argument fault | Staging requires both a live base and definite support. A definite fault negates one of those conditions. |
| Matrix and chroma format errors | Their effects are identical. The resolver retains both IDs and emits one error 3. The archive reaches neither branch with definitive format evidence. |
| Child and manager retirement | Distinct receiver interfaces. Destroying a manager leaves the child and its capability evidence available. Retiring a child resets all three values at the next commit, and an inert child can still be destroyed. |

The current adapter ends coverage on valid but unconfirmed requests when
the relevant manager advertisements are incomplete. Partial observation is
different from a sealed snapshot with an absent mode or coefficient pair.
The model checks observed sequences for valid event values, duplicates and
advertisements after `done`. The archived prefix contract preserves pending
event obligations, so it does not use a missing `done` alone to prove a
deadline violation.

Commit tests read the pending attachment if present and the current buffer
otherwise. Alpha mode has no buffer-family precondition. Buffer formats
outside the explicitly modeled families, missing buffer identities and
synchronized child commits with potentially queued color state leave the
compatibility check inconclusive. Applying already-staged metadata uses
the common subsurface queue. The adapter lacks a projection of the
effective state of a pending child commit for this validation. Color
conversion and actual display output remain outside the archive contract.
[Proof audit](../runs/phase3-color-representation-worker/final-build.log)

## Recorded named gaps (s4g)

- `colorRepresentation.subsurfaceCommitState`: [generated/color-representation/gap-subsurface-commit-state.wlfz](../generated/color-representation/gap-subsurface-commit-state.wlfz) op 14. Identity/full coefficients staged on a synchronized subsurface with a single-pixel RGB buffer, then the subsurface and the parent commit. Accepted silently. Recording: `runs/phase4/color-representation/s4g/generated/color-representation/gap-subsurface-commit-state/repro.log`.
