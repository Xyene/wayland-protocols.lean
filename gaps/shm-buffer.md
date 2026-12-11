# Shared memory pools and buffers

The model covers `wl_shm`, `wl_shm_pool` and `wl_buffer` from [wayland.xml](../../../protocols/wayland/wayland.xml). The pool mapping uses an opaque file descriptor and a length. The pool resource, its backing association, the buffer resource and the immutable pixel extent have separate lifetimes. The buffer's creation protocol owns its storage details. The buffer protocol can retire a live resource from any registered factory.

## Clause overlap

The clause context includes the request receiver and opcode. Dispatch partitions bind, manager release, pool construction, buffer construction, pool destruction, resize, buffer destruction, and observed formats and releases. Buffer use and destroyed-pending checks belong to the shared surface commit. The former runs after acceptance with a live pending SHM buffer and the latter runs before processing with a retired pending buffer.

| Context | Pair or family | Result |
| --- | --- | --- |
| Pool creation | Size error and mapping error | `reachablePoolFaultOverlap` constructs a live manager and independently exercises both errors; their identity remains open when both guards hold. `poolAllocation_excludesFaults` proves the successful clause disjoint from both. |
| Buffer creation | Bounds error and format error | `reachableBufferFaultOverlap` constructs a live version-3 pool and exercises competing codes 1 and 0. `overlappingRows_excludesFaults` and `unresolvedExtent_excludesAlternatives` separate the residual layout alternatives from mandatory faults and each other. `bufferAllocation_excludesAlternatives` excludes all four from definite creation. |
| Pool resize | Non-growing size and failed mapping | `reachableResizeFaultOverlap` constructs a live pool at the requested size and exercises both conditions. The observable disposition is open on the intersection. `growth_excludesFailures` proves growth disjoint from either. |
| Buffer release | One or several outstanding surfaces | `releaseScopes_disjoint` proves the guards disjoint. Release clears tracked use for the single-surface case. The text leaves multi-surface release delivery undefined. |

The overlap witnesses build states from the initial state with ordinary bind and create-pool steps. Error precedence has no XML edge for the three intersections above.

## Evidence and scope

- The FD can be mappable or fail to map. Trace handles do not establish file contents, backing allocation, or the backing extent at each use. The XML specifies client responsibility for backing a grown mapping, and leaves the resize error identity open.
- The core XML supplies byte layout for the two standard packed formats. Other formats have only the proven lower bound. A request whose visible dimensions fit can still depend on optional format layout, pitch restrictions or final-row padding. The checker exposes these alternatives as uncertainty.
- `format` events establish positive membership for the singleton. A prefix can end before all events arrive. The replay projection does not currently enforce the bind's minimum announcement count or infer a complete advertised set.
- The archived pool errors include version-1 and version-2 objects. The XML attaches `since="3"` to the pool error enum and deprecates the manager's old `invalid_format` entry at version 3. Older buffer creation calls preserve a mandatory error when an active fault is known and leave its attribution open.
- A traced surface commit records use until release. The XML leaves multi-surface release delivery and an already-destroyed pending buffer's commit unspecified. Protocols that use a SHM buffer for capture or other non-surface work may leave the origin of a recorded release unobserved. The affected SHM release is an inconclusive prefix.
- The tracked-use clause uses the pre-commit pending attachment. The original slice had no direct coverage row. Combined replay now records the clause through `afterRequestClauses` using both sides of the accepted commit.
- The model does not calculate pixel values, expose memory contents, prove the instant at which backing memory is reclaimed, or decide when a hidden scanout read has ended.

## Archived replay

An isolated XDG and SHM replay visited 3,690 inputs, including the archived targeted programs. It completed in 145.31 seconds with zero tool failures. Two targeted inputs lacked recordings and two had an abnormal recording status. The replay returned 3,529 consistent, 38 divergent and 11,232 inconclusive connection prefixes. The XDG-only checker reproduces all 38 divergence verdicts.

Thirteen of twenty SHM clause IDs have coverage rows. The manager release, overlapping rows, non-growing resize, unmapped resize, multi-surface release, destroyed-pending commit and tracked-use clauses lack direct rows. Two prefixes reached the non-growing resize and became inconclusive there. Pool mapping and pool size named errors have 2 and 25 matched rows, respectively. The recorded version-1 and version-2 pool errors reached the attribution gap. The named version-3 pool errors have no matched rows in this audit. The complete row counts and verdicts are in [the archived replay summary](../runs/phase3-shm-buffer-worker/triage.txt).
