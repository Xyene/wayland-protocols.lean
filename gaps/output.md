# Output protocol clauses and open cases

The output component covers `wl_output` versions 1–4 and `zxdg_output_manager_v1` and `zxdg_output_v1` versions 1–3. Each binding has its own negotiated version and event batch. A recorded registry name and its removal epoch identify the global shared by bindings. When the registry name is unavailable, a binding retains its own identity and name equality across bindings stays unchecked.

## Overlap audit

| Clause pairs | Resolution |
| --- | --- |
| The six request clauses | The receiver interface and operation select at most one clause. The two bind clauses and three destructor clauses have different receiver interfaces. `get_xdg_output` has its own operation. `rules_frame` proves the receiver scope for unrelated protocols. |
| Core observation clauses | `coreClauses_atMostOne` proves disjointness for every typed core event, including version and argument guards. |
| XDG observation clauses | `logicalClauses_atMostOne` proves disjointness for every typed XDG event. The two `done` guards partition at version 3. |
| Core and XDG observation clauses | The receiver interface separates their typed events. The deliberate exception is the XDG v3 publication effect triggered by core `done`. `coreDone_commitsBothBatches` proves the core and logical writes compose. `done_publishesMatchingLogical`, `done_framesOtherBinding`, and `done_framesLegacyChild` give the eligibility conditions. |
| `wl_registry.global_remove` and request or event clauses | The registry event changes only the epoch table. `globalRemoval_preservesRecipients` and `removedEpoch_isAbsent` prove that the binding and child survive while their global is no longer present. |

The audit requires no precedence edges. The child batch completes on legacy `zxdg_output_v1.done` and on the exact source binding's `wl_output.done` for v3. Core v1 output properties become visible immediately. The batch proofs apply to arbitrary properties and both protocol versions' completion rules.

## Protocol gaps

- XDG v3 with a core v1 source has no specified publication path. The XDG interface says, “For objects version 3 onwards, after all xdg_output properties have been sent (when the object is created and when properties are updated), a wl_output.done event is sent.” Core XML gives that event `since="2"`. No XML condition limits `get_xdg_output` to a v2 or newer `wl_output`. See the archived recording for `programs-all/03535.wlfz`.
- Releasing the exact source binding can leave an XDG v3 child alive with no eligible batch terminator. Core `release` says, “Using this request a client can tell the server that it is not going to use the output object anymore.” The XDG XML does not specify alternate delivery or automatic child destruction. `sourceRetirement_preservesChildren` records the model's choice to keep the child. Destruction of the factory is explicit and independently preserves children by `managerRetirement_preservesChildren`.
- Constructor with an existing binding after `global_remove`. Core XML says, “The object remains valid and requests to the object will be ignored until the client destroys it, to avoid races between the global going away and a client sending a request to it.” `get_xdg_output` addresses the factory and supplies the retained binding as an argument. The text leaves the result of that combination open. The request reports `output.constructorAfterRemoval` as inconclusive.

## Observation limits

The model checks completed batches and received event values over observed prefixes. It cannot use the end of a partial prefix to prove a required event was omitted. Exact-name comparisons require uncropped event strings. Incomplete captures can leave registry binding identity or publication evidence unavailable.

At the output-only replay boundary, 17 of 20 clauses were reached. `zxdg_output_manager_v1.destroy.retire`, `zxdg_output_v1.done.accept_deprecated`, and `zxdg_output_v1.wl_output_done.publish` lacked a replay coverage hit there. The raw archives for `programs/0075.wlfz` and `programs/0082.wlfz` show v3 logical data followed by core `done`, beyond a prefix-loss boundary. No checked output event reached an invalid-event guard, and no checked request reached `output.constructorAfterRemoval`. The archive also lacks a captured v3 child update after its source was released.

## Recorded named gaps (s4g)

- `output.unknownBindVersion`: [generated/output/gap-unknown-bind-version.wlfz](../generated/output/gap-unknown-bind-version.wlfz) op 1. A `wl_output` bind above the advertised version gets the libwayland `wl_registry` error 0 ("invalid version for global wl_output (55): expected at most 4, got 5").
