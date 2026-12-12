# Viewporter conformance controls

The archived baseline already had full evidence for all 14 XML-backed
clauses. Three additional headless controls completed every operation with
`compositor ok`. Two replayed as consistent and one reached the existing
synchronized-subsurface application boundary.
[Combined replay](../../runs/phase4/viewporter/replay.tsv)

| Program | Recorded and modeled outcome | Client time |
| --- | --- | ---: |
| [Retire viewport after surface](retire-viewport-after-surface.wlfz) | The viewport's destination setter completes after its manager retires. After the surface retires, the viewport destructor at op 11 completes through op 12, exercising the destructor exception to the retired-surface rule. [Recording](../../runs/phase4/viewporter/retire-viewport-after-surface/repro.log) | 7 ms |
| [Fractional edge crop](fractional-edge-with-destination.wlfz) | Rotating and scaling a 128×64 buffer gives a 32×64 source extent. The crop starts at (19.5, 48), ends at (32, 64), and supplies a 24×16 destination. The initial commit, subsequent source unset, subsequent destination unset, and destructor removal each replay as accepted. [Recording](../../runs/phase4/viewporter/fractional-edge-with-destination/repro.log) | 7 ms |
| [Synchronized subsurface crop](synchronized-subsurface-crop.wlfz) | A synchronized child with a null buffer stages crop and destination and commits before the parent. The headless run completes through ordered teardown. Replay is inconclusive at child commit op 11 with `viewporter.subsurfaceApplication`. [Recording](../../runs/phase4/viewporter/synchronized-subsurface-crop/repro.log) | 6 ms |

The lifetime and geometry controls exercise permitted behavior beside the
two error-precedence overlaps. The archived single-fault recordings and the
Lean witnesses still establish the competing guards. These positive
controls leave the selected error identity on each overlap open. The
subsurface recording establishes acceptance of the request sequence. The
checker lacks a model of when pending crop state applies through a
synchronized parent commit, and the recording has no content-size
observation for the null-buffer child.
[Viewport XML](../../../../protocols/wayland-protocols/stable/viewporter/viewporter.xml#L88)
· [Gap audit](../../gaps/viewporter.md)
· [Model witnesses](../../model/Wayland/Proto/ViewporterInvariants.lean)

Each program ran through `tools/run-program.sh` and the combined
`replay --coverage` executable. No new divergences or abnormal summaries
were recorded.

## Named gaps (gap round)

Both names are only reachable when the indivisible buffer is retained from an earlier commit. Core
`commitSizeFault` checks only a newly attached buffer. When the commit itself attaches the 3×3 buffer at
scale 2, `combineConstraints` in `Replay.lean` used to merge the viewporter site with the core
`invalid_size` rejection into `core.requestConstraintOverlap`, which hid both names. A required error
meeting an XML-open site now keeps the open site's name, still requires an error, and keeps both clause
lists. The attached-buffer controls show that path.

| Gap | Program | Replay | What sway did |
| --- | --- | --- | --- |
| `viewporter.bufferGeometry` | [gap-buffer-geometry](gap-buffer-geometry.wlfz) | inconclusive, op 23 | A 3×3 buffer is committed at scale 1, then scale 2 and a 1×1 source are committed without a new attach. That commit completes with no error. |
| `viewporter.commitUncertainPrecedence` | [gap-commit-uncertain-precedence](gap-commit-uncertain-precedence.wlfz) | consistent, with `COVERED … gap viewporter.commitUncertainPrecedence 23 24` | The same sequence with a 1.5×1 source and no destination got `wp_viewport` error 1 (`bad_size`). |

Controls that attach in the same commit:
- [control-attached-buffer-geometry](control-attached-buffer-geometry.wlfz) is divergent. sway sends no `invalid_size` for the newly attached 3×3 buffer at scale 2, which is the deviation `viewporter/indivisible-buffer-no-invalid-size`.
- [control-attached-uncertain-precedence](control-attached-uncertain-precedence.wlfz) got `bad_size`. Its replay is consistent and covers `viewporter.commitUncertainPrecedence` at op 21, with `wl_surface.commit.invalid_size` and `wp_viewport.commit.bad_size` as its clauses.

[Replay](../../runs/phase4/viewporter/s4g/replay.tsv)
