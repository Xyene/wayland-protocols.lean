# Idle notification conformance controls

Seven programs ran with `compositor ok`, executed every operation, and
returned eight consistent connections from the composed checker. They add
independent controls for the existing timeout, activity, and lifetime
clauses. Combined full coverage remains 8 of 12.
[Combined replay](../../runs/phase4/idle-notify/replay.tsv)

| Control | Recorded observations |
| --- | --- |
| [Input restarts the timers](control-input-restarts-timeout.wlfz) | Both timers deliver `idled` at op 38, `resumed` at op 41 on the injected pointer movement, and `idled` again at op 43. |
| [Input-only timeout during inhibition](control-input-timeout-ignores-active-inhibitor.wlfz) | With a visible inhibited surface, the input-only timer delivers `idled` at op 29. The ordinary timer delivers `idled` at op 33 after inhibitor destruction. |
| [Inhibition newly effective after idled](gap-inhibition-start-after-idled.wlfz) | Both timers deliver `idled` at op 27. Only the ordinary timer delivers `resumed` after inhibitor creation at op 28. It delivers `idled` again after inhibitor destruction. No input was injected. |
| [Inhibition from a separate connection](ext_idle_notification_v1.resumed.inhibition_started.wlfz) | Both timers deliver `idled` at op 29. Creating an inhibitor on an unmapped surface at op 30 produces no timer event through op 33. After inhibition starts on a mapped surface at op 34, the ordinary timer delivers `resumed` at op 37 and `idled` again at op 41 after removal. Both connections complete teardown. |
| [Timeout after manager and seat proxy retirement](control-timeout-after-manager-and-seat-proxy-retire.wlfz) | The version-1 ordinary child remains live after manager and seat-proxy destruction and delivers `idled` at op 8. |
| [Monitored logical seat removal](gap-monitored-logical-seat-removal.wlfz) | After `ready(56)` and bind of that exact seat, the ordinary timer delivers `idled` at op 10. Global removal at op 12 is followed by no timer events through the remaining window. Both child destructors complete. |
| [Retained seat comparison](control-retained-transient-seat-timeout.wlfz) | The same input-only timer delivers `idled` at op 14 when seat destruction is delayed. The seat is subsequently removed and both notification destructors complete. |

The inhibition comparison matches the model's permitted inhibition-resumption
transition. The recording shows the sequence and suppressed input-only
resumption. The replay adapter supplies an abstract activity witness for a
`resumed` delivery, so it does not attribute the event to inhibitor
effectiveness or verify exact timing. The focused executable Lean checks
derive the ordinary resumption for the inhibition stimulus, no input-only
resumption, and the ordinary keep-phase alternative. All three declarations
depend on `[propext, Classical.choice, Quot.sound]`.
[Stimulus checks](StimulusCheck.lean) · [Axiom output](../../runs/phase4/idle-notify/stimulus-axioms.txt)

| Baseline clause without full evidence | Reason |
| --- | --- |
| `ext_idle_notification_v1.resumed.inhibition_started` | The single- and two-connection experiments observe the expected wire outcome. The normalized recording carries no causal event that identifies inhibitor effectiveness, so replay attributes `resumed` to the abstract activity witness. |
| `ext_idle_notifier_v1.bind.unsupported_version` | This is a version-rejection rule. The archived forced bind has open error identity. New controls negotiate valid versions 1 and 2. |
| `ext_idle_notifier_v1.create.invalid_object_arguments` | This is a rejection rule for an invalid constructor argument. Every new controlled construction uses a live seat binding. |
| `ext_idle_notifier_v1.get_input_idle_notification.unsupported_version` | The method begins at version 2. The version-1 control uses the ordinary constructor. The existing typed model witness covers the receiver-version and invalid-argument overlap. |

These controls add positive evidence to both named gaps without imposing a
required disposition after inhibition onset or logical seat removal.
[Gap inventory](../../gaps/idle-notify.md) ·
[Replay triage](../../divergences/idle-notify.md) ·
[Protocol XML](../../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml)

## Named gaps without programs

- `invalidConstructorArguments`: needs malformed constructor arguments (dead or wrong-typed seat, non-fresh id); the clause cites `wl_display.invalid_method`.

