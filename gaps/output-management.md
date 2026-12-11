# Output management v4 gaps and overlaps

The model stores head and mode observations privately until the bound
manager publishes a snapshot with `done(serial)`. It identifies a configured
head by its advertised incarnation, keeps the single-use bit on its parent
configuration, and retires its configuration-head children with the parent.
Testing records a choice of result and leaves the advertised state intact.
Applying also leaves that state to later observations because the XML
permits the compositor to round or otherwise adjust the requested settings.
[Manager epoch](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L81)
· [Apply and test](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L464)
· [Model](../model/Wayland/Proto/OutputManagement.lean)

| Pair or open condition | Result |
| --- | --- |
| Two invalid-argument setter guards | Mutually exclusive. Each tests a different setter constructor, checked by `invalidSetterKindsDisjoint`. |
| A repeated property and an invalid value for that property | A reachable pair for each of the five invalid-argument identities. `reachableSetterOverlaps` constructs an announced two-head configuration and tests a foreign mode, conflicting invalid custom mode, out-of-range transform, non-positive scale, and undefined adaptive sync. Each pair requires a fatal error and leaves the identity open. |
| Success, failure, and cancellation | One outcome choice consumes the configuration. The three separate response clauses and apply/test/cancel submission branches are mutually exclusive. `responseAlternativesDisjoint`, `submissionClausesDisjoint`, and `observedResponsePreventsSecond` check the partition and prevent a second reply. |
| Stale serial and omitted head | The XML mandates an error for omitting a head, and specifies cancellation for outdated output information. It leaves open which snapshot completeness is measured against when no advertised snapshot corresponds to the requested serial. `03048` submits an empty configuration made with serial 4294967295 and receives `cancelled`. |
| Setter after parent submission | The parent says that sending a non-destructor request after apply/test is an error. The child has neither a destructor nor an explicit post-submit disposition. The model stops here pending clarification. |
| Head or mode from a different binding, or an already-finished object | An object ID can remain live after its physical target becomes inert. The XML names the error for a mode belonging to a different head but leaves the disposition of unavailable or cross-binding targets open. |
| Released advertised head | Release retires the proxy and does not itself remove the physical head. A snapshot after a later physical disappearance without a live corresponding proxy could depend on unavailable information about that head. |
| Manager request after `stop` | The sentence prohibits further requests but gives no error identity while the manager is live. The model keeps a mandatory-error identity gap during this window. Once `finished` has retired the receiver, the core handles requests addressed to the retired ID. |

[XML configuration description and result events](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L425)
· [XML property faults](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L542)
· [Lean overlap and lifecycle proofs](../model/Wayland/Proto/OutputManagementInvariants.lean)
· [Stale serial archive](../runs/pilot/programs-all/03048/result.json)

Display hardware support, actual output state between notifications, and
the mapping of a head to a separate `wl_output` incarnation remain open in
replay. A successful test reports validation and does not assert that a
later apply will succeed. A finite trace can end with an outstanding
result. The XML gives no processing deadline by roundtrip count.

## Recorded gap controls

| Case | Recorded observation |
| --- | --- |
| Unknown serial and omitted head | The compositor returned `cancelled`. [Program](../generated/output-management/gap-stale-serial-with-omitted-head.wlfz) |
| Child request after a result | The test returned `succeeded`, then the child request received `wl_display:0`, invalid object. [Program](../generated/output-management/gap-configuration-child-after-submit.wlfz) |
| Finished head or finished mode | The connection completed the next sync in each case. The model leaves processing of the inert or unavailable target open. [Head](../generated/output-management/gap-finished-head.wlfz) · [Mode](../generated/output-management/gap-finished-mode.wlfz) |
| Head from another binding | The connection completed the sync following construction of the configuration head. [Program](../generated/output-management/gap-head-from-other-binding.wlfz) |
| Early release and later physical disappearance | The manager published a new serial and successfully tested a configuration of the remaining live head. [Program](../generated/output-management/gap-release-before-head-removal.wlfz) |
| Further requests after stop | A same-batch configuration request received `wl_display:0`. The model matches the XML requirement with open identity. [Program](../generated/output-management/zwlr_output_manager_v1.after_stop.wlfz) |
| Five reachable setter overlaps | The compositor returned the invalid-value identity for custom mode, transform, scale and adaptive sync. On the foreign-mode overlap it completed the next sync. [Programs](../generated/output-management/) · [Replay](../runs/phase4/output-management/replay.tsv) |

Releasing a head proxy preserves the last published completeness check.
When a later `done` arrives, the detector treats the head as possibly
present because that binding could have missed its eventual disappearance.
`releasePreservesPublishedCompleteness`,
`releasedHeadCanHaveUnobservedPresence`, and
`omittedLiveHeadStillRejected` check those distinctions.
[Lean proofs](../model/Wayland/Proto/OutputManagementInvariants.lean)
· [Axiom output](../runs/phase4/output-management/axioms.log)
