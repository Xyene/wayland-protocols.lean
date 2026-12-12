# Virtual-keyboard conformance (phase 4, session 4)

[Record](../../runs/phase4/virtual-keyboard/s4/record.tsv) ·
[Replay, snapshot binary](../../runs/phase4/virtual-keyboard/s4/replay.tsv) ·
[Replay, current model build](../../runs/phase4/virtual-keyboard/s4/replay-current-bin.tsv) ·
[Triage](../../divergences/virtual-keyboard.md#phase-4-session-4-programs)

| Program | Target op | Outcome |
| --- | ---: | --- |
| [key.unresolved_state](zwp_virtual_keyboard_v1.key.unresolved_state.wlfz) | 8 | gap-inconclusive `virtualKeyboard.keyState` with the current model build; accepted, no error. The session-4 snapshot binary stops at the keymap (`virtualKeyboard.keymapContents`, op 5) |

### Remaining clauses

- `zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.unauthorized`:
  unreachable. sway hides the manager global from security-context
  clients, and it trusts every other client, so the `unauthorized` error
  has no trigger.

## Named gap programs (s4g)

Recordings and replay: `runs/phase4/virtual-keyboard/s4g/`.

| Program | Gap | Target op | Compositor behaviour |
| --- | --- | --- | --- |
| [gap-key-state-and-missing-map.wlfz](gap-key-state-and-missing-map.wlfz) | `virtualKeyboard.keyStateAndMissingMap` | 5 | `key` with state 3 before any `keymap`. Error `no_keymap` (0) on the virtual keyboard; the replay shows a `gap` COVERED row with the error (requires-error gap, verdict consistent). |


## Named gaps without programs

- `invalidConstructorArguments`: needs a seat argument that is not a live `wl_seat` or a non-fresh new_id; libwayland rejects such messages before the protocol sees them (malformed wire message); the second site is an evidence fallback when the admission outcome is neither allowed nor unauthorized.

