# XDG foreign gaps

The model covers both revisions of the exporter, importer, exported
reference and imported reference. Export eligibility uses shared surface
incarnations, permanent roles and live role metadata. Each revision has
its own handle table. Import of a live locally observed handle identifies
that export. For other handles the checker retains external-export and
unavailable alternatives. This captures an inference limit of the
connection-local observation contract. [Version 1 XML](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v1.xml) · [Version 2 XML](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml)

## Invalid surfaces and retired roles

Version 1 says, “Only xdg_surface surfaces may be exported.” It also
requires a toplevel `xdg_surface` as the child of `set_parent_of`. Both
interfaces lack a protocol-specific error enum. The model reports a gap
for the request disposition. The archive captures undefined numeric
error codes on both v1 interfaces. Core `wl_display.error` gives a
separate rule for code identity. [Version 1 export](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v1.xml#L72) · [Version 1 parent request](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v1.xml#L161) · [Core error](../../../protocols/wayland/wayland.xml#L71)

Version 2 requires `invalid_surface` for a surface that fails the
“xdg_toplevel equivalent” requirement. The text leaves the lifetime
interpretation open when the permanent role survives destruction of
the role object. The model distinguishes a live toplevel, a retired
role and an unconstructed or other surface. The v2 control returns code
0 before the first toplevel constructor. Another trace returns code 0 on
re-export after destruction of a live toplevel. [Version 2 export](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml#L80) · [Unconstructed control](../runs/pilot/programs-all/01276/repro.log) · [Retired-role recording](../runs/pilot/programs-all/01544/repro.log)

## Invalidated references and parent topology

`destroyed` invalidates the relationship. The XML leaves the handling
of a subsequent `set_parent_of` open. In program 0018, the importer
receives `destroyed` for reference 27 at operation 60, then sends
`set_parent_of` through reference 27 at operation 66. The ensuing
same-client roundtrip at operation 68 completes without a protocol
error. It establishes request processing and leaves the window’s
stacking unobserved. [Event XML](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml#L190) · [Program](../programs/0018.wlfz) · [Recording](../runs/pilot/programs/0018/repro.log)

The model stores ownership of requested relationships. Live lookup
requires a surviving child incarnation, its live role incarnation and
a live imported reference. For local references it also requires the
original export and its surface. This projection describes request
provenance. Compositor stacking, parent mapping, reparenting after
unmap, and graph edges on other connections remain unobserved. The
foreign request names the same stacking and positioning semantics as
XDG Shell. It leaves open how to report a self or descendant parent
through an imported reference and whether to carry over the XDG Shell
error identity. A possible cycle through known local relationships
therefore yields a gap. [Foreign parent request](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml#L178) · [XDG Shell parent rules](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L663)

## Overlap audit

`exportGuardPartition` proves that each well-typed export context
selects one of three state clauses. Import origin alternatives represent
how the compositor can resolve a handle in an incompletely observed
namespace. Argument selection and resource lifecycle checks use the
shared receiver and typed argument phases.

`assignmentExcludesOtherClauses`, `cycleExcludesOtherFaults` and
`retiredExcludesInvalidChild` check the eight disjoint pairs among the
five parent clauses. Two remaining pairs have reachable witnesses in
the XDG Shell/foreign product. An unavailable source can coincide with an
invalid child or a child with retired role. The XML gives no priority
between these predicates. `invalidChildAndUnavailable` and
`retiredChildAndUnavailable` verify both overlaps and the open
disposition. Destructors and event clauses use distinct receivers or
message names. [Lean proofs](../model/Wayland/Proto/XdgForeignInvariants.lean)

## Evidence scope

Fourteen clause IDs have full archived evidence, including the two v2
invalid-surface code matches. A
local prefix permits a consistent explanation with a pending export
handle. Silence at the end of a recording alone gives weaker evidence
than a known delivered handle. Observed import invalidation and
connection-local typed lifetimes are the basis for the scope above.
[Replay of archived inputs](../runs/phase3-xdg-foreign-worker/replay.tsv)

The following clause IDs lack full replay evidence. The checker reaches
some of their guards and issues a named inconclusive verdict.

| Scope | Clause IDs |
| --- | --- |
| Export arguments | `zxdg_exporter_v1.export.invalid_surface`, `zxdg_exporter_v1.export.retired_role`, `zxdg_exporter_v2.export_toplevel.retired_role` |
| Manager retirement | `zxdg_exporter_v2.destroy.retire`, `zxdg_importer_v1.destroy.retire`, `zxdg_importer_v2.destroy.retire` |
| Imported-reference retirement | `zxdg_imported_v1.destroy.retire`, `zxdg_imported_v2.destroy.retire` |
| Version 1 parenting | `zxdg_imported_v1.set_parent_of.assign`, `zxdg_imported_v1.set_parent_of.invalid_surface`, `zxdg_imported_v1.set_parent_of.unavailable`, `zxdg_imported_v1.set_parent_of.retired_role`, `zxdg_imported_v1.set_parent_of.cycle` |
| Version 2 parenting | `zxdg_imported_v2.set_parent_of.unavailable`, `zxdg_imported_v2.set_parent_of.retired_role`, `zxdg_imported_v2.set_parent_of.cycle` |
