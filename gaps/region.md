# Core regions

`wl_compositor.create_region` creates an empty resource; `wl_region.add`
and `.subtract` edit its set by union and set difference. The representation
checks the newest rectangle containing a point; older operations continue
to apply outside that rectangle. Destroy retires that incarnation. The
core `wl_display.invalid_object` error, not a region error enum, covers
stale object IDs.
[XML](../../../protocols/wayland/wayland.xml#L3147) ·
[Wire control A](../runs/c4/region-a/targeted/region/destroyed-id-wire/repro.log) ·
[Wire control B](../runs/c4/region-b/targeted/region/destroyed-id-wire/repro.log)

The setters copy the value, not the resource. Surface property publication
uses the shared commit/subsurface queue, including the distinction between
null input (infinite), an empty input region, and null opaque (empty).
Replay can check accepted requests and object lifetime, not actual opacity,
clipping or pointer/touch hit testing. Cursor and drag-icon input policy
is not inferred from the stored region. The [snapshot probe](../targeted/region/snapshots.wlfz)
confirms request completion; the invariants check the copied value. The
[input control](../targeted/region/input-hit-control.wlfz) independently
observed motion in the retained area at op 49, leave over the copied hole
at 53, no re-entry after the uncommitted null setter, and re-entry at 65
following commit. Both [A](../runs/c4/region-a/targeted/region/input-hit-control/repro.log)
and [B](../runs/c4/region-b/targeted/region/input-hit-control/repro.log) agree.
[XML](../../../protocols/wayland/wayland.xml#L1665)

The rectangle arguments are signed ints. The XML specifies union and
subtraction of the specified rectangle but gives neither a meaning nor
an error for a negative extent. Replay stops at `wl_region.negativeExtent`.
Both [A](../runs/c4/region-a/targeted/region/negative-extent/repro.log) and
[B](../runs/c4/region-b/targeted/region/negative-extent/repro.log) completed
through sync without an error. They do not identify the resulting shape.
Zero area is an empty set in the model.
