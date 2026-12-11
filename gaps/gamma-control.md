# Gamma control

The model owns `zwlr_gamma_control_manager_v1` and `zwlr_gamma_control_v1`. The server can admit or refuse a control request, announce the admitted ramp size, or revoke a control with `failed`. Each connection tracks one effective owner per known output identity. Bindings associated with the same active registry name share a slot. The first observed binding supplies the slot's key until removal. An output binding with unknown registry name establishes equality only with the same proxy. Another client's ownership and hardware availability remain compositor choices.

## XML gaps

| Gap | XML evidence | Recorded example and treatment |
| --- | --- | --- |
| Size on refusal | `zwlr_gamma_control_v1.gamma_size` says “This event is sent immediately when the gamma control object is created.” The `failed` event includes existing exclusive ownership among possible reasons. | [01723](../programs-all/01723.wlfz), c1 and c3. A second control for the output receives `failed` and the confirmed roundtrip completes without a size on that control. The model requires a size only for the admitted path. The XML leaves the size announcement on a denied control open. |
| Requests after failure | `zwlr_gamma_control_v1.failed` says “Upon receiving this event, the client should destroy this object.” | [01723](../programs-all/01723.wlfz), c1 op 14 and c3 op 31. Each connection sends `set_gamma` after observing failure and completes the next roundtrip. The control is ineligible to set the output. The XML leaves the request disposition open, so replay stops at `gammaControl.setInactive`. |
| FD length units and failure disposition | `zwlr_gamma_control_v1.set_gamma` describes “16-byte unsigned integers” and says “The file descriptor data must have the same length as three times the gamma size.” The error enum lists `invalid_gamma`, and `failed` includes setting failure. | [01723](../programs-all/01723.wlfz), c0 and c2, receives `invalid_gamma` for its small SHM and `devnull` attempts. [01437](../programs-all/01437.wlfz), c1, receives `failed` after a pipe attempt. These archives show both outcomes with different descriptor recipes. The XML does not define the conversion from element count to byte length unambiguously or make the two dispositions disjoint. The typed model requires three ramps in element units when counts are known. The projection retains both failure outcomes for an opaque FD. |

Delivery of `global_remove` marks the output aliases known to replay and prevents a fresh ownership grant through those aliases. The XML does not specify which notice accompanies physical output loss or when revocation takes effect. The finite-prefix checker also allows an overdue output to remain pending at the end of the observation. It checks recipient, order and lifetime of events that are present, with no absence-only verdict on the timing of “immediately”.

## Clause overlaps and proof scope

Each row covers the competing clauses at one dispatch and semantic phase. Clauses at distinct dispatches or with different event names cannot compete.

| Clauses | Result |
| --- | --- |
| Acquire and decline | `acquireDeclineExclusive` proves that a typed admission choice enables at most one branch. `freeOutputChoiceReachable` proves both alternatives reachable at the same pre-request state. This is compositor discretion. `contentionAndRegrantReachable` reaches an admitted control, refusal of a second, the first's release, and successful regrant. |
| Set submitted, invalid, failed and inactive | `useClausePartition` proves that these guards partition the permitted concrete choices. `knownSubmissionLength` proves exactly three times the ramp size when the element count is known. The XML leaves the server disposition of some bad descriptors open; the adapter keeps the alternatives without ordering them by later outputs. |
| Active and inactive destructor | `retirementClausePartition` proves disjointness using ownership. `validDestroyRestores` models the symbolic restoration and retirement; `inactiveDestroyFramesTables` keeps the table unchanged. |
| Size and failure observation | `gammaEventsExclusive` proves disjointness by event kind. `lateFailurePreservesReplacement` proves that observing an older control's failure cannot clear the new owner or its table. |

`onlyOwnerCanSet` establishes exclusive write eligibility for a known output identity. `managerDestroyKeepsControls` preserves live children and the ownership table. `registryAliasesAndNewEpoch` checks the shared-core registry semantics for an alias and a new binding after removal. Hardware table bytes are outside replay evidence. All theorem audits are in [final-build.log](../runs/phase3-gamma-control-worker/final-build.log).
