# Layer-shell conformance controls

Twenty-six headless recordings completed every operation with `compositor ok`
and no skipped operation. Sixteen programs target the zero-evidence
layer-shell clauses and ten exercise named gaps. Twelve of the sixteen
clause programs meet acceptance: one consistent `clause-gap` row, two
divergences at the target and nine inconclusive verdicts that stop at the
target's named gap. The other four are listed under "Remaining clauses".
The registry advertises `zwlr_layer_shell_v1` at version 5; the version-gate
programs bind versions 1, 2, 3 and 4 explicitly.
[Record](../../runs/phase4/layer-shell/s4/record.tsv) ·
[Replay](../../runs/phase4/layer-shell/s4/replay.tsv) ·
[XML](../../../../protocols/wlroots/wlr-layer-shell-unstable-v1.xml) ·
[Triage](../../divergences/layer-shell.md) · [Gaps](../../gaps/layer-shell.md)

| Program | Model and recorded outcome | Client time |
| --- | --- | ---: |
| [Buffer before construction](zwlr_layer_shell_v1.get_layer_surface.already_constructed.wlfz) | A buffer is attached and committed on a bare surface, and `get_layer_surface` follows at op 12. The model requires `already_constructed`. The roundtrip at op 13 and the teardown complete without error, so replay reports `divergence`. A copy truncated after op 13 also diverges, which places the divergence at the target. [Triage](../../divergences/layer-shell.md#buffer-state-at-construction) `layer-shell/early-attach` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_shell_v1.get_layer_surface.already_constructed/repro.log) | 3 ms |
| [Attach before first configure](zwlr_layer_surface_v1.attach.before_configure.wlfz) | A non-null attach at op 11 on a layer surface that has never committed. The model requires an error with an open identity. No error arrives, so replay reports `divergence`, and a copy truncated after the confirming roundtrip also diverges. [Triage](../../divergences/layer-shell.md#attachment-before-the-initial-handshake) `layer-shell/attach-before-first-ack` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.attach.before_configure/repro.log) | 3 ms |
| [Second live layer surface](zwlr_layer_shell_v1.get_layer_surface.duplicate.wlfz) | Replay stops at op 6 on `layerShell.duplicateLayerResource`. sway posts manager `role` (0), “Cannot reassign role zwlr_layer_surface_v1 … role object still exists”. `layer-shell/duplicate-live-role-resource` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_shell_v1.get_layer_surface.duplicate/repro.log) | 3 ms |
| [Repeated ack](zwlr_layer_surface_v1.ack_configure.duplicate_serial.wlfz) | The initial configure serial is acknowledged twice. Replay stops at op 9 on `layerShell.duplicateConfigureSerial`. sway posts `invalid_surface_state` (0), “wrong configure serial: 2”. `layer-shell/configure-serial-domain` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.ack_configure.duplicate_serial/repro.log) | 2 ms |
| [Unknown ack](zwlr_layer_surface_v1.ack_configure.unknown_serial.wlfz) | Serial 4294967295 is acknowledged after the initial configure. Replay stops at op 8 on `layerShell.unknownConfigureSerial`. sway posts `invalid_surface_state` (0). `layer-shell/configure-serial-domain` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.ack_configure.unknown_serial/repro.log) | 1 ms |
| [Attach before ack](zwlr_layer_surface_v1.attach.before_ack.wlfz) | Configure arrives at op 12 and a non-null attach follows at op 13 with no ack. Replay stops at op 13 on `layerShell.bufferBeforeAck`. sway completes the roundtrip and the teardown silently. `layer-shell/pre-ack-error-identity` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.attach.before_ack/repro.log) | 3 ms |
| [Repeated popup parent](zwlr_layer_surface_v1.get_popup.invalid_parent.wlfz) | The first `get_popup` at op 25 is confirmed as `get_popup.assign_parent`. The repeat at op 27 stops replay on `layerShell.invalidPopupParent`. sway posts code 4294967295, “xdg_popup already has a parent”. `layer-shell/popup-parent-reassignment`, `layer-shell/get-popup-code` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.get_popup.invalid_parent/repro.log) | 4 ms |
| [Invalid anchor after closed](zwlr_layer_surface_v1.set_anchor.invalid_while_closed.wlfz) | A layer surface with a null output is mapped. `output HEADLESS-1 disable` yields `closed`, observed at op 19. Replay stops at op 21 on `layerShell.invalidAnchorAfterClosed`. sway posts `invalid_anchor` (2). `layer-shell/malformed-change-after-closed` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.set_anchor.invalid_while_closed/repro.log) | 4 ms |
| [Exclusive edge 0](zwlr_layer_surface_v1.set_exclusive_edge.automatic.wlfz) | Replay stops at op 6 on `layerShell.automaticExclusiveEdge`. The top+bottom anchored commit gets configure with no error. `layer-shell/exclusive-edge-value-domain` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.set_exclusive_edge.automatic/repro.log) | 2 ms |
| [Exclusive edge top\|left](zwlr_layer_surface_v1.set_exclusive_edge.bitfield.wlfz) | Replay stops at op 6 on `layerShell.exclusiveEdgeBitfield`. The commit gets configure with no error. `layer-shell/exclusive-edge-value-domain` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.set_exclusive_edge.bitfield/repro.log) | 2 ms |
| [`on_demand` at version 3](zwlr_layer_surface_v1.set_keyboard_interactivity.legacy_mode.wlfz) | Replay stops at op 5 on `layerShell.legacyKeyboardMode`. sway accepts mode 2 and sends configure. `layer-shell/old-keyboard-mode` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.set_keyboard_interactivity.legacy_mode/repro.log) | 2 ms |
| [Invalid updated layer](zwlr_layer_surface_v1.set_layer.invalid_layer.wlfz) | `consistent`, with `clause-gap zwlr_layer_surface_v1.set_layer.invalid_layer 6 7` and `gap layerShell.invalidSetLayer`. sway posts surface code 1 (`invalid_size`), “Invalid layer 4”. `layer-shell/set-layer-error-identity` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.set_layer.invalid_layer/repro.log) | 2 ms |
| [Commit before ack](zwlr_layer_surface_v1.commit.buffer_before_ack.wlfz) | Replay stops at the preceding attach (op 13, `layerShell.bufferBeforeAck`) and never reaches the commit at op 14. sway posts code 2, “layer_surface has never been configured”, at op 15. `layer-shell/pre-ack-error-identity` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.commit.buffer_before_ack/repro.log) | 2 ms |
| [Manager destroy at version 2](zwlr_layer_shell_v1.destroy.since.wlfz) | `rawreq shell 1`. sway posts `wl_display.invalid_method`, “invalid version … (2, need at least 3)”. Replay: `op=3: rawreq bypasses typed protocol checks`. [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_shell_v1.destroy.since/repro.log) | 3 ms |
| [`set_layer` at version 1](zwlr_layer_surface_v1.set_layer.since.wlfz) | `rawreq l 8 u:3`. sway posts `wl_display.invalid_method`, “(1, need at least 2)”. Replay: `op=6: rawreq bypasses typed protocol checks`. [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.set_layer.since/repro.log) | 2 ms |
| [`set_exclusive_edge` at version 4](zwlr_layer_surface_v1.set_exclusive_edge.since.wlfz) | `rawreq l 9 u:1`. sway posts `wl_display.invalid_method`, “(4, need at least 5)”. Replay: `op=7: rawreq bypasses typed protocol checks`. [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/zwlr_layer_surface_v1.set_exclusive_edge.since/repro.log) | 1 ms |

