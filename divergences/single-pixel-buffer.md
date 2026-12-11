# Single-pixel buffer divergence triage

One protocol gap and zero confirmed compositor deviations or remaining model bugs. The gap concerns how to interpret RGBA inputs with a color component above alpha. [Gap and overlap audit](../gaps/single-pixel-buffer.md) · [Findings](single-pixel-buffer.json)

The scratch replay compared XDG plus the single-pixel factory with XDG alone. It replayed 381 matching archived inputs in 8.78 seconds, with 5 from `programs/` and 376 from `programs-all/`. No targeted input matched this factory. Verdict counts include the suite's harness rows. [Factory replay](../runs/phase3-single-pixel-worker/replay.tsv) · [Baseline replay](../runs/phase3-single-pixel-worker/baseline.tsv)

| Verdict | XDG baseline | XDG with single-pixel factory |
| --- | ---: | ---: |
| Consistent | 369 | 371 |
| Inconclusive | 1163 | 1161 |
| Divergence | 62 | 62 |

Connections `c0` in `01152.wlfz` and `03160.wlfz` moved from inconclusive at their first factory constructor to consistent. Fifteen other inconclusive diagnostics changed position or reason without a verdict change. Every baseline divergence retained its verdict and diagnostic. The isolated adapter covers factory requests. Shared `wl_buffer` destruction and release are replayed by the separate buffer component in the combined model. [First program](../programs-all/01152.wlfz) · [First recording](../runs/pilot/programs-all/01152/repro.log) · [Second program](../programs-all/03160.wlfz) · [Second recording](../runs/pilot/programs-all/03160/repro.log)
