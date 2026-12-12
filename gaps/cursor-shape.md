# Cursor shape v1

The recorded registry advertises `wp_cursor_shape_manager_v1` version 2.
The manager constructs devices for pointer and tablet-tool objects. Each
device keeps its constructor source and negotiated version. Cursor changes
use the logical seat for pointers and the tool incarnation for tablets.
The first 34 shape values are available at version 1. Version 2 adds
`dnd_ask` and `all_resize`. Device destruction leaves the most recent
cursor image unchanged. [Protocol XML](../../../protocols/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml#L30)

## Stale serial and invalid enum

The `set_shape` description says, “The "shape" argument must be a valid
enum entry, otherwise the invalid_shape protocol error is raised.” It also
says, “The serial parameter must match the latest wl_pointer.enter or
zwp_tablet_tool_v2.proximity_in serial number sent to the client.
Otherwise the request will be ignored.” It supplies no precedence for a
request satisfying both guards.

`invalidAndStaleReachable` checks a prefix in the product of Seat and
CursorShape. It binds a seat with pointer capability, creates a surface,
pointer and shape device, and observes a pointer enter with serial 11.
The next request uses serial 12 and shape 0. Both reflected guards hold.
The checker reports the overlap as `cursorShape.invalidAndStale`. The
three archived `invalid_shape` errors use the observed enter serial. The
archive sends stale-looking serials with invalid enum values in
`04132`, but an earlier `wl_seat.get_pointer` fails before the shape
requests can be processed. [XML](../../../protocols/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml#L137) · [Proof](../model/Wayland/Proto/CursorShapeInvariants.lean) · [04132 recording](../runs/pilot/programs-all/04132/repro.log)

## Constructor on an inactive source

The constructors each describe obtaining a device from a typed source,
and specify that the shape device becomes inert on subsequent capability
or tool removal. The XML leaves initial behaviour open when a client
requests a new shape device from a pointer whose logical capability is
already absent, a pointer that predates the last capability addition, or
a tablet tool whose removal was announced while its proxy remains live.
The model reports `cursorShape.inactiveConstructorSource` if explicit
observation establishes one of these conditions. Existing devices marked
inert at removal stay inert across capability restoration. [Pointer constructor](../../../protocols/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml#L43) · [Tablet constructor](../../../protocols/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml#L54) · [Core capability lifecycle](../../../protocols/wayland/wayland.xml#L2030)

## Source proxy retirement

The removal sentences name logical device changes. They leave behaviour
after a client separately releases its source pointer or destroys its
tool proxy implicit. The model preserves the child and gives an
inconclusive verdict if `set_shape` then depends on the retired source's
activity. The child's own destruction remains available. The archived
slice contains no request with adequate processing evidence to determine
whether the surviving child can still select a cursor. [Pointer release](../../../protocols/wayland/wayland.xml#L2306) · [Shape device destruction](../../../protocols/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml#L129)

## Overlap and observations

Manager and device operations dispatch by receiver and operation.
`constructorsDisjoint` proves the two typed constructor guards exclude
each other. The two removal effects dispatch on distinct observed
events. On one `set_shape` request the inert guard excludes every
active-device clause. State guards for stale serial and invalid shape
exclude both effect clauses, which in turn require opposite focus
values. The proof file checks these exclusions, the version boundary,
the foreign-receiver frame, the role and core frame for a shape change,
and preservation of cursor and device state on the relevant destructors.
The stale serial and invalid enum pair above is the only pair of
`set_shape` clauses that can be enabled together. [Lean proofs](../model/Wayland/Proto/CursorShapeInvariants.lean)

The shared input model provides the latest observed pointer enter serial
and active focus by logical seat. Tablet serial and focus evidence comes
from the accepted tool's proximity events. A pointer seat with no enter has no latest serial to match, so `set_shape` is
ignored. An unknown tablet tool leaves `cursorShape.latestSerialUnobserved`,
and missing focus evidence leaves `cursorShape.focusUnobserved`.
No archived test observes the actual selected cursor image, including
the result of mixing surface and shape requests. The private image state
records the latest effective request justified by the current
projection. The replay can verify the shape error recipient and matched
serial history without inspecting output pixels. [Replay adapter](../model/Wayland/Proto/CursorShapeReplay.lean)

## Recorded named gaps (s4g)

- `cursorShape.inactiveConstructorSource`: [generated/cursor-shape/gap-inactive-constructor-source.wlfz](../generated/cursor-shape/gap-inactive-constructor-source.wlfz) op 13. `get_pointer` for a `wl_pointer` after the seat dropped to `capabilities(0)` (the only virtual pointer was destroyed). Accepted; a later `set_shape` on the device is accepted silently. Recording: `runs/phase4/cursor-shape/s4g/generated/cursor-shape/gap-inactive-constructor-source/repro.log`.
- `cursorShape.invalidAndStale`: [generated/cursor-shape/gap-invalid-and-stale.wlfz](../generated/cursor-shape/gap-invalid-and-stale.wlfz) op 44. `set_shape` with a serial that is not the latest `wl_pointer.enter` serial and shape 9999. Device error `invalid_shape` (1, "Invalid shape 9999"): shape validation precedes the serial check. Recording: `runs/phase4/cursor-shape/s4g/generated/cursor-shape/gap-invalid-and-stale/repro.log`.
- `cursorShape.latestSerialUnobserved`: [generated/cursor-shape/gap-latest-serial-unobserved.wlfz](../generated/cursor-shape/gap-latest-serial-unobserved.wlfz) op 14. No `wl_pointer.enter` was ever sent to the client; `set_shape` with serial 1 is ignored silently. The XML ("must match the latest wl_pointer.enter ... serial number sent to the client. Otherwise the request will be ignored") decides this case, so the model now treats a pointer device with no enter on its seat as a serial mismatch: the request is ignored by `wp_cursor_shape_device_v1.set_shape.ignore_serial`, and the program replays consistent. The gap name remains only for a tablet tool the replay never saw.
- `cursorShape.sourceActivityUnknown`: [generated/cursor-shape/gap-source-activity-unknown.wlfz](../generated/cursor-shape/gap-source-activity-unknown.wlfz) op 16. `set_shape` after the client released its `wl_pointer` is accepted silently. The XML only makes the device inert on capability removal.