### Gap programs

| Program | Model and recorded outcome | Client time |
| --- | --- | ---: |
| [Buffer scale and damage before configure](gap-buffer-manipulation.wlfz) | `set_buffer_scale` and `damage_buffer` are sent before the first configure, followed by a normal handshake and map. sway accepts them, and the model, which counts only a non-null attach as a buffer action, is `consistent`. [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-buffer-manipulation/repro.log) | 3 ms |
| [Zero size and unanchored edge](gap-commit-precedence.wlfz) | `consistent`, with `gap layerShell.commitPrecedence` and clause-gap rows for `commit.invalid_size` and `commit.invalid_exclusive_edge` at op 7. sway reports `invalid_size` (1). `layer-shell/commit-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-commit-precedence/repro.log) | 2 ms |
| [Duplicate with invalid layer](gap-duplicate-invalid-layer.wlfz) | `consistent`, with `gap layerShell.constructorPrecedence` and clause-gap rows for `get_layer_surface.duplicate` and `get_layer_surface.invalid_layer` at op 6. sway reports manager `invalid_layer` (1). `layer-shell/constructor-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-duplicate-invalid-layer/repro.log) | 2 ms |
| [Invalid keyboard mode after closed](gap-closed-malformed-interactivity.wlfz) | After `closed`, mode 3 is accepted silently, and the model's `closed.ignore_changes` gives `consistent`. sway rejects anchor 16 after `closed` but ignores mode 3, so its post-close validation differs by request. `layer-shell/malformed-change-after-closed` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-closed-malformed-interactivity/repro.log) | 5 ms |
| [Offset attach before configure](gap-attach-offset-precedence.wlfz) | `consistent`, with `gap layerShell.attachPrecedence` and clause-gap rows for `wl_surface.attach.invalid_offset` and `attach.before_configure` at op 11. sway reports `wl_surface.invalid_offset` (3). `layer-shell/attach-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-attach-offset-precedence/repro.log) | 4 ms |
| [Offset attach before ack](gap-unacked-offset-precedence.wlfz) | `consistent`, with `gap layerShell.attachPrecedence` and clause-gap rows for `invalid_offset` and `attach.before_ack` at op 13. sway reports `invalid_offset` (3). `layer-shell/attach-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-unacked-offset-precedence/repro.log) | 1 ms |
| [Buffer and invalid layer](gap-buffer-invalid-layer.wlfz) | `consistent`, with `gap layerShell.constructorPrecedence` and clause-gap rows for `already_constructed` and `get_layer_surface.invalid_layer` at op 12. sway reports `invalid_layer` (1). `layer-shell/constructor-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-buffer-invalid-layer/repro.log) | 4 ms |
| [Duplicate of a mapped layer](gap-duplicate-mapped.wlfz) | `consistent`, with `gap layerShell.constructorPrecedence` and clause-gap rows for `get_layer_surface.duplicate` and `already_constructed` at op 17. sway reports `role` (0). `layer-shell/constructor-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-duplicate-mapped/repro.log) | 3 ms |
| [Subsurface role and invalid layer](gap-role-invalid-layer.wlfz) | `consistent`, with `gap layerShell.constructorPrecedence` and clause-gap rows for `get_layer_surface.role` and `get_layer_surface.invalid_layer` at op 8. sway reports `invalid_layer` (1). `layer-shell/constructor-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-role-invalid-layer/repro.log) | 1 ms |
| [Subsurface role and buffer](gap-role-buffer.wlfz) | A desynchronized subsurface commits a buffer before `get_layer_surface`. `consistent`, with `gap layerShell.constructorPrecedence` and clause-gap rows for `get_layer_surface.role` and `already_constructed` at op 16. sway reports `role` (0). `layer-shell/constructor-error-precedence` · [Recording](../../runs/phase4/layer-shell/s4/generated/layer-shell/gap-role-buffer/repro.log) | 2 ms |

The first fault or gap ends replay, so each program reaches its target
with accepted requests only. Programs that use shm buffers bind `wl_shm`
and create the pool, buffer and surface behind two roundtrips before any
layer request. The post-close program also waits for a roundtrip between
the ack and the mapping commit. Without those fences the current checker
ends at its frontier width bound, even at width 16384. The archived
`targeted/layer-shell` controls `early-attach`, `attach-before-construction`,
`before-ack-attach`, `output-close` and `popup-parent-twice` hit the same
bound in `runs/phase4/combined.tsv`. Phase 3 replay reached their targets:
a divergence for the first two and gap-inconclusive verdicts for the other three.

## Remaining clauses

| Clause | Reason |
| --- | --- |
| `zwlr_layer_shell_v1.destroy.since` | A typed `req` is `skip:since`, so the program uses `rawreq`. The decoder turns every `raw`/`rawreq` into an opaque `rawreq bypasses typed protocol checks` record (`replay-work/decode.py`, `raw`), so the version gate can never produce a `COVERED` row. The recording shows the XML-consistent `wl_display.invalid_method`. |
| `zwlr_layer_surface_v1.set_layer.since` | Same as above (version 1, opcode 8). The recording shows `invalid_method`. |
| `zwlr_layer_surface_v1.set_exclusive_edge.since` | Same as above (version 4, opcode 9). The recording shows `invalid_method`. |
| `zwlr_layer_surface_v1.commit.buffer_before_ack` | Shadowed. The guard needs a committed buffer in the `fresh` or `configuring` phase. In the model the only way to get one is a non-null attach in those phases, which first triggers `attach.before_configure` or `attach.before_ack`, and replay stops there. `gaps/layer-shell.md` already notes that this commit probe cannot isolate the clause. |

Eight of the ten gap programs give clause-gap rows. Three of them supply
`get_layer_surface.already_constructed` and two supply
`get_layer_surface.duplicate` under a precedence gap, which adds to the
direct controls above. The overlap table in
[the gap audit](../../gaps/layer-shell.md#clause-overlaps) now has a
recording for each reachable pair. The commit-time `buffer_before_ack`
pairs remain unreachable for the reason given above.

Recording took 2.98 s for the first twenty programs, 1.14 s for the
next batch and 0.34 s for the last two edits; `record.tsv` lists the
earlier recordings as cached. Replay of all twenty-six took 1.97 s at the
default width with `runs/phase4/s4/replay`. A width-2048 cross-check
([replay](../../runs/phase4/layer-shell/s4/replay-w2048.tsv)) gave the
same verdicts in 7.23 s.

## Named gaps without programs (gap round)

Of the `gap "…"` names in `LayerShell.lean`, archived or generated recordings reach every one except the one below.

- `layerShell.popupLinkUnavailable`: an attribution fallback. Every live `xdg_popup` gets its link in `xdg_surface.get_popup` (`World.putPopup`), and `World.kill` removes the link and the object together. The `get_popup` branch checks the `xdg_popup` interface first, so a live popup with no link cannot occur in the combined `replay-final` model. `LayerShellReplay.lean` only reads links and never creates them.
