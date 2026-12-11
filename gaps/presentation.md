# Presentation time

The recording advertises `wp_presentation` version 2. Both interface types
come from the checked-in `Wire.SurfaceTiming` module, which includes the
version-3 rate flags from the workspace XML. A model connection owns the
global clock domain, manager objects, feedback objects, and numbered
submissions. An accepted core surface commit associates all pending feedback
on that incarnation with one submission. An accepted surface destroy
allows terminal feedback even for a request that never reached a commit.
The presentation manager destructor leaves the feedback and submission
tables intact. [Presentation XML](../../../protocols/wayland-protocols/stable/presentation-time/presentation-time.xml)

## Commit association and discard before a commit

The feedback request says “Request presentation feedback for the current
content submission on the given surface.” The feedback interface says
“One object corresponds to one content update submission (wl_surface.commit).”
“Current” does not name a precise request boundary. The model associates
feedback with the next accepted commit. A report before that boundary stops
replay at an ambiguous association. The archive for
`presentation-before-commit` shows no feedback from request 17 through the
roundtrips before and after commit 21. It supplies no positive event that
would identify a prior or next submission. A separate corpus sequence
requests two objects and gets identical presentation payloads for the pair
after committing. [Boundary probe](../runs/surface-timing/targeted/surface-timing/presentation-before-commit/repro.log) · [Paired control](../runs/pilot/programs-all/01833/repro.log)

The pending-destroy probe sends feedback at op 4 and destroys the uncommitted
surface at op 5. The feedback object gets `discarded` at op 6. The submitted
control adds a commit at op 5 and gets the same terminal outcome at op 7.
The destruction example in the interface description concerns a content
update, and the text leaves open how to describe feedback whose surface dies
before any submission exists. Both cases are admitted by the model.
[Pending destruction](../runs/surface-timing/targeted/surface-timing/presentation-destroy-pending/repro.log) · [Submitted destruction](../runs/surface-timing/targeted/surface-timing/presentation-destroy-submitted/repro.log)

## Progress and environment

The XML ties `presented` to the display becoming visible and allows
`discarded` on supersession or destruction. It gives no deadline in
roundtrips. The same-submission targeted probe binds the same output twice,
requests two feedback objects, destroys the manager and commits the surface.
Neither object delivers a terminal event in the observed interval. The
recorded configure and successful sync establish processing of the client
requests. Scanout and realized presentation time remain unknown.
[Same-submission and manager destruction](../runs/surface-timing/targeted/surface-timing/presentation-same-submission/repro.log)

The replay projection checks observed completion payloads and keeps completed
samples available for other feedback on the same submission. A
`sync_output` must identify a live `wl_output` at its supported replay point.
Known aliases on one feedback share a registry identity and may appear once
each. Dispatch traces lack the snapshot of all binds at the time of server
send, so the presence of one alias does not determine which other aliases
had to receive the event. Frame timing, refresh capabilities, synchronized
subsurface application, and physical output availability require environment
and scheduling detail beyond this client's projection. Version 3 reached no
recorded bind. The argument guards model the numeric timestamp range, version
of each flag class and the requirement of nonzero refresh with a rate flag.

## Overlap audit

The manager bind, feedback constructor and destructor have disjoint typed
actions. The two shared callbacks have distinct request names.
`commit_assigns_pending` checks grouping and `commit_leaves_other` checks the
frame for records outside that group. `destroyManager_preservesFeedback` and
`destroySurface_neverReassignsSubmitted` establish their two teardown effects.

Clock and output fields have separate receivers or event names. For
`presented`, the timestamp, flag-version, refresh and commit-association
checks are conjunctive. The shared terminal effect requires all applicable guards. A failed guard
reports a diagnostic. Both terminal events use
the same retirement effect. Distinct outcomes on one submission would
conflict. The checked `mixedOutcome_reachableConflict` witness binds a
manager, creates two feedback resources on a single committed surface,
takes an allowed discarded observation, and rejects a presented result for
the other resource. The counterpart `sameSubmission_requiresCompatible`
proves that every accepted consistency guard agrees with each stored
completion for that submission. [Lean proof audit](../model/Wayland/Proto/PresentationInvariants.lean)
