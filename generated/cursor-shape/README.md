# Cursor-shape conformance controls

Three headless recordings completed every operation with `compositor ok`.
All three combined replays were consistent. Full clause coverage rose
from 8 of 12 to 10 of 12.
[Combined replay](../../runs/phase4/cursor-shape/replay.tsv)

| Program | Recorded and modeled outcome | Client time |
| --- | --- | ---: |
| [Ignore stale serial](wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz) | Pointer enter serial 3 first supports a version-2 `all_resize` request. After leave serial 4 and new enter serial 5, op 35 sends the valid `default` shape with serial 4. The barrier at op 36 credits `wp_cursor_shape_device_v1.set_shape.ignore_serial`. [Recording](../../runs/phase4/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial/repro.log) | 4 ms |
| [Unfocused shape](wp_cursor_shape_device_v1.set_shape.unfocused.wlfz) | After the focused `all_resize` request and pointer leave, op 32 uses the latest valid enter serial with the `default` shape. The barrier at op 33 credits `wp_cursor_shape_device_v1.set_shape.unfocused`. [Recording](../../runs/phase4/cursor-shape/wp_cursor_shape_device_v1.set_shape.unfocused/repro.log) | 4 ms |
| [Retire source proxy before device](control-source-proxy-teardown.wlfz) | A version-1 shape device survives pointer release and manager destruction. Its own destructor at op 12 completes through the barrier at op 16. [Recording](../../runs/phase4/cursor-shape/control-source-proxy-teardown/repro.log) | 2 ms |

The current recorder observes focus, serials and processing barriers.
The model checks that the stale or unfocused request preserves cursor
state. Cursor-pixel readback would be needed to assess the compositor's
actual cursor image. Both controls use valid enums and leave the
invalid-enum/stale-serial error-precedence overlap open. The retirement
control establishes destructor availability and leaves later shape
selection on a retired source and constructor behavior on inactive
sources open.
[Set-shape XML](../../../../protocols/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml#L137)
· [Gap audit](../../gaps/cursor-shape.md)
· [Model proofs](../../model/Wayland/Proto/CursorShapeInvariants.lean)

The two remaining zero rows are
`wp_cursor_shape_manager_v1.get_tablet_tool_v2.create` and
`wp_cursor_shape_device_v1.tablet_removed.inert`. Both require an
announced tablet-tool resource. The headless tablet input control could
not add a tablet and recorded no tool announcements.
[Tablet input control](../../runs/phase4/tablet-v2/input-control/repro.log)

Each program ran through `tools/run-program.sh` and the combined
`replay --coverage` executable. The results contain zero new divergences,
skipped operations, degraded operations, or abnormal summaries.

## Named gap programs (s4g)

Recordings and replay: `runs/phase4/cursor-shape/s4g/`.

| Program | Gap | Target op | Compositor behaviour |
| --- | --- | --- | --- |
| [gap-inactive-constructor-source.wlfz](gap-inactive-constructor-source.wlfz) | `cursorShape.inactiveConstructorSource` | 13 | `get_pointer` for a `wl_pointer` after the seat dropped to `capabilities(0)` (the only virtual pointer was destroyed). Accepted; a later `set_shape` on the device is accepted silently. |
| [gap-invalid-and-stale.wlfz](gap-invalid-and-stale.wlfz) | `cursorShape.invalidAndStale` | 44 | `set_shape` with a serial that is not the latest `wl_pointer.enter` serial and shape 9999. Device error `invalid_shape` (1, "Invalid shape 9999"): shape validation precedes the serial check. |
| [gap-latest-serial-unobserved.wlfz](gap-latest-serial-unobserved.wlfz) | `cursorShape.latestSerialUnobserved` | 14 | A virtual pointer on c1 gives the seat a pointer; c0's `wl_pointer` never got `enter`; `set_shape(1, default)`. Ignored silently (no error, no event). The model now credits `set_shape.ignore_serial` here, so the replay is consistent. |
| [gap-source-activity-unknown.wlfz](gap-source-activity-unknown.wlfz) | `cursorShape.sourceActivityUnknown` | 16 | The client releases its `wl_pointer`, then calls `set_shape(1, default)` on the device made for it. Accepted silently (no error). |


## Named gaps without programs

- `focusUnobserved`: evidence fallback: needs a latest-enter serial with neither a current focus nor a later `leave`. A probe that destroyed the entered surface got `wl_pointer.leave` with a null surface, and replay stopped at that leave (`wl_pointer.leave.clear_focus`) before `set_shape`, so the probe was dropped.
- `invalidConstructorArguments`: needs a non-fresh new_id or a dead `wl_pointer`/tablet tool argument, i.e. a malformed `rawreq`; not an ordinary session.

