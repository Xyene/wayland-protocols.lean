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
