# Idle notify v2

Each notification stores its constructor mode, a shared seat key and a
minimum timeout in milliseconds. Construction starts active, accepts zero
milliseconds, and permits multiple children for one seat. Destroying a
manager preserves its children. Destroying a child retires that
incarnation and removes its phase. The version 2 input-only constructor
has its own receiver clause. [Protocol XML](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L27)

## Inhibition after idled

The ordinary mode says that if an inhibitor is active, the compositor
“must not make the notification object idle.” The protocol describes
resumption when user activity starts again. It leaves open whether an
inhibitor that becomes effective after the notification is idle should
produce `resumed`, and whether a later idled event can use quiet time
accumulated under that inhibitor. The idle-inhibit XML also distinguishes
an inhibitor established after the system idled from one that
subsequently becomes effective. A notification object's phase alone
gives no evidence about system idle. [Idle notify description](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L85) · [Idle inhibit description](../../../protocols/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml#L60)

The model permits a transition driven by newly effective inhibition for
ordinary notifications, with an explicit compositor choice to resume or
keep the existing phase. Input-only notifications accept
only a qualifying input as a cause of resumption. In `03634`, the
zero-timeout ordinary notification receives `resumed` at operation 49
after the client creates an inhibitor at operation 46. The input-only
notification receives `idled` at operation 55. The archive establishes
delivery order and the request sequence. An unobserved activity source
can also explain the ordinary resumption. [Program](../programs-all/03634.wlfz) · [Recording](../runs/pilot/programs-all/03634/repro.log)

A two-client control binds both notification modes on one connection and
creates inhibitors on another. Both timers idle. The unmapped-surface
inhibitor produces no resumption through a completed sync. The
mapped-surface inhibitor coincides with resumption for the ordinary timer
only. After that inhibitor is removed, the ordinary timer idles again
while the unmapped-surface inhibitor remains. The recording establishes
the differential sequence for the two controlled surfaces. Effective
inhibition and the cause of resumption stay outside the replay
projection. [Program](../generated/idle-notify/ext_idle_notification_v1.resumed.inhibition_started.wlfz) · [Recording](../runs/phase4/idle-notify/session2/generated/idle-notify/ext_idle_notification_v1.resumed.inhibition_started/repro.log)

## Monitored seat removal

The text ties each notification to a seat and gives the notification a
client-driven destructor. It leaves behavior after removal of the
logical seat open, including whether a last `resumed` is sent and whether
the child remains usable until its own destructor. Releasing one
`wl_seat` handle merely retires that handle. The model stores the
logical seat key at construction. The generated control observes actual
global removal after the ordinary timer has idled. Both children
remain quiet through the observation window and can be destroyed.
The retained-seat comparison waits until the input-only timer idles
before retiring the seat. [Constructor](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L42) · [Child destructor](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L106) · [Core seat release](../../../protocols/wayland/wayland.xml#L2129) · [Removal control](../generated/idle-notify/gap-monitored-logical-seat-removal.wlfz) · [Retained-seat comparison](../generated/idle-notify/control-retained-transient-seat-timeout.wlfz)

## Clause overlap and proofs

Bind acceptance partitions the version guard. The XML and the core error
enumeration leave the error identity of an out-of-range bind open.
Archived forced version 7 binds report `wl_registry` code 0. The
zero-version candidates were skipped after fatal errors on other
requests. The model leaves the version 0 disposition inconclusive.
[Forced bind evidence](../runs/pilot/programs-all/04266/repro.log) · [Core registry XML](../../../protocols/wayland/wayland.xml#L150)

The two construction clauses require different modes. The invalid
argument clause excludes either creation clause. A reachable version 1
receiver can be supplied both an unavailable version 2 request and an
invalid seat argument. That overlap crosses the receiver and argument
phases. The version 2 opcode has no version 1 argument signature.
`versionOneMalformedOverlapReachable` checks the typed witness.
Destructor dispatch is disjoint by receiver and opcode. The four
environment guards are pairwise disjoint by mode, current phase or
environment input. `environmentPhasesDisjoint` proves that claim for
every state, including reachable states. [Lean proofs](../model/Wayland/Proto/IdleNotifyInvariants.lean)

## Observation limits

Elapsed time from creation or qualifying activity, actual compositor
inhibitor effectiveness, and physical activity on other connections
are environment inputs. The checker explains a delivered `idled`
with a sufficient quiet interval and a delivered `resumed` with a
qualifying activity witness. These witnesses establish compatibility
with event sequence and object lifecycle. The recording alone cannot
verify the exact interval, inhibitor state, cause of resumption, or a
deadline for delivery. The checker has a connection-local state, so
quiet and activity witnesses for separate notifications do not establish
synchronized seat-wide activity. It treats violations of the modeled
event sequence as inconclusive under the current observer interface.
[Replay adapter](../model/Wayland/Proto/IdleNotifyReplay.lean) · [Event XML](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L112)
