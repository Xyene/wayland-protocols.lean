# Seat, pointer, keyboard and touch gaps

## Cursor role and enter serial

The `wl_pointer.set_cursor` description requires a protocol error if
the surface already has another role. It also says, “The serial
parameter must match the latest wl_pointer.enter serial number sent to
the client. Otherwise the request will be ignored.” Both predicates
hold when the request uses an old serial and targets a surface with a
toplevel or subsurface role. The XML gives each predicate a specific
effect and gives neither precedence. The model reports
`seat.cursorRoleAndSerial`. The Lean theorem
`cursorOverlapReachable` builds a seat, pointer and roled surface and
proves that both clauses are enabled in the resulting state.
[Cursor XML](../../../protocols/wayland/wayland.xml#L2155)
· [Reachability proof](../model/Wayland/Proto/SeatInvariants.lean)

Archived program 02032 sends serial 65535 to a pointer on a client
whose most recently logged pointer enters use serial 14. The cursor
target is the layer surface's underlying core surface. The connection
receives a role-conflict diagnostic in a fatal error on the core
surface. Program 00481 supplies a stale-serial control with a fresh
surface and a confirmed roundtrip. The recordings distinguish the
two setups while leaving the XML precedence question open.
[Overlap program](../programs-all/02032.wlfz)
· [Overlap recording](../runs/pilot/programs-all/02032/repro.log)
· [Stale-only program](../programs-all/00481.wlfz)
· [Stale-only recording](../runs/pilot/programs-all/00481/repro.log)

## Constructor after a seat global is removed

`wl_registry.global_remove` guarantees that the bound resource
persists and that requests to it are ignored until the client
destroys it. For a constructor received in this interval, the
availability and lifetime of the supplied new object ID are unclear
in the seat XML. The model marks a device constructor on a removed
seat as `seat.ignoredConstructorAfterRemoval` and still admits
release of the seat proxy. A later global can legally reuse the
retired seat's human-readable name, including while an old proxy
remains alive. No archived prefix reaches the constructor gap in
the isolated seat sweep.
[Registry removal XML](../../../protocols/wayland/wayland.xml#L166)
· [Seat name XML](../../../protocols/wayland/wayland.xml#L2109)

## Clause overlap audit

For each of the three device constructors, the error guard and the
allocation guard are complementary under a fixed capability-history
choice. The `pointerCapabilityExclusive`, `keyboardCapabilityExclusive`
and `touchCapabilityExclusive` lemmas give the exclusion. The
ignored-constructor clause for global removal runs before these device
rules because the core explicitly says to ignore requests on the
retired binding. The two cursor guards can both be enabled with
incompatible effects, as shown above. Other cursor effects apply
after those guards. Release predicates are disjoint by the receiver's
interface and version checks.

Concurrent event requirements share one transition when their
effects agree. A keyboard press requires both a compatible key
state and, at version 4 or later, the prior repeat-info event. The
first permits the key-state update and the second checks ordering.
A pointer enter and a warp are incompatible within one frame. A
matching axis event clears pending entries in both axis-metadata queues. A repeated relative-direction event for one axis before the
corresponding axis event leaves the assignment of metadata to the
same axis ambiguous. The model checks forward pairing and leaves
that assignment open. No seat-only prefix exercises those overlap
cases.
[Pointer frame and axis XML](../../../protocols/wayland/wayland.xml#L2308)
· [Keyboard key XML](../../../protocols/wayland/wayland.xml#L2666)

## Observation boundaries

A first snapshot gives current capabilities; a device may have
existed before the bind. When a recorded snapshot omits a capability
and no earlier observed snapshot establishes it, replay explores
both histories. A successful constructor records the inferred
historical bit and preserves the observed current bit. The selected
branch is part of the witness.
[Capability XML](../../../protocols/wayland/wayland.xml#L2030)

A frame or connection prefix can end with paired output pending.
The model checks logical focus per proxy and checks pointer frame
pairing when the closing frame is observed. It does not infer the
contents of the opaque keyboard enter key array or the physical
scrolling device. Keymap FD data, cursor pixels, keyboard modifier
state and the timing of the required modifiers event following a
keyboard enter remain observation boundaries. Touch contact lifetime
is checked at the event boundary; gesture classification and contact
geometry are projected out.
[Keyboard XML](../../../protocols/wayland/wayland.xml#L2578)
· [Touch XML](../../../protocols/wayland/wayland.xml#L2759)
