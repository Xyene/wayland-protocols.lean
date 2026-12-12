# Text-input and input-method replay triage

| Finding | Class | Evidence |
| --- | --- | --- |
| `text-input/reassign-popup-role` | Deviation | Second popup constructor completes two confirmed roundtrips |
| `text-input/competing-enable` | Deviation | Second enable activates the method and takes over edit delivery |
| `text-input/method-child-lifetime` | Gap | Core destructor reports a live-role error after the method destructor |
| `text-input/duplicate-keyboard-grab` | Gap | Second grab's release reports an unknown object |
| `text-input/stale-method-commit` | Gap | Valid serial produces an edit batch and the stale control does not |
| `text-input/action-while-unfocused` | Gap | Checked version-2 model overlap |

## Permanent input-popup role

The popup constructor says “If the surface already has an assigned role,
the compositor must issue a protocol error.” Core `wl_surface` says
“Destroying the role object does not remove the role from the wl_surface.”
In `duplicate-popup-role` the first popup constructor was sent at
operation 6 on surface 7. The client destroyed that popup at op 7 and
completed the roundtrip at op 8. The second constructor was sent for the
same surface at op 9. Both roundtrips at ops 10 and 11 completed and the
result confirms all 12 operations with zero skipped commands and protocol
errors. The exception in the core for granting the same role again
applies only when the extension allows it. This constructor expressly
rejects any assigned role. The checker reports divergence.
[Method XML](../../../protocols/wlroots/input-method-unstable-v2.xml#L312) · [Core role lifetime](../../../protocols/wayland/wayland.xml#L1477) · [Program](../targeted/text-input/duplicate-popup-role.wlfz) · [Recording](../runs/text-input/targeted/text-input/duplicate-popup-role/repro.log)

Corpus program 01622 corroborates the finding. It constructs the first
popup at op 16, destroys it at op 21, then reassigns the role at op 33.
The new popup destructor at op 34 and the barrier at op 35 complete.
The focused targeted trace is the reproduction listed in the finding.
[Corpus program](../programs-all/01622.wlfz) · [Corpus recording](../runs/pilot/programs-all/01622/repro.log)

## Other probes

- A method constructor on an already associated seat receives
  `unavailable` on the second object at op 5. Its edits and commit are
  subsequently ignored. Destroying the manager leaves the primary method
  usable, and all 15 operations complete. The checker explains the trace.
  [Program](../targeted/text-input/duplicate-method.wlfz) · [Recording](../runs/text-input/targeted/text-input/duplicate-method/repro.log)
- Destroying a core surface with a live popup role receives code 4 at op 9.
  The retired proxy leaves the interface and incarnation unknown. With
  method destruction first, the same code occurs at op 12. The checker
  explains the first trace with partial attribution and diverges on the
  second under its child-retirement interpretation. The destructor's
  misspelled parent and child lifetime need clarification.
  [Live-role control](../runs/text-input/targeted/text-input/live-popup-surface-destroy/repro.log) · [Method-first probe](../targeted/text-input/method-child-lifetime.wlfz) · [Recording](../runs/text-input/targeted/text-input/method-child-lifetime/repro.log)
- A second keyboard grab completes the barrier at op 7. The release sent
  at op 8 then reports `wl_display.invalid_object` at op 9. The checker
  reaches the duplicate-grab interpretation gap at op 6.
  [Program](../targeted/text-input/duplicate-keyboard-grab.wlfz) · [Recording](../runs/text-input/targeted/text-input/duplicate-keyboard-grab/repro.log)
- The active method's serial 1 commit delivers `commit_string("matched")`
  and `done(1)` at op 28. The next commit uses serial 0 and there is no
  matching delivery in the remainder of the trace. The XML's stale-state
  exception leaves forwarding and pending reset open.
  [Program](../targeted/text-input/method-serial.wlfz) · [Recording](../runs/text-input/targeted/text-input/method-serial/repro.log)
- A Phase 4 control stages `commit_string("pending")` after two method
  `done` events and commits it with serial 1 at op 28. No app edit arrives
  at the following barrier. A subsequent commit with current serial 2
  and no replacement string delivers only `done(2)`. An explicit
  `commit_string("current")` with serial 2 then reaches the app. The
  recording distinguishes forwarding from retaining a pending edit. The
  XML leaves the stale commit's effect on the pending buffer open.
  [Program](../generated/text-input/zwp_input_method_v2.commit.stale_serial.wlfz) · [Recording](../runs/phase4/text-input/final/generated/text-input/zwp_input_method_v2.commit.stale_serial/repro.log)

[Gap and overlap audit](../gaps/text-input.md)

## A second enable takes over the active seat

Text-input v3 says “Requests to enable a text input when another text
input is enabled on the same seat must be ignored by compositor.” Two
objects bound to one seat both receive `enter` for the same mapped
surface. Enabling and committing the first object yields `activate`
and `done` at op 23. The second object's empty commit completes op 25
without method activation. Its enable and commit at ops 26–27 produce
another `activate` and `done` at op 28 while the first is still
enabled. A method edit committed with serial 2 is then delivered to
the second object at op 31. All 49 operations complete without a skipped
command or protocol error. The extra activation and recipient change
establish the violation independently of the absence of an error.
[Text-input XML](../../../protocols/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml#L99)
· [Program](../generated/text-input/zwp_text_input_v3.enable.already_enabled.wlfz) · [Recording](../runs/phase4/text-input/final/generated/text-input/zwp_text_input_v3.enable.already_enabled/repro.log)

The combined checker reaches `zwp_text_input_v3.enable.already_enabled`
at op 26 with the op 28 barrier. Its current observation contract admits
method activations and edit deliveries without a uniquely matched
local source. A method can serve applications on other connections.
Attributing activations to the exact committed owner would require
positive evidence about the active application and the source of the
delivered batch. This recording establishes clause reachability in the
checker and the deviation through direct event evidence.
[Replay](../runs/phase4/text-input/final/replay.tsv)

### Checker status after the recipient check

The model already ignores the second enable: the seat's enabled owner
stays the first text input. The replay now refutes `preedit_string`,
`commit_string` and `delete_surrounding_text` delivered to a text input
that is not the enabled one on its seat. In the single-connection program
above, the method's own activation events multiply the retained
explanations and the replay stays at the frontier width bound at widths
8,192 and 32,768. A variant fenced with a roundtrip after every request,
not kept, stayed at the bound at 65,536. A second program runs the input method on its own
connection, so the text-input connection carries only text-input events.
There the edit reaches the second object (`commit_string("edit")`,
`done(1)`) and the connection diverges; a prefix ending before the
method's `commit_string` replays consistent.
[Program](../generated/text-input/competing-enable-separate-method.wlfz) · [Model](../model/Wayland/Proto/TextInputReplay.lean)

## Replay and proof audit

The native worker replay checked 1,074 archived inputs, including all six
targeted programs. The text-input-only run took 28.50 s and produced
984 consistent, 3 divergent and 3,800 inconclusive connection prefixes.
The XDG/text-input product took 33.26 s and produced 1,052 consistent,
86 divergent and 3,649 inconclusive prefixes. Both sweeps completed
without tool failures. The composition slice reached 23 of 35
text-input clause IDs and preserved all six targeted verdicts. The
extra divergences in the product include XDG checks and report
connection verdicts for the projection. The distinct text-input
findings above come from inspecting the affected operations and their
archived controls.
[Standalone replay](../runs/phase3-text-input-worker/after-standalone.tsv) · [Composition replay](../runs/phase3-text-input-worker/after-slice.tsv) · [Comparison](../runs/phase3-text-input-worker/compare.txt)

The source audit matched all 35 anchors against the XML. Eleven Lean
theorems passed with the standard axioms or no axioms. They cover role
permanence, retired receivers, focus-sensitive buffering, commit
counting, serial preservation, and two concrete request witnesses.
[Axiom audit](../runs/phase3-text-input-worker/invariants.log) · [XML anchor audit](../runs/phase3-text-input-worker/anchors.log)
