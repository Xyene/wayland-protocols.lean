# Virtual pointer v1

The model keeps the negotiated manager version and the requested seat and
output for each child. A non-null seat resolves to the shared seat key
and a non-null output must name a live `wl_output` incarnation. The v2
constructor is version-gated. The manager destructor preserves child
resources, and the child destructor clears its entry and pending group.
No virtual-pointer request assigns a surface role. [Virtual-pointer XML](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L116) · [Invariants](../model/Wayland/Proto/VirtualPointerInvariants.lean)

## Mapping and delivery

The v1 constructor says the seat is a suggestion. The v2 constructor
uses “should” for assigning the seat and mapping the output. It gives no
conditions for declining those requests or for reassigning the device
when its requested seat or output disappears. The state stores the
arguments as requested mappings. A positive wire result establishes the
constructor and arguments. Setting focus, creating input serials, and
delivering particular `wl_pointer` events belong to the existing
observation of server and environment input. Neither extension interface
defines a confirmation event. [Constructors](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L126)

## Absolute motion and button state

Both absolute coordinates have inclusive unsigned ranges. The XML leaves
the result for an invalid extent or coordinate open, and does not say
what a zero extent means when its coordinate is zero. The model groups
in-range requests and reports an inconclusive result for a coordinate
outside its extent. It accepts the two declared button states. The button
request references the `wl_pointer.button_state` enum, but the extension
defines no error for an unlisted state. That branch has an open outcome.
[Motion and button requests](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L50)

## Axis source and frames

The three axis requests check the shared `wl_pointer.axis` enumeration
and use the extension's `invalid_axis` error. The source request checks
the shared `wl_pointer.axis_source` enumeration and uses
`invalid_axis_source`. The pointer extension references that enumeration
without stipulating how the core `wheel_tilt` entry's version six
restriction applies to either virtual-pointer version. The model treats
that version as a restriction on the core interface and includes all
four source values in the extension. The selected archive for
`programs-all/00539.wlfz` contains source 3 on a v2 pointer and no
extension protocol error. [Extension axis requests](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L73) · [Core axis source](../../../protocols/wayland/wayland.xml#L2357) · [Recording](../runs/pilot/programs-all/00539/summary.txt)

A frame ends the logical group of input requests. The extension says
that requests are “mostly mirror opposites” of `wl_pointer` and does
not spell out which core ordering and cardinality restrictions carry
over. The model records the arrival order within each pending group and
allows source repetition, discrete updates without a separate axis
request, and empty groups. A frame clears only that pointer's pending
group. The projection leaves output event timing and transformations
open. [Virtual-pointer description and frame](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L26) · [Core axis grouping](../../../protocols/wayland/wayland.xml#L2380)

## Overlap analysis

Receiver and command dispatch separate the bind, destructor, constructor,
motion, frame, button and source operation contexts. The three valid axis
clauses and the shared axis error form the only four-clause set evaluated
in one phase. `axisClausesSelectOne` proves every pair exclusive, including
all three pairs involving the error. `axisSourceClausesExclusive` proves
the corresponding result for the source request. An invalid axis and an
invalid source require different opcodes. [Overlap proofs](../model/Wayland/Proto/VirtualPointerInvariants.lean)

`versionExcludesCreation` separates the version error and successful v2
construction. If both constructors' guards hold in a synthetic context
with omitted output, they create the same child and the actual request
selects the matching clause. `versionAndFreshnessOverlapReachable`
performs a v1 bind and takes the unavailable opcode with its live manager
ID reused as a new ID. Both receiver version and constructor arguments
fail. The checker requires an error while leaving its identity open.
There is no virtual-pointer XML rule prioritizing those failures.
[Version 2 constructor](../../../protocols/wlroots/wlr-virtual-pointer-unstable-v1.xml#L140) · [Core method error](../../../protocols/wayland/wayland.xml#L93)

`inRangeExcludesOutOfRange` excludes the valid absolute-motion clause
from the range gap. `bothCoordinatesOutOfRangeReachable` constructs a
pointer and supplies an out-of-range value for each axis in the same
request. Both failures justify the same gap and carry no independent
prescribed errors. [Range proof and witness](../model/Wayland/Proto/VirtualPointerInvariants.lean)
