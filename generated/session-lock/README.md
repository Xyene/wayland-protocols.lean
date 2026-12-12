# Session-lock conformance (phase 4, session 4)

[Record](../../runs/phase4/session-lock/s4/record.tsv) ·
[Replay](../../runs/phase4/session-lock/s4/replay.tsv)

| Program | Target op | Outcome |
| --- | ---: | --- |
| [destroy.invalid_destroy](ext_session_lock_v1.destroy.invalid_destroy.wlfz) | 16 | `clause-partial-error`: `ext_session_lock_v1:0` (`invalid_destroy`), consistent |
| [unlock_and_destroy.invalid_unlock](ext_session_lock_v1.unlock_and_destroy.invalid_unlock.wlfz) | 20 | divergence: a refused lock (`finished`) accepts `unlock_and_destroy` ([finding](../../divergences/session-lock.md#unlock-request-on-a-refused-lock)) |

`invalid_destroy` stays partial because `destroy` is a destructor. The
client retires its proxy before the error arrives, so the client logs
the error object as unknown (`None:0`), and the checker matches
interface and code but not the object incarnation. Sending the destroy
with `rawreq` keeps the proxy and records `ext_session_lock_v1:0`. But
the decoder turns every `raw`/`rawreq` into an opaque record (see the
layer-shell and virtual-pointer `since` programs), and that replay ended
`inconclusive` (frontier bound at default width and 1024). So the `req`
version is kept.

The divergence in the refused-lock program is at the unlock. On c1 the
lock request is confirmed at op 19, where `finished` arrives, and the
existing [destroy.retire](ext_session_lock_v1.destroy.retire.wlfz)
control explains the same refused-lock `finished` and then the
destroy.

### Remaining clauses

None of the assigned clauses remain.

### Named gaps (gap round)

| Gap | Program | Replay | What sway did |
| --- | --- | --- | --- |
| `sessionLock.ackAfterDefunct` | [gap-ack-after-defunct](gap-ack-after-defunct.wlfz) | inconclusive, op 15 | `locked` and the lock surface `configure(2, 1280, 800)` arrived. Then `unlock_and_destroy` ran, and acking that never-acked serial completed with no error or event. [Replay](../../runs/phase4/session-lock/s4g/replay.tsv) |
