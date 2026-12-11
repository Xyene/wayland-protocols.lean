# Idle-notifier replay triage

The archived registry advertises `ext_idle_notifier_v1` version 2. The
native XDG shell, seat and idle-notifier slice replays 302 matching
programs from both corpora in 5.13 seconds. No targeted input matches
this protocol.
It returns 360 consistent, 887 inconclusive and 9 divergent connection
prefixes with zero tool failures. Six prefixes became consistent
compared with the 12.81-second XDG/seat baseline. The nine divergences have the
same program and connection in the baseline. [Registry evidence](../runs/phase3-registry.tsv) · [Replay](../runs/phase3-idle-notify-worker/replay-final.tsv) · [Comparison](../runs/phase3-idle-notify-worker/compare.txt)

Seven of 12 clauses have full evidence. The bind, both constructors
and the child destructor have accepted-effect evidence. Both idled
clauses and resumption with a qualifying-activity explanation
have observed-event evidence. The bind-version error has open-identity
evidence in `04266`. The remaining clauses are manager destruction,
malformed constructor arguments, the version 1 receiver's unavailable
version 2 method, and resumption specifically from newly effective
inhibition. [Clause coverage](../runs/phase3-idle-notify-worker/replay-final.tsv)

The decoder identifies 136 idled and 62 resumed observations with
known constructor incarnations in the matching archives. The deliveries
alternate on each incarnation. None of the recorded idled timeouts
exceeds the corresponding run's coarse total duration. Per-event
timing and the reason for resumption remain outside that positive
check. [Archived event audit](../runs/phase3-idle-notify-worker/inventory.txt)

Two interpretation gaps remain around newly effective inhibition and
logical seat removal. No confirmed compositor deviation was found.
[Gap analysis](../gaps/idle-notify.md) · [Structured findings](idle-notify.json)

## Phase 4 controls

**Inhibition after idled.** Both 40 ms notifications deliver `idled` at
operation 27. After the client creates an inhibitor on the already mapped
surface at operation 28, the ordinary notification delivers `resumed`
at operation 29. The input-only notification stays idle. The ordinary
notification delivers `idled` again at operation 35 after the inhibitor
is destroyed. The program injects no user input. In the companion run, the
client creates the inhibitor first. The input-only notification idles
while the inhibitor is held, and the ordinary notification idles after
the inhibitor is destroyed. “The compositor must not make the notification
object idle” specifies behavior during active inhibition. It gives no
required transition when a notification is already idle. The model has
both choices and the replay adapter treats the recorded resumption as
compatible with activity. [Onset program](../generated/idle-notify/gap-inhibition-start-after-idled.wlfz) · [Active-inhibitor comparison](../generated/idle-notify/control-input-timeout-ignores-active-inhibitor.wlfz) · [Onset recording](../runs/phase4/idle-notify/gap-inhibition-start-after-idled/repro.log) · [XML](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L85)

In the two-client comparison both timers idle at op 29. The
unmapped-surface inhibitor starts at op 30 and neither timer sends an
event through the following sync at op 33. The mapped-surface inhibitor
starts at op 34, and only the ordinary timer resumes at op 37. That
timer idles again at op 41 after the mapped-surface inhibitor is
destroyed. The composed checker accepts both connections and retains
the same activity explanation for the resumption. [Two-client program](../generated/idle-notify/ext_idle_notification_v1.resumed.inhibition_started.wlfz) · [Recording](../runs/phase4/idle-notify/session2/generated/idle-notify/ext_idle_notification_v1.resumed.inhibition_started/repro.log)

**Monitored logical seat removal.** The program binds the exact seat global
from a transient handle's `ready` event. The ordinary timer delivers
`idled` at operation 10. Destroying the transient handle removes the
seat global at operation 12. The ordinary timer sends no final
`resumed` and the input-only timer sends no `idled` in the remaining
observation window. Both notification objects accept destruction through
a completed barrier. In a matched comparison the seat survives the
input-only interval and that notification delivers `idled` before the
global disappears. The XML describes a notification as “tied to a seat”
and leaves its behavior after logical seat destruction open.
[Removal program](../generated/idle-notify/gap-monitored-logical-seat-removal.wlfz) · [Retained-seat comparison](../generated/idle-notify/control-retained-transient-seat-timeout.wlfz) · [Removal recording](../runs/phase4/idle-notify/gap-monitored-logical-seat-removal/repro.log) · [XML](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L42)
