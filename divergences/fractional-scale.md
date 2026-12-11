# Fractional-scale replay triage

The native XDG and fractional-scale product replayed 231 archived inputs
in 9.71 seconds with zero tool failures. The selection comprised 213
corpus programs mentioning the manager or add-on and 18 surface-timing
controls, including the three fractional-scale probes. The same native
slice without fractional-scale took 9.74 seconds.

| Verdict | XDG baseline | XDG and fractional scale |
| --- | ---: | ---: |
| Consistent | 222 | 226 |
| Inconclusive | 657 | 653 |
| Divergence | 14 | 14 |

Four prefixes moved from inconclusive to consistent. Two changed
controls match complete scale lifecycle behavior. The other two match
the duplicate-constructor error. The same 14 prefixes already diverged
in the XDG baseline with fractional-scale requests outside its projection.
No comparator transition supports a fractional-scale deviation.
[Native replay](../runs/phase3-fractional-scale-worker/replay.tsv) · [Comparison](../runs/phase3-fractional-scale-worker/comparison.txt)

## Direct observations

- `fractional-duplicate` sends the second constructor at operation 6
  through a different manager and receives error 0 on that manager at
  operation 7. The XML requires `fractional_scale_exists` for a surface
  already associated with an add-on. Corpus `01554` also matches the full
  error identity on its second constructor at operation 18.
  [Probe](../targeted/surface-timing/fractional-duplicate.wlfz) · [Recording](../runs/surface-timing/targeted/surface-timing/fractional-duplicate/repro.log) · [Corpus recording](../runs/pilot/programs-all/01554/repro.log) · [Constructor XML](../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L65)
- `fractional-lifetime` retires the manager, surface and add-on in that
  order, then completes two syncs. The manager XML specifically preserves
  child objects. The XML leaves events between surface retirement and
  child teardown open.
  [Probe](../targeted/surface-timing/fractional-lifetime.wlfz) · [Recording](../runs/surface-timing/targeted/surface-timing/fractional-lifetime/repro.log) · [Manager destructor XML](../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L51)
- `fractional-mapped` receives `preferred_scale(120)` during the
  roundtrip at operation 19 and completes the remaining syncs. Its
  native slice reaches the unsupported viewporter constructor at
  operation 6. The event clause has native coverage from `01160` and
  `04348`, where a retained explanation reaches a suggestion at
  operation 22 before the observation boundary closes.
  [Mapped probe](../targeted/surface-timing/fractional-mapped.wlfz) · [Recording](../runs/surface-timing/targeted/surface-timing/fractional-mapped/repro.log) · [Corpus recording](../runs/pilot/programs-all/01160/repro.log) · [Event XML](../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L92)

All five protocol clause IDs have full recorded evidence. The positive
scale values seen in the selected raw recordings represent scales 1,
1.25, 1.5 and 2. The finding inventory records three specification gaps
and zero compositor deviations or model bugs.
[Coverage rows and controls](../runs/phase3-fractional-scale-worker/comparison.txt) · [Gaps](../gaps/fractional-scale.md)
