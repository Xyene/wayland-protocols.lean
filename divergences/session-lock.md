# Session lock replay triage

Operation numbers are zero-based. The evidence comes from archived headless
recordings. The targeted controls isolate mandatory error clauses from their
independently enabled peers. The two constructor deviations have direct
positive evidence from configure events and completed roundtrips. Session
state and the contents of displayed frames are outside this replay
projection. [Overlap and evidence scope](../gaps/session-lock.md)

## Confirmed deviations

### Pending buffer at construction

The client attaches a non-null, valid shared-memory buffer at op 9 and
requests `get_lock_surface` on that surface at op 10. The new role gets
`configure(2, 1280, 800)` at op 11. Both roundtrips complete, with all
13 operations executed and an empty error list. The XML says, “Providing
a wl_surface which already has a role or already has a buffer attached or
committed is a protocol error, as is attaching/committing a buffer before
the first ext_session_lock_surface_v1.configure event.” The error table
names `ext_session_lock_v1.already_constructed` (4) for the buffer state.
[Program](../targeted/session-lock/buffer-before-role.wlfz) · [Recording](../runs/session-lock/targeted/session-lock/buffer-before-role/repro.log) · [XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L124)

### Recreate a permanently assigned role

The client constructs a lock role at op 6, destroys that role resource at
op 7, and constructs a second lock role on the same core surface at op 8.
The new lock surface receives a configure and two roundtrips complete
with zero errors. Core `wl_surface` specifies “Destroying the role object
does not remove the role from the wl_surface.” The lock constructor calls
an already-roled surface a protocol error and defines
`ext_session_lock_v1.role` (2). The earlier object's retirement clears
the occupied-output slot and leaves the permanent role.
[Program](../targeted/session-lock/recreate-role.wlfz) · [Recording](../runs/session-lock/targeted/session-lock/recreate-role/repro.log) · [Lock XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L192) · [Core role XML](../../../protocols/wayland/wayland.xml#L1493)

### Unlock request on a refused lock

The second client receives `finished` at op 20 after requesting a lock
while the first client has a lock. The second client sends
`unlock_and_destroy` at op 21 and its roundtrip completes at op 22.
All 23 operations execute without a protocol error. The request says,
“It is a protocol error to make this request if the locked event has not
been sent.” The error enum defines `ext_session_lock_v1.invalid_unlock`
(1). The finding concerns the required error on that refused object's
connection.
[Program](../targeted/session-lock/unlock-refused.wlfz) · [Recording](../runs/session-lock/targeted/session-lock/unlock-refused/repro.log) · [XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L124)

## Protocol gaps and controls

- A buffer attach follows client-side role construction and precedes
  dispatch of the initial configure. The trace is consistent with a
  configure sent during construction. [Initial configure visibility](../gaps/session-lock.md#initial-configure-visibility)
- Creating a child after lock refusal and re-acknowledging a consumed
  serial after unlock complete silently. The rule set for children of an
  inactive lock needs clarification. [Inactive objects](../gaps/session-lock.md#objects-after-refusal-unlock-or-output-removal)
- An initial null commit reports `ext_session_lock_surface_v1:1`. Both
  required error predicates hold. Independent controls report 0 for a
  buffered pre-ack commit and 1 for a null commit after acknowledgement.
  [Overlap and controls](../gaps/session-lock.md#independently-enabled-errors)
- The same output bound through two proxies produces `duplicate_output`
  on the lock. The configure, duplicate-ack and dimension controls all
  use their defined codes. The core surface destruction and locked-object
  destruction probes preserve numeric errors 4 and 0, respectively, after
  client-side retirement hides the reporting proxies.
  [Output aliases](../runs/session-lock/targeted/session-lock/duplicate-output-alias/repro.log) · [Duplicate ack](../runs/session-lock/targeted/session-lock/configure-duplicate-ack/repro.log) · [Dimensions](../runs/session-lock/targeted/session-lock/dimensions-mismatch/repro.log) · [Core surface lifetime](../runs/session-lock/targeted/session-lock/destroy-role-resource-first/repro.log) · [Locked destructor](../runs/session-lock/targeted/session-lock/invalid-destroy-locked/repro.log)

## Archived replay

The native session-lock adapter replayed 640 inputs in 12.93 s with zero
tool failures. The replay reported 658 consistent, 2,133 inconclusive
and one divergent connection prefix. The 18 targeted programs contribute
13 consistent, six inconclusive and one divergent prefix. Five targeted
prefixes exhaust the default frontier width. The sixth uses a subsurface
constructor, which the combined model supports. Its archived combined
replay accepts the expected role error. The two lock constructor
deviations use the positive wire evidence above because their default
and wider replays still hit the bound. The refusal and unlock request
yields the single divergence directly. [Native replay](../runs/phase3-session-lock-worker/replay-final.tsv) · [Combined baseline](../runs/phase3-teardown.tsv) · [Wide buffer case](../runs/phase3-session-lock-worker/wide-buffer-before-role.tsv) · [Wide role recreation](../runs/phase3-session-lock-worker/wide-recreate-role.tsv)

The final combined replay now explains `00937` c1. The lock surface commit
at operation 22 carries a 1-by-1 buffer at scale 255. The recorder gets
`wl_surface.invalid_size` at operation 23. Both the core size constraint
and the lock's dimensions constraint apply, so the combined checker keeps
the mandatory rejection and treats its identity as an overlap. The
fourth-batch model lacked the core scale constraint and rejected the
recorded error. [Recording](../runs/pilot/programs-all/00937/result.json)
· [Combined replay comparison](../runs/phase3-final-compare.txt)

Thirteen of the 17 clause IDs have full coverage, in 94 distinct programs.
The locked destroy error has partial attribution in eight programs.
`get_lock_surface.role` is confirmed in the combined archived
subsurface conflict control. The isolated run has zero matching
`already_constructed` and `invalid_unlock` errors. Those two branches
are exercised as deviations by their archived controls. [Clause evidence](../runs/phase3-session-lock-worker/replay-final.tsv) · [Subsurface control](../runs/session-lock/targeted/session-lock/subsurface-role-conflict/repro.log)

## Generated lifecycle controls

Two clients establish the normal retirement split. The first receives
`locked` and uses `unlock_and_destroy`. The competing client receives
`finished` and uses `destroy`. Both confirmed barriers complete. A separate
single-client control destroys the manager, then configures and paints the
lock surface before normal unlock and resource cleanup. Both recordings are
consistent through disconnect. [Refusal control](../generated/session-lock/ext_session_lock_v1.destroy.retire.wlfz) · [Refusal replay](../runs/phase4/session-lock/ext_session_lock_v1.destroy.retire/replay.tsv) · [Unlock control](../generated/session-lock/ext_session_lock_v1.unlock_and_destroy.retire.wlfz) · [Unlock replay](../runs/phase4/session-lock/ext_session_lock_v1.unlock_and_destroy.retire/replay.tsv)

### Configure on an output being removed

Disabling the bound output delivers `wl_registry.global_remove(55)` and then
`ext_session_lock_surface_v1.configure(3, 0, 0)` at op 11. The client destroys
the still-live role at op 12 and completes cleanup. The older checker stops
at the configure. It uses the output's inactive state as an event liveness
check even though the XML permits another configure “at the compositor's
discretion, for example if output geometry changes” and recommends destroying
lock surfaces after their outputs are removed. The model now accepts the event
while the parent lock remains active. The recorded retirement stays legal and
the removed output still unmaps the surface. [Program](../generated/session-lock/gap-output-removal-child-lifetime.wlfz) · [Recording](../runs/phase4/session-lock/gap-output-removal-child-lifetime/repro.log) · [Replay](../runs/phase4/session-lock/gap-output-removal-child-lifetime/replay.tsv) · [Configure XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L314) · [Destroy XML](../../../protocols/wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml#L270)

The Phase 3 baseline already has full evidence for every positive clause.
`ext_session_lock_v1.destroy.invalid_destroy` remains partial because the
recordings lack complete attribution after destructor proxy retirement.
`ext_session_lock_v1.unlock_and_destroy.invalid_unlock` remains uncovered by
matching evidence. The existing refused-lock control records successful
processing. The three partial commit-error rows also have full evidence in
other baseline programs. The positive lifecycle controls add accepted paths
through confirmation and clean retirement. The archived controls and typed
overlap witnesses retain the zero and partial error cases. [Recorded coverage](../coverage.md) · [Overlap audit](../gaps/session-lock.md)

## Phase 4 session 4 programs

- [Refused lock unlock](../generated/session-lock/ext_session_lock_v1.unlock_and_destroy.invalid_unlock.wlfz)
  reproduces [Unlock request on a refused lock](#unlock-request-on-a-refused-lock).
  A first client holds the lock and presents a lock surface. A second
  client's lock receives `finished` at op 19, and its `unlock_and_destroy`
  at op 20 completes the roundtrip at op 21 without an error. The replay
  gives a `divergence` verdict for that connection.
  [Recording](../runs/phase4/session-lock/s4/generated/session-lock/ext_session_lock_v1.unlock_and_destroy.invalid_unlock/repro.log)
