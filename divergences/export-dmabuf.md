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
