# Cursor shape replay triage

The registry advertises the manager at version 2. The native replay
composed XDG shell, Seat and TabletV2 with CursorShape and selected
453 recorded programs by source text, including two in `programs/`.
There were 569 consistent, 1,415 inconclusive and seven divergent
connection prefixes. The same slice without CursorShape had 561
consistent, 1,423 inconclusive and the same seven divergent prefixes.
The eight improved prefixes include three expected cursor-shape errors
and five accepted traces. Nine other prefixes kept an inconclusive
verdict with a changed explanation. The slice found no divergence in a
cursor-shape request. [Registry](../runs/phase3-registry.tsv) · [Replay](../runs/phase3-cursor-shape-worker/replay.log) · [Baseline](../runs/phase3-cursor-shape-worker/baseline.log)

## Expected errors

`01653`, `03812` and `04116` each send shape 999 using the serial from
the preceding pointer enter and receive error 1 on the shape device.
The checker matches all three to
`wp_cursor_shape_device_v1.set_shape.invalid_shape`. The adjacent
pointer leave in each recording provides a useful check that shape
validation does not depend on positive current focus. `03780`
attempts a version-7 bind when the manager advertises version 2. The
observed error is `wl_registry:0`. The slice leaves registry error
identity open and gives an inconclusive verdict. [Shape XML](../../../protocols/wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml#L137) · [01653 recording](../runs/pilot/programs-all/01653/repro.log) · [03812 recording](../runs/pilot/programs-all/03812/repro.log) · [04116 recording](../runs/pilot/programs-all/04116/repro.log) · [03780 recording](../runs/pilot/programs-all/03780/repro.log)

## Coverage

Eight of twelve clauses have recorded replay evidence.

| Clause | Evidence rows | Programs |
|---|---:|---:|
| Manager bind | 215 | 207 |
| Pointer constructor | 28 | 18 |
| Manager destructor | 2 | 2 |
| Device destructor | 2 | 2 |
| Pointer capability removal with a live shape device | 4 | 4 |
| Inert `set_shape` | 22 | 2 |
| Invalid shape error | 3 | 3 |
| Effective shape replacement | 26 | 5 |

The tablet-tool constructor, tablet removal, stale-serial ignore and
unfocused valid-shape clauses have no recorded replay evidence. The
replacement coverage records request processing under the observed
focus and serial history. The archives contain no image observation
with which to check the cursor pixels. [Coverage replay](../runs/phase3-cursor-shape-worker/replay.log)

## Findings

There are three protocol gaps, zero identified model bugs and zero
compositor deviations. The strongest gap is the interaction of invalid
enum and stale serial. Lean reaches it through a valid construction and
pointer-enter prefix. The source-lifecycle gaps cover new construction
from an inactive source and the behaviour of an existing shape device
after source-proxy retirement. [Gap analysis](../gaps/cursor-shape.md) · [Machine-readable findings](cursor-shape.json)

### Set shape before any enter (model)

The serial rule says “The serial parameter must match the latest
wl_pointer.enter or zwp_tablet_tool_v2.proximity_in serial number sent to the
client. Otherwise the request will be ignored.” With no enter on the seat, the
model left `set_shape` open as `cursorShape.latestSerialUnobserved`. No serial
can match, so the model now credits `set_shape.ignore_serial`, and
[gap-latest-serial-unobserved](../generated/cursor-shape/gap-latest-serial-unobserved.wlfz)
replays consistent. Key: `cursor-shape/model-unentered-serial-gap`.
