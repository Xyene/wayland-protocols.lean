# Color representation v1 triage

The scoped XDG shell, subsurface, SHM and single-pixel buffer baseline
replayed the same 212 archived inputs. With color representation, the
check returned 212 consistent, 597 inconclusive and one divergent
connection prefix. Sixteen prefixes became consistent. The inherited
divergence in `02152` kept its verdict. Both runs had zero tool failures.
The color replay took 9.64 s and the baseline took 8.56 s.
[Replay](../runs/phase3-color-representation-worker/replay-final.tsv)
· [Comparison](../runs/phase3-color-representation-worker/compare-final.txt)

## Findings

- **Gap — inert request also has an unsupported argument.** `03351`
  destroys the base surface before its setter with an undefined matrix
  and range. The server reports child error 4. The protocol also
  requires error 2 for an unsupported pair and gives no precedence.
  The proof supplies single-fault controls and reaches the three
  analogous overlaps.
  [Program](../programs-all/03351.wlfz)
  · [Recording](../runs/pilot/programs-all/03351/repro.log)
  · [XML](../../../protocols/wayland-protocols/staging/color-representation/color-representation-v1.xml#L374)
- **Gap — valid chroma location with RGB contents.** In `03910`, an
  XRGB8888 buffer remains attached when the client commits a valid chroma
  location and an advertised identity coefficient pair. Roundtrip 28
  succeeds. The wording leaves the status of inapplicable metadata on
  a format without subsampled chroma open. The raw recording locates
  the commit. Both the default scope and width 4,096 reach the search
  bound after the association and before this commit.
  [Program](../programs-all/03910.wlfz)
  · [Recording](../runs/pilot/programs-all/03910/repro.log)
  · [Focused replay](../runs/phase3-color-representation-worker/03910-focused.tsv)
  · [XML](../../../protocols/wayland-protocols/staging/color-representation/color-representation-v1.xml#L409)

No color-representation compositor deviation is confirmed.

## Clause coverage

The default scoped replay matched 12 of 18 clause IDs. It confirmed
capability announcements and their completion, manager binds, surface
association, all three pending setters, and exact duplicate-association,
unsupported-coefficient, invalid-chroma and inert errors. Seven rows
record the inert clause in an open-identity error explanation. Three
of those also activate the unsupported-coefficient clause.

The six clauses without definite coverage are unsupported bind version,
manager destructor, child destructor, unsupported alpha, and the two
commit format errors. The raw archive includes unsupported-alpha errors,
such as operation 154 of `02292`, beyond the scoped checker boundary
for virtual-pointer operations. The Lean controls check all four
setter error identities as well as the duplicate-association error.
[Alpha error recording](../runs/pilot/programs-all/02292/repro.log)
· [Proofs](../model/Wayland/Proto/ColorRepresentationInvariants.lean)

## Phase 4 capability and commit controls

An isolated v1 bind delivers electrical premultiplication mode 0 and
the identity/full coefficient pair (1, 1) before `done`. The SHM format
batch advertises RGB families. The server registry has no DMA-BUF
factory, and the format list includes none of the four YCbCr formats
recognized by the model. The matrix-format fault therefore lacks a
matching advertised setup on this host.
[Capability and format control](../generated/color-representation/control-advertised-formats.wlfz) ·
[Recording](../runs/phase4/color-representation/generated/color-representation/control-advertised-formats/repro.log)

The associated child continues to accept both advertised setters and
the next RGB commit after the manager is destroyed. A separate
no-content commit accepts staged chroma, alpha and matrix values.
Destroying the child stages the reset, and a later RGB attach and
commit completes before the surface is associated again. The
inert-child comparison successfully destroys the child after the
surface is gone. The original inert-versus-invalid error precedence
finding retains its archived controls.
[Live child](../generated/color-representation/control-live-child-after-manager.wlfz) ·
[Staged reset](../generated/color-representation/control-stage-commit-reset.wlfz) ·
[Inert child](../generated/color-representation/control-destroy-inert-child.wlfz) ·
[Proof audit](../runs/phase4/color-representation/proof.log)

Short positive controls reproduce the chroma-on-RGB gap with both
XRGB8888 and single-pixel RGBA. Each uses the advertised identity
pair with valid location 1, then performs a confirming sync after
the metadata commit. The combined checker reaches `colorRepresentation.chromaOnRgb`
on the intended commits at operations 17 and 16, respectively.
Isolating the SHM capability burst in its own barrier removed the
width-bound stop from the first XRGB8888 run. These observations
record an allowed local disposition for the existing gap key.
[XRGB8888](../generated/color-representation/gap-chroma-location-with-rgb.wlfz) ·
[Single pixel](../generated/color-representation/gap-chroma-location-single-pixel.wlfz) ·
[XML](../../../protocols/wayland-protocols/staging/color-representation/color-representation-v1.xml#L409)

All seven summaries were `compositor ok`. Replay confirmed five
consistent connection prefixes and two named gap stops. The color
representation denominator stayed at 18 registered clauses, with
full evidence increasing from 14 to 15. [Replay](../runs/phase4/color-representation/replay.tsv)
