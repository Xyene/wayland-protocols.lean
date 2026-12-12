# Text-input and input-method conformance controls

Six headless recordings completed every operation with `compositor ok`.
The combined checker returned five consistent verdicts and one
width-bound inconclusive verdict. Text-input and input-method clause
reachability rose from 23 of 35 to 25 of 35. One reached clause has a
direct recorded deviation in how the compositor handled the request.
[Replay evidence](../../runs/phase4/text-input/final/replay.tsv)

| Program | Model and recorded outcome | Client time |
| --- | --- | ---: |
| [Manager teardown](zwp_text_input_manager_v3.destroy.retire_manager.wlfz) | The version-1 manager bind reaches the destructor at operation 2, the barrier confirms it at operation 3, and the checker credits `zwp_text_input_manager_v3.destroy.retire_manager`. [Recording](../../runs/phase4/text-input/final/generated/text-input/zwp_text_input_manager_v3.destroy.retire_manager/repro.log) | 8 ms |
| [Focused edit and disable](focus-edit-disable.wlfz) | A mapped toplevel gets `enter`, the committed app state gives the method `activate` and `done`, the app receives `commit_string("accepted")` and `done(1)`, and disabling input yields method `deactivate` and `done`. [Recording](../../runs/phase4/text-input/final/generated/text-input/focus-edit-disable/repro.log) | 9 ms |
| [Popup child teardown](popup-child-first.wlfz) | Destroying the popup before destroying its surface and method reaches `zwp_input_popup_surface_v2.destroy.retire_role_object` through the final barrier. [Recording](../../runs/phase4/text-input/final/generated/text-input/popup-child-first/repro.log) | 11 ms |
| [Keyboard grab and release](keyboard-grab-release.wlfz) | A virtual keyboard supplies capability and keymap, the method grab receives `repeat_info(25, 600)`, and the barrier confirms orderly grab release. [Recording](../../runs/phase4/text-input/final/generated/text-input/keyboard-grab-release/repro.log) | 19 ms |
| [Competing enable](zwp_text_input_v3.enable.already_enabled.wlfz) | The accepted model prefix reaches the competing-enable clause. The trace shows the second input activates the method again and receives an edit while the first is enabled. [Recording](../../runs/phase4/text-input/final/generated/text-input/zwp_text_input_v3.enable.already_enabled/repro.log) · [Triage](../../divergences/text-input.md#a-second-enable-takes-over-the-active-seat) | 10 ms |
| [Stale serial and pending reset](zwp_input_method_v2.commit.stale_serial.wlfz) | The staged string is absent both after the stale commit and after a commit with the current serial and no new edit. An explicit fresh edit arrives. Replay explains setup through the second method `done` before reaching its width bound. [Recording](../../runs/phase4/text-input/final/generated/text-input/zwp_input_method_v2.commit.stale_serial/repro.log) | 13 ms |

The manager destructor says “Destroy the wp_text_input_manager object.”
A bind followed by the destructor is the shortest request sequence that
can reach this clause from a fresh connection. `managerTeardownHitsClause`
evaluates the composed model's bind and destructor with the replay request
hooks and checks that the stable target ID is selected and only the display
and registry remain live. Its axiom audit reports `[propext, Classical.choice,
Quot.sound]`. [XML](../../../../protocols/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml#L590)
· [Model check](ModelCheck.lean) · [Axiom output](../../runs/phase4/text-input/final/model-check.txt)

`competingEnableKeepsOwner` checks that the competing-enable decision
preserves the owner and emits no events. The combined replay reports the
exact target op 26 and corroborating roundtrip 28. Attribution of
unsolicited method events to a specific app is outside its per-connection
contract. `staleSerialHitsOpenResponse` checks the XML-open clause
selected for serial 1 after two method `done` events. The former uses
`[propext, Quot.sound]` and the latter uses
`[propext, Classical.choice, Quot.sound]`.

## Remaining clauses

The fresh registry advertises version 1 for
`zwp_text_input_manager_v3`. The two `set_available_actions` clauses and
the `show_input_panel` and `hide_input_panel` clauses require version 2.
The version-2 overlap between an unfocused app and invalid actions remains
a typed-model witness. [Registry recording](../../runs/phase4/text-input/zwp_text_input_manager_v3.destroy.retire_manager/repro.log)
· [Text-input XML](../../../../protocols/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml)
· [Overlap theorem](../../model/Wayland/Proto/TextInputInvariants.lean)

| Clause | Existing evidence |
| --- | --- |
| `zwp_input_method_v2.commit.stale_serial` | The generated stale commit reaches the typed guard and probes forwarding and pending reset. The full recording still hits the checker width bound at widths 128, 512 and 4096. The XML leaves the pending state effects open. |
| `zwp_input_method_v2.commit_string.invalid_length` | The XML sets a length limit. The model ends at the open `textInput.invalidText` response. |
| `zwp_input_method_v2.get_input_popup_surface.role` | The existing isolated popup reassignment report records a conformance divergence and explains the absence of full evidence. |
| `zwp_input_method_v2.grab_keyboard.existing_grab` | The XML specifies grab release. The archived competing-grab trace reaches the model's open duplicate-grab response. |
| `zwp_input_method_v2.set_preedit_string.invalid_range` | The XML constrains cursor positions. The model leaves the response open. |
| `zwp_text_input_v3.set_surrounding_text.invalid_range` | The XML constrains UTF-8 byte indices. The model leaves the response open. |

The popup and grab controls establish the supported single-owner and
child-first lifecycles. The archived method-child lifetime, duplicate
grab, malformed text and version-2 action overlap remain open. Nine
Phase 3 `textInput.invalidText` prefixes reached invalid preedit
positions. The XML specifies valid positions and gives no response to
invalid input.
[Existing triage](../../divergences/text-input.md) · [Gap audit](../../gaps/text-input.md)

Each program ran through `tools/run-program.sh` and the Phase 3 combined
`replay --coverage` executable. Recording took 3.04 s and replay took
0.73 s. The Lean certificate ran with
`lake env lean --root=.. ../generated/text-input/ModelCheck.lean` from
`model/`.

## Named gap programs (s4g)

Recordings and replay: `runs/phase4/text-input/s4g/`.

| Program | Gap | Target op | Compositor behaviour |
| --- | --- | --- | --- |
| [gap-stale-method-commit.wlfz](gap-stale-method-commit.wlfz) | `textInput.staleMethodCommit` | 39 | Active input method sends `commit_string` then `commit(7)` (one `done` seen). No `zwp_text_input_v3` event follows: the staged string is not applied. |


## Named gaps without programs

- `actionWhileUnfocused`: needs `set_available_actions`, a `zwp_text_input_v3` version 2 request; the registry advertises `zwp_text_input_manager_v3` version 1 only.

