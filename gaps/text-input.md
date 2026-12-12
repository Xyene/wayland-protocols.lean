# Text input v3 and input method v2 interpretation gaps

The two manager globals advertise version 1 in the [archived registry](../runs/text-input/targeted/text-input/method-serial/repro.log). The checked-in text-input XML also specifies version 2. The model checks its versioned requests and projects its action, language and rectangle state. Version-2 controls are model witnesses. The corpus has no version-2 bind to this global.

## Request overlaps

| Clauses | Classification | Evidence |
| --- | --- | --- |
| Text-input requests after leave and enable while another text input is enabled | Compatible no-ops | `competingEnableCompatible` proves equal effects when both guards hold |
| Text-input commit after leave and counting all commits | Compatible with no text-state update | `unfocusedCommitCounts` shows the counter advances while pending and current text are unchanged |
| Text-input requests after leave and `set_available_actions` containing `none` or a duplicate | Reachable competing requirements | `unfocusedInvalidActionsOverlap` creates a version-2 text input, observes enter and leave, then sends the array `[0]` |
| Input-method unavailability and method request effects | Explicit receiver-phase precedence | The unavailable event says every further request except destroy must be ignored |
| Accepted text edits and malformed text | Disjoint guards | The state effect requires the text check to pass. A failed text check stops at an open response |

[Lean overlap checks](../model/Wayland/Proto/TextInputInvariants.lean)

Text-input `leave` says “After leave event, compositor must ignore requests from any text input instances until next enter event.” Version-2 `set_available_actions` says “If the available_actions array contains the none action, or contains the same action multiple times, the compositor must raise the invalid_action protocol error.” The version gate runs at dispatch. Within version 2, neither sentence specifies priority when both apply. The model emits `textInput.actionWhileUnfocused`. It also treats lack of focus before the first enter as an inactive state, while the quoted ignore rule explicitly discusses the period after a leave. [Text-input XML](../../../protocols/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml#L347)

## Input method lifetime and keyboard grabs

The method's destructor says “Destroys the zwp_text_input_v2 object and any associated child objects, i.e. zwp_input_popup_surface_v2 and zwp_input_method_keyboard_grab_v2.” The containing interface is `zwp_input_method_v2`. The model uses the containing interface and treats destruction as retiring its child objects and clearing any popup's live role link. In the archive the underlying surface destruction after the method destructor receives “surface was destroyed before its role object,” with code 4 and a retired reporting proxy. The subsequent popup destructor and grab release are skipped after fatal error. Clarify whether each child becomes inert or ceases to exist and when the role link is cleared. The recorded error leaves the child's precise post-destroy status open. [Method destructor XML](../../../protocols/wlroots/input-method-unstable-v2.xml#L361) · [Lifetime probe](../targeted/text-input/method-child-lifetime.wlfz) · [Recording](../runs/text-input/targeted/text-input/method-child-lifetime/repro.log)

The keyboard-grab request describes the configured grab and how to release it. It leaves replacement, rejection and lifetime of a second grab from the same method open. The recorded seat advertises zero capabilities. Both grab requests completed a dispatch barrier. Neither produces a logged `repeat_info`. Releasing the second proxy then receives `wl_display.invalid_object` for object 7. The remaining operations skip. The recording leaves open whether the grab was ever allocated, and which repeat parameters an input method should get when no keyboard is present. The model stops at `textInput.duplicateKeyboardGrab`. [Grab and repeat XML](../../../protocols/wlroots/input-method-unstable-v2.xml#L325) · [Probe](../targeted/text-input/duplicate-keyboard-grab.wlfz) · [Recording](../runs/text-input/targeted/text-input/duplicate-keyboard-grab/repro.log)

## Edit buffering, serials and malformed text

For a stale input-method commit, the XML says the compositor “must proceed as normal, except it should not change the current state of the zwp_input_method_v2 object.” The separation of current method state, pending edit reset and emitted app events needs clarification. In the archive, serial 1 sends `commit_string("matched")` and `done(1)`, while serial 0 sends no corresponding edit events through two later roundtrips. The model preserves the current method state for a stale serial and stops at `textInput.staleMethodCommit` when an active delivery would depend on the reading. The archived whole-prefix check also reaches its width bound on this longer probe. [Commit XML](../../../protocols/wlroots/input-method-unstable-v2.xml#L283) · [Program](../targeted/text-input/method-serial.wlfz) · [Recording](../runs/text-input/targeted/text-input/method-serial/repro.log)

The generated control observes two `done` events, stages a string and
commits with serial 1. The client sees no staged string on that commit
or on the next commit using current serial 2 with no replacement edit.
A fresh string committed with serial 2 is delivered. This determines
the observed forwarding and pending-edit behavior for this session.
The combined whole-prefix replay remains width-bound at 128, 512 and
4096, and the Lean clause check independently selects the XML-open
stale response after two `done` events.
[Program](../generated/text-input/zwp_input_method_v2.commit.stale_serial.wlfz)
· [Recording](../runs/phase4/text-input/final/generated/text-input/zwp_input_method_v2.commit.stale_serial/repro.log)
· [Model check](../generated/text-input/ModelCheck.lean)

The XML gives byte bounds and cursor rules but no error code or required ignore behaviour for malformed offsets and overlength strings. The model records `textInput.invalidText`. The Lean string preserves decoded UTF-8; capturing a wire string with invalid UTF-8 requires explicit recorder evidence. [Text limits](../../../protocols/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml#L63) · [Method string limits](../../../protocols/wlroots/input-method-unstable-v2.xml#L210)

## Evidence scope

The checker models ownership per seat inside each observed connection. Comparing activation, focus, edit delivery, and mutual exclusion across connections would require a joint replay of the seat and text-input event histories. Popup visibility is abstracted as available and active; this log has no independent visibility observation. Event sequence deadlines, action serial provenance and wraparound of long-lived commit counts remain unverified in the recordings.

## Recorded named gaps (s4g)

- `textInput.staleMethodCommit`: [generated/text-input/gap-stale-method-commit.wlfz](../generated/text-input/gap-stale-method-commit.wlfz) op 39. Active input method sends `commit_string` then `commit(7)` (one `done` seen). No `zwp_text_input_v3` event follows: the staged string is not applied. Recording: `runs/phase4/text-input/s4g/generated/text-input/gap-stale-method-commit/repro.log`.
