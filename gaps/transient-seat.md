# Transient seat v1

The model follows [`ext-transient-seat-v1.xml`](../../../protocols/wayland-protocols/staging/ext-transient-seat/ext-transient-seat-v1.xml). Successful creation stores an explicit allowed or denied choice. The two cases require one matching notice on the newly allocated handle. The ready guard requires an available `wl_seat` name with a new advertisement after the modeled create request. A removed name can be advertised again. A live claim prevents two handles from owning the same name.

## Clause interactions

| Pair | Result |
| --- | --- |
| Create allowed / create denied | `authorizationExclusive` proves the Boolean choice is disjoint. `authorizationComplete` proves one applies for a fresh ID. |
| Capability to receive `ready` / `denied` | These are different opcodes and their phases are disjoint. `observedOutcomeCannotRepeat` proves that either accepted outcome prevents both notices from succeeding on that same incarnation again. `readyRefutationSound` checks that time or evidence loss is unnecessary when the ready notice contradicts a modeled branch. |
| Observed early removal / forget registry advertisement | The first requires a live owner. The second requires a known advertised name and no live owner. `removalClausesExclusive` proves they cannot both apply. |
| Early removal / explicit destroy | An early removal leaves an inert handle that has a legal destructor. `earlyRemovalReachable` supplies a successful create, new `wl_seat` advertisement, matching ready, observed removal and legal destroy. Actual removal causes remain open. The manager destructor has a different receiver and frames the handles by `managerDestroyFramesHandles`. |

There are no additional pairs at a shared receiver, operation and phase. The model has no transient-seat error enum. Generic object and method faults remain in the shared dispatcher. `requiredReplyHasLiveRecipient` and `privateRulesFrame` give the recipient and peer-protocol guarantees.

## Open protocol choices

- **Authorization policy.** The protocol description allows privileged clients to create seats. It supplies both authorized and denied outcomes, with the eligibility rule outside the XML. The approved branch is confirmed at operation 15 in [02942](../programs-all/02942.wlfz). The targeted and corpus sources contain no observed denied event. [Recorded trace](../runs/pilot/programs-all/02942/repro.log)
- **Early removal policy.** `ext_transient_seat_manager_v1.create` states that the actual seat may be removed sooner, in which case the transient handle becomes inert. Causes and timing are left open. In [03089](../programs-all/03089.wlfz), a confirmed creation advertises and acknowledges name 56 at operation 6. The client sends destroy at operation 8 and observes `global_remove(56)` at operation 13. This control shows the normal destructor case. Across the matching normalized archives, all 99 same-connection removals of a previously acknowledged name follow a sent destructor. A modeled early-removal schedule may also explain these prefixes while the exact processing instant is hidden. [Recorded trace](../runs/pilot/programs-all/03089/repro.log)

## Observation boundaries

Authorization outcomes are branch coverage only when the ready or denied message is actually observed. The checker keeps the initial outcome obligation pending on a finite prefix. It lacks a separate delivery deadline for the XML's immediate notification, and the recorder can drop a notification dispatched after proxy retirement. An archive scan found no complete confirmed roundtrip with an unmatched live transient-seat creation.

A registry removal describes availability of a global name. Previously bound `wl_seat` proxies keep their own core lifetime, while this component changes the transient handle to inert. The decoder associates a seat binding with the recorded global name. Capability and input provenance remain outside this connection-local projection because another client can configure the virtual-input extension.
