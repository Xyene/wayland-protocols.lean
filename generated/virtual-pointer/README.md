# Virtual-pointer conformance

All seven headless programs completed every operation with
`compositor ok` and received consistent combined-model verdicts. Full
clause coverage went from 13/17 to 15/17. The two new full clauses
are the [manager destructor](zwlr_virtual_pointer_manager_v1.destroy.retire_manager.wlfz)
and [pointer destructor](zwlr_virtual_pointer_v1.destroy.retire_pointer.wlfz).
A [lifetime control](control-manager-lifetime-button.wlfz) destroys
the manager first and confirms ordinary press and release delivery
through the surviving pointer.

The [absolute-boundary control](control-absolute-boundaries.wlfz)
submits both inclusive coordinate endpoints with nonzero extents. The
two uncovered clause IDs concern a version-2 constructor on a version-1
receiver and coordinates outside the declared ranges. The first needs a
version-gated negative control and the second has an XML-open result.
The invalid button state and competing version/freshness faults likewise
have no positive witness. [Clause and gap audit](../../gaps/virtual-pointer.md)

The grouping, wheel-tilt version and physical output mapping cases
have dedicated observations. The second headless output was
disabled during the routing control, while the first output and the
virtual device remained live. [Triaged observations](../../divergences/virtual-pointer.md#phase-4-headless-controls) ·
[Recordings](../../runs/phase4/virtual-pointer/record.tsv) ·
[Replay](../../runs/phase4/virtual-pointer/replay.tsv)

## Session 4 clauses

[Record](../../runs/phase4/virtual-pointer/s4/record.tsv) ·
[Replay](../../runs/phase4/virtual-pointer/s4/replay.tsv) ·
[Triage](../../divergences/virtual-pointer.md#phase-4-session-4-programs)

| Program | Target op | Outcome |
| --- | ---: | --- |
| [motion_absolute.out_of_range](zwlr_virtual_pointer_v1.motion_absolute.out_of_range.wlfz) | 5 | gap-inconclusive `virtualPointer.absoluteOutOfRange`; accepted, no error |
| [create_virtual_pointer_with_output.since_version_2](zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.since_version_2.wlfz) | 6 | recording shows `wl_display.invalid_method` (XML-consistent); replay `rawreq bypasses typed protocol checks` |

### Remaining clauses

- `create_virtual_pointer_with_output.since_version_2`: a typed request
  is `skip:since`, and the decoder turns `rawreq` into an opaque record,
  so this clause can't produce a `COVERED` row (same limit as the
  layer-shell `since` programs).

## Named gaps without programs

- `axisClauseOverlap`: unreachable overlap: the four axis clauses partition (axis valid or not) x (scroll, stop, discrete), so exactly one is active.
- `constructorErrorOverlap`: needs `create_virtual_pointer_with_output` on a v1 manager (rawreq past the `since` gate) with an argument that is not a live seat/output, i.e. a malformed wire message.
- `opaqueBinding`: evidence fallback: the seat or output argument could not be decoded from the recording.
- `unknownPointer`: evidence fallback: a request on a virtual pointer the checker has no record for.
- `invalidConstructorArguments`: needs a non-fresh new_id or a seat/output argument that does not resolve (wrong or dead object), i.e. a malformed wire message.

