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
