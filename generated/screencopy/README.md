# Screencopy conformance controls

All four programs completed with `compositor ok`, with no skipped
client operations, failed controls, or protocol errors. The Phase 3
checker stopped at `wl_buffer.release` on each prefix. After recognizing
the exact SHM buffer used by a successful copy, the combined checker
accepts all three successful captures through their final syncs and
the clip control remains inconclusive. Full evidence rises from 12 of
18 to 14 of 18 clauses through the manager and frame destructor clauses.
[Record results](../../runs/phase4/screencopy/record.tsv) ·
[Phase 3 replay](../../runs/phase4/screencopy/replay-phase3.tsv) ·
[First Phase 3 stops](../../runs/phase4/screencopy/first-phase3-stop.tsv) ·
[Fixed replay](../../runs/phase4/screencopy/replay.tsv)

| Program | Observation |
| --- | --- |
| [Copy after manager release](capture-after-manager-release.wlfz) | Destroyed the manager at op 6 while the version-3 frame remained alive, copied into an exact SHM offer, and observed `ready` and buffer release at op 15. The frame destructor at op 16 completed through the op 20 sync. The SHM offer was the only offer type before `buffer_done`. [Recording](../../runs/phase4/screencopy/generated/screencopy/capture-after-manager-release/repro.log) |
| [Flags and damage order](gap-damage-flags-order.wlfz) | The version-2 SHM offer completed enumeration. A successful damage copy emitted `flags(0)`, `damage(0, 0, 1280, 800)`, and `ready` in that order at op 13. [Recording](../../runs/phase4/screencopy/generated/screencopy/gap-damage-flags-order/repro.log) |
| [Region straddling the output](clip-positive-region.wlfz) | The recorded logical size was 1280 by 800. The requested 32 by 32 region at 1264, 784 intersects the output over 16 by 16. The server advertised 32 by 32 at op 8 and delivered `failed` and buffer release at op 16. [Recording](../../runs/phase4/screencopy/generated/screencopy/clip-positive-region/repro.log) |
| [Contained region](region-within-output.wlfz) | The same origin with a 16 by 16 request produced the matching 16 by 16 offer at op 8 and `ready` and release at op 16. This is a positive control for the clip program. [Recording](../../runs/phase4/screencopy/generated/screencopy/region-within-output/repro.log) |

The SHM observation now associates an accepted copy with its known
buffer incarnation. A validated successful `ready` permits release of
that buffer, and release consumes this evidence. The proofs check that
an unrelated buffer, an unfinished or failed copy, and a second release
do not gain that permission. Both declarations print only standard
axioms, `[propext, Classical.choice, Quot.sound]`.
[Model](../../model/Wayland/Proto/ShmBufferReplay.lean) ·
[Proofs](../../model/Wayland/Proto/ShmBufferInvariants.lean) ·
[Build log](../../runs/phase4/screencopy/build.log)

The clipping sentence fixes the logical capture bounds, while the
frame description permits failure at any point before `ready`. The
failed exchange provides no captured pixels or successful buffer layout
for comparison. The contained request supplies a successful control for
the same headless output.
[Region XML](../../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L57) ·
[Frame XML](../../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L83)

## Remaining clauses

| ID | Boundary |
| --- | --- |
| `zwlr_screencopy_frame_v1.copy.after_failure` | The clip program destroys its failed frame. The replay diagnostic reflects a possible hidden failure before the compositor processed the copy request. |
| `zwlr_screencopy_frame_v1.copy.already_used` | A full error attribution requires a deliberate repeat-copy control. Existing archived evidence is open on attribution. |
| `zwlr_screencopy_frame_v1.copy.before_offers_complete` | The successful programs wait until offer enumeration is complete. The XML leaves early copy disposition open. |
| `zwlr_screencopy_frame_v1.linux_dmabuf.dmabuf_layout` | No DMA-BUF offer appeared in the version-3 recordings before `buffer_done`. The offer depends on compositor support. |

The earlier fault-overlap witness and the isolated erroneous-copy
recordings remain in the source-anchored audit. This slice includes
ordinary positive copy and lifetime controls plus the bounded region
comparison. [Gap audit](../../gaps/screencopy.md) ·
[Finding index](../../divergences/screencopy.md)

## Named gaps without programs

- `unavailableCopyChoice`: attribution fallback: fires only when an observed rejection (`rejectAttributes`) meets a buffer the model deems compatible on an offered frame; every other phase/flag combination selects a clause. Needs a compositor mis-rejection, not a client session.

