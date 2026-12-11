# XDG activation conformance controls

Two headless programs completed every operation with `compositor ok`.
The combined checker gave a consistent verdict for each of the four
connections. Full evidence stays at 10 of 14 activation clauses.
[Replay](../../runs/phase4/xdg-activation/replay.tsv)

| Program | Observation | Client time |
| --- | --- | ---: |
| [Transfer after retirement](transfer-after-token-and-manager-retirement.wlfz) | The manager retires at op 3, and its child commits at op 5 and receives `done` at op 6. The token resource retires at op 7. A second connection sends the captured handle at op 13 and completes a barrier at op 14. [Recording](../../runs/phase4/xdg-activation/transfer-after-token-and-manager-retirement/repro.log) | 4 ms |
| [Transfer with observed serial](observed-serial-transfer.wlfz) | A click focuses the requesting toplevel. The token associates its surface, the receiving app ID and the activating focus-event serial. At op 74 the setter uses the `wl_keyboard.enter` serial delivered at op 69, and `done` arrives at op 76. The receiving client activates its mapped toplevel with that handle at op 81 and completes a barrier at op 82. The activation produced no new keyboard enter on the receiving client through the barriers before teardown. [Recording](../../runs/phase4/xdg-activation/observed-serial-transfer/repro.log) | 77 ms |

The XML permits an input or focus event serial, says the token resource's
destructor preserves the received token, and leaves the compositor the
choice of how to handle activation. Both runs establish issuance, transfer
and processing. They leave token validity and the receiving surface's
activation policy open. The issuer and receiver replays each project a
single connection. The program's event reference supplies the explicit
link between issuance and transfer.
[XML](../../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L96)
· [Model invariants](../../model/Wayland/Proto/XdgActivationInvariants.lean)

The four zero-full IDs remain `xdg_activation_token_v1.commit.after_commit`
and the three `xdg_activation_token_v1.set_{serial,app_id,surface}.after_commit`
branches. They describe the open disposition after commit. Archived
controls record the permitted `already_used` error on those requests, and
the checker credits the corresponding error clause. The fresh controls
leave those choices and the policy for repeated draft fields open. They
observe `done` at a barrier without establishing a universal deadline.
[Gap audit](../../gaps/xdg-activation.md) · [Existing triage](../../divergences/xdg-activation.md)

Each program ran through `tools/run-program.sh` and the combined
`replay --coverage` executable. The final recordings have no skipped or
degraded operations, protocol errors or new divergences.
