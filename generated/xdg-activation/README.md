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

## Post-commit clause programs (s4)

Each program commits a token, observes `done` at a roundtrip, sends the
late request and ends at the roundtrip that observes the response.
Every recording completed every operation with `compositor ok`.
[Programs](../../runs/phase4/xdg-activation/s4/programs.txt) · [Record](../../runs/phase4/xdg-activation/s4/record.tsv) · [Replay](../../runs/phase4/xdg-activation/s4/replay.tsv)

| Program | Target op | Observed | Replay | Triage |
| --- | ---: | --- | --- | --- |
| [commit.after_commit](xdg_activation_token_v1.commit.after_commit.wlfz) | 5 | The second `commit` reports `xdg_activation_token_v1:0` (already_used). | consistent; `clause-error` row for `xdg_activation_token_v1.error.already_used` (5→6) | `xdg-activation/repeat-commit-disposition` |
| [set_app_id.after_commit](xdg_activation_token_v1.set_app_id.after_commit.wlfz) | 5 | already_used on the token | consistent; `error.already_used` row (5→6) | `xdg-activation/setter-after-commit-disposition` |
| [set_serial.after_commit](xdg_activation_token_v1.set_serial.after_commit.wlfz) | 6 | already_used on the token (bound seat, serial 0) | consistent; `error.already_used` row (6→7) | `xdg-activation/setter-after-commit-disposition` |
| [set_surface.after_commit](xdg_activation_token_v1.set_surface.after_commit.wlfz) | 7 | already_used on the token (live surface) | consistent; `error.already_used` row (7→8) | `xdg-activation/setter-after-commit-disposition` |

### Remaining clauses

The four `*.after_commit` IDs still have no evidence of any kind. The
programs reach their guard, and the compositor picks the permitted
already_used error. The adapter explains that error only through the
`rejectLate` action, whose decision is `Decision.ofClause alreadyUsed`
(`XdgActivation.lean`, `rules`). Only `xdg_activation_token_v1.error.already_used`
is credited. The `lateSetter`/`repeatCommit` clause IDs come up only on
the open branch, which would need a compositor that accepts the request
silently. This compositor never does. The after_commit IDs can only be
credited if the model attaches them to the `rejectLate` decision too
(for example with `withClauses`). That is a model change for the
coordinator.
