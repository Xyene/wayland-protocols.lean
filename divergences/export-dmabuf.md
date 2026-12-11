# Export DMA-BUF archived replay

The Seat × ExportDmabuf checker replayed 338 matching corpus programs in 8.33 s. There are no targeted matches. It reported 363 consistent and 1,110 inconclusive connection prefixes, zero divergences and zero tool failures. The Seat-only baseline took 7.89 s and reported 358 consistent, 1,115 inconclusive and zero divergences. All five changes promoted previously unsupported prefixes to consistent. [Replay](../runs/phase3-export-dmabuf-worker/replay.tsv) · [Comparison](../runs/phase3-export-dmabuf-worker/compare.tsv)

| Clause effect | Evidence rows | First retained example |
| --- | ---: | --- |
| Manager bind | 27 | [00399](../programs-all/00399.wlfz) |
| Capture output | 107 | [00399](../programs-all/00399.wlfz) |
| Destroy manager and preserve frames | 2 | [01468](../programs-all/01468.wlfz) |
| Destroy frame | 61 | [00399](../programs-all/00399.wlfz) |
| Cancel before ready | 24 | [00008](../programs-all/00008.wlfz) |
| Remember permanent failure | 11 | [03344](../programs-all/03344.wlfz) |

The archived suite confirms 6 of 11 clause IDs. It does not exercise frame description, validating the advertised descriptor count, descriptor transfer, readiness or its timestamp check. Raw pilot logs contain 54 temporary and 38 permanent cancellations and no resizing cancellation, `frame`, `object` or `ready`. These are raw delivery counts, including prefixes stopped earlier by unrelated protocol coverage or recording boundaries. [Archive evidence](../runs/phase3-export-dmabuf-worker/archive-evidence.txt)

Triage found three XML gaps and zero confirmed compositor deviations. The archived signed cursor value and the post-unplug permanent cancellations are compatible with the protocol sentences at the cited locations. Descriptor index ordering remains open in the XML and lacks an archived event. [Gap audit](../gaps/export-dmabuf.md) · [Machine-readable findings](export-dmabuf.json)

## Targeted conformance probes

Four programs completed with `compositor ok` and consistent replay.
They recorded seven temporary and two permanent cancellations. The
manager retirement control receives a cancellation after sending the
manager destructor and destroys the surviving frame after a confirmed
roundtrip. The overlay comparison sends 0, 1, and 255 on the same output.
Each frame reaches temporary cancellation and can be destroyed. The
cancellations supply no cursor composition evidence.
[Manager retirement](../generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) · [Overlay comparison](../generated/export-dmabuf/gap-overlay-cursor-encoding.wlfz) · [Record statuses](../runs/phase4/export-dmabuf/record.tsv) · [Replay](../runs/phase4/export-dmabuf/replay.tsv)

The replacement control starts on `HEADLESS-1` registry name 55 and
receives temporary cancellation. Disabling the output removes name 55.
The two retained bindings both receive permanent cancellation. Enabling
the output advertises `HEADLESS-1` again under name 56. A fresh capture
again receives temporary cancellation. The cancellation reasons differ
between the old bindings and the new one. Successful capture and XML
source identity across replacement remain open.
[Replacement control](../generated/export-dmabuf/gap-permanent-source-identity.wlfz) · [Replacement recording](../runs/phase4/export-dmabuf/generated/export-dmabuf/gap-permanent-source-identity/repro.log)

Coverage remains 6 of 11. The capture of a headless output with a
committed layer surface received temporary cancellation before any frame
description. No real control delivered `frame`, `object` or `ready`, so
the frame description, advertised descriptor count, descriptor transfer,
readability and timestamp IDs are still open. Synthetic normalized
fixtures reach all five IDs with an ordered object index pair and with a
repeated index on distinct planes. Both check consistently. Those fixtures
exercise the checker's descriptor-count projection.
[Mapped capture](../generated/export-dmabuf/gap-descriptor-index-layout.wlfz) · [Mapped capture recording](../runs/phase4/export-dmabuf/generated/export-dmabuf/gap-descriptor-index-layout/repro.log) · [Ordered-index fixture](../runs/phase4/export-dmabuf/ordered-indices.tsv) · [Repeated-index fixture](../runs/phase4/export-dmabuf/reused-index.tsv)

The targeted invariant build passed with standard Lean axioms. The proofs
cover the two simultaneous effects of permanent cancellation and frame
survival after manager destruction.
[Build and axiom audit](../runs/phase4/export-dmabuf/build.log)
