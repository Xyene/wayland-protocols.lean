# Session lock interpretation and evidence

The model owns session lock objects, their creation and finish phases, and
lock-surface role resources keyed by lock and output identity. Output aliases
share the registry global identity when the trace provides it. The core owns
object incarnation, surface buffer state and permanent surface roles.
The archived headless logs expose events delivered to clients, with frame
presentation, normal-client input exclusion and authentication outside this
projection. The `locked` event has a firm presentation prerequisite, and the
policy for when the compositor can safely show a locked frame remains outside
the available evidence. [Session-lock XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L72)

## Independently enabled errors

`get_lock_surface` has three state clauses with different error codes on
`ext_session_lock_v1`. Each pair has a reachable witness with the third
guard disabled. No sentence chooses which code to send in the overlap. The
model requires a fatal error and leaves its identity open.

| Enabled clauses | Lean witness | Error codes |
| --- | --- | --- |
| Existing role and occupied output | `roleAndOutputOverlap` | 2 and 3 |
| Existing role and pending non-null buffer | `roleAndBufferOverlap` | 2 and 4 |
| Pending non-null buffer and occupied output | `bufferAndOutputOverlap` | 4 and 3 |

The witness prefix gets a lock surface for one output, leaving a second output
unoccupied. Each overlap selects that same or a second bare surface and the
occupied or unoccupied output. The buffer conditions use a previously accepted
non-null attach. The single-fault recordings exercise the constructor for an
occupied output, an already-roled subsurface, and a bare surface with a pending
buffer. The recorded pending-buffer case ends without an error and is triaged
as a deviation. [Proof](../model/Wayland/Proto/SessionLockInvariants.lean) · [Constructor XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L192) · [Duplicate output](../runs/session-lock/targeted/session-lock/duplicate-output/repro.log) · [Existing role](../runs/session-lock/targeted/session-lock/subsurface-role-conflict/repro.log) · [Pending buffer](../runs/session-lock/targeted/session-lock/buffer-before-role/repro.log)

An initial null commit violates the first-ack and non-null-buffer clauses
simultaneously, so the checker requires an error with open identity.
`firstAckAndNullOverlap` checks a reachable prefix. The archived double-fault
case reports code 1. A buffered pre-ack commit reports code 0, and a null
commit after an ack reports code 1. The mismatch clause needs an acknowledged
configure and a non-null buffer, as proved by `mismatchExcludesBeforeAck` and
`mismatchExcludesNull`. Each retirement opcode has one error clause, and the
success branch has its complementary guard. A successful acknowledge consumes
the matching configure and earlier entries in send order.
[Proof](../model/Wayland/Proto/SessionLockInvariants.lean) · [First-ack XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L240) · [Double-fault recording](../runs/session-lock/targeted/session-lock/commit-before-ack-null/repro.log) · [Buffered control](../runs/session-lock/targeted/session-lock/commit-before-ack/repro.log) · [Null control](../runs/session-lock/targeted/session-lock/commit-null-after-ack/repro.log)

## Initial configure visibility

The constructor schedules its first configure as part of processing, as
required by “On binding this interface the compositor will immediately send
the first configure event.” The client then sends an attachment before it
dispatches the configure in the archived probe, which gets a configure and
completes both roundtrips. The prohibition on attaching before the
configure can be read relative to send or receipt. The model uses send because
that is what the immediate-send sentence specifies. A client-side request
and a later dispatch alone cannot determine send order.
[Constructor XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L192) · [Send rule](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L246) · [Recording](../runs/session-lock/targeted/session-lock/attach-before-configure/repro.log)

## Objects after refusal, unlock or output removal

The protocol keeps existing children valid after the parent is destroyed
and says the compositor will no longer use them. `retireLockKeepsChildren`
proves the payload part of that rule. The exact handling of child
operations after retirement, refusal or global removal remains open where
the inert-object reading and always-enforced error clauses differ. An
acknowledgement of an already consumed config and a subsequent buffered
commit both complete after unlock in the archived probe. A child can also
be constructed after receiving `finished` for a failed lock in a separate
archive. That run completes two roundtrips before destroying the child
and supplies no initial configure for it. Specify whether such a child is
inert, and which requests and events still have their active-lock semantics.
[Finish XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L165) · [Unlock XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L211) · [Output-removal XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L270) · [Refusal recording](../runs/session-lock/targeted/session-lock/child-after-refusal/repro.log) · [Unlock recording](../runs/session-lock/targeted/session-lock/child-after-unlock/repro.log)

## Evidence boundaries

The retirement request checks whether `locked` has been sent. If the
recording has yet to show a creation response at processing time, replay
retains both absent and in-flight alternatives. An observed refusal fixes
that choice and forbids later `locked` on the same object. An
`ack_configure` referencing a known consumed serial is an invalid-serial
error. An unobserved serial remains inconclusive because dispatch may lag
the required send. Serial wrap or repeated observed serial values are outside
the configured sequence projection. Dimensions are exact at the next commit
after the latest acknowledgement when the buffer geometry is known. The
model recognizes shared-memory sizes, buffer scale and transform, and known
viewport dimensions. Missing buffer geometry at that commit is inconclusive.
[Retirement XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L137) · [Configure serial XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L284) · [Dimensions XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L314)
