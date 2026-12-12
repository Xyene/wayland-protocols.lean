# Wayland fixes conformance controls

The Fixes model retires a registry without retiring the `wl_fixes` proxy or
any other registry. When the retired registry's wire ID is known, the model
requires `wl_display.delete_id` for that ID. All three controls completed the
target request and a later same-connection sync. Combined replay returned
three consistent verdicts and attributed each destruction to
`wl_fixes.destroy_registry.retire_registry`.
[Model invariants](../../model/Wayland/Proto/FixesInvariants.lean) ·
[Replay](../../runs/phase4/fixes/replay.tsv) ·
[Protocol XML](../../../../protocols/wayland/wayland.xml#L3400)

| Program | Recorded result |
| --- | --- |
| [Retirement and retained registry](gap-registry-retirement-resources.wlfz) | The initial registry still binds `wl_compositor` after the explicit registry is retired. The connection then creates and destroys a surface and tears down both remaining Fixes resources. |
| [Notification after retirement](control-removal-after-registry-retirement.wlfz) | After retirement of the initial registry and a confirmed sync, disabling the headless output produces `global_remove(55)` on the surviving registry. |
| [Wire ID reuse](control-registry-id-reuse.wlfz) | The explicit registry receives advertisements on wire ID 4. After its destruction and a sync, the second `wl_output` binding uses ID 4 and completes a sync. The trace identifies reclamation through the new binding. The delivery of `delete_id` itself is internal to libwayland and has no recorder row. |

Full Fixes evidence stays at 3 of 10 IDs. The compositor advertises version 1.
All three acknowledgment dispositions and the acknowledgment-related removal
observer require version 2. The scoped Lean invariants exercise those
dispositions and the version/retired-argument overlap. The typed client runner
filters unavailable requests and invalid object arguments. The archived
above-advertisement bind provides mandatory-error evidence with the identity
left open by the XML. The controls expose registry retirement and wire ID
reuse. Residual per-client server allocation remains outside the observation
contract. [Gap audit](../../gaps/fixes.md) · [Findings](../../divergences/fixes.md)

## Named gaps without programs

- `ackBeforeObservedRemoval`: needs `wl_fixes.ack_global_remove` (wl_fixes version 2); the registry advertises `wl_fixes` version 1.

