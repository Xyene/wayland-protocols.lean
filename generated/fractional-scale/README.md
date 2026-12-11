# Fractional-scale conformance controls

All five fractional-scale clauses already had full evidence. Four new
headless programs exercised the three recorded gaps and re-association.
All four completed with `compositor ok`, without failed control commands,
skipped operations, or protocol errors. The Phase 3 combined checker
returned three consistent prefixes and one inconclusive prefix.
[Recordings](../../runs/phase4/fractional-scale/record.tsv) ·
[Combined replay](../../runs/phase4/fractional-scale/replay.tsv)

- A mapped surface first received `preferred_scale(120)`. The client
  destroyed the manager, role and surface, then completed a sync
  while the scale add-on still lived. After an output scale change,
  `wl_output.scale(2)` arrived at operation 36. No further preferred
  scale was observed before the add-on destructor at operation 37
  or its confirming sync at operation 39. The XML specifies when
  scale-object destruction stops suggestions and leaves the
  surface-retirement interval open.
  [Program](gap-orphan-event-lifetime.wlfz) ·
  [Recording](../../runs/phase4/fractional-scale/generated/fractional-scale/gap-orphan-event-lifetime/repro.log) ·
  [XML](../../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L85)
- The live-scale program received numerator 120 at the first buffered
  commit's sync. It then set output scales 1.25, 1.25 and 2.5,
  with surface commits and syncs after each setting. The bound output
  reported integer scales 2, 2 and 3. The original and replacement
  add-ons received no further preferred value during the recorded
  intervals. The event specification fixes a denominator of 120 and
  gives no initial deadline, lower bound or repeat suppression rule.
  [Program](gap-suggestion-domain-and-timing.wlfz) ·
  [Recording](../../runs/phase4/fractional-scale/generated/fractional-scale/gap-suggestion-domain-and-timing/repro.log) ·
  [XML](../../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L92)
- At a preferred scale of 180/120 on the parent, the child used a
  position of 1, 1 and a viewport destination of 101 by 51. The two
  successive child buffers rounded 151.5 by 76.5 down and up. Each
  produced a frame callback after the parent commit, at operations
  45 and 52. The checker confirms the child's viewport destination
  at operation 33 and reaches the frontier bound at the first
  buffered child sync. The viewporter model marks applying a crop
  on a subsurface as `viewporter.subsurfaceApplication`. The trace
  records accepted submissions and frame callbacks. The actual
  pixel position and dimensions are outside its observations, and the
  XML leaves subsurface rounding open.
  [Program](gap-subsurface-rounding.wlfz) ·
  [Recording](../../runs/phase4/fractional-scale/generated/fractional-scale/gap-subsurface-rounding/repro.log) ·
  [XML](../../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L28) ·
  [Model boundary](../../model/Wayland/Proto/Viewporter.lean#L317)
- The client detached the first add-on, completed a sync, then
  requested a replacement on the same surface. Replay credits
  the association at operation 7 through operation 8. Existing
  proofs establish the constructor partition and describe the
  reachable duplicate-constructor branch tested in the archive.
  [Program](reassociate-after-detach.wlfz) ·
  [Recording](../../runs/phase4/fractional-scale/generated/fractional-scale/reassociate-after-detach/repro.log) ·
  [Invariants](../../model/Wayland/Proto/FractionalScaleInvariants.lean) ·
  [Archived duplicate probe](../../targeted/surface-timing/fractional-duplicate.wlfz)

Coverage stays at 5/5. The recorded gap keys and classification are
unchanged. No new divergent verdict appeared.
