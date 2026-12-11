# XDG activation

The model follows token construction, optional draft claims, commit, the
deferred `done` event and separate token resource destruction. A claim's
seat key and serial are retained. A matching input observation supports
provenance only. The XML permits compositor-specific tests of recency, focus
and requesting surface.

A successful `activate` sends a request to a live `wl_surface`. The local
protocol has no activation-result event. The model projects compositor
outcomes to the same local token state. It preserves observed issuance when
the token object or manager is destroyed and accepts transfer to another
connection without requiring that connection to have observed issuance.
Validity, expiration, reuse of exported token strings and changes in
compositor focus remain policy. [Protocol and activate request](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L29)

## Repeat commit

The commit request "Requests an activation token based on the different
parameters" and the token error enum describes `already_used` as "The token
has already been used previously". The XML needs to say whether initial
commit itself counts as use and whether a second commit must raise the
error. The checker admits the named code and keeps an open response branch.
The checked prefix in `repeatedCommitReachable` reaches both branches after
a valid first request. [Commit](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L163) · [Reachable witness](../model/Wayland/Proto/XdgActivationInvariants.lean) · [Archived example](../runs/pilot/programs-all/02809/repro.log)

## Setters after commit

Each setter says "Must be sent before commit." The client-side ordering is
determinate and the compositor response is open. The enum supplies a legal
interpretation where these requests signal `already_used` on the receiving
token resource. `editLateDisjoint` proves that the late and editing guards
are disjoint. `commitRepeatDisjoint` does the corresponding check for commit.
The named error alternative and the open branch intentionally overlap on a
non-editable token. The normalized receiver and typed object arguments
establish applicability before the state tests. Different setter requests
have distinct opcodes. [Serial](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L120) · [Application ID](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L139) · [Surface](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L151) · [Error enum](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L115)

## Repeated draft claims

The XML describes each field as optional and gives a deadline. It leaves
replacement and repetition before commit open. The model stores the most
recent claim as draft metadata. Its issuance and activation decisions do
not rely on the compositor selecting that claim. In the archive, token
incarnation 9 receives three pre-commit `set_serial` commands before a
completed roundtrip. That token receives no observed `done`, so the
recording cannot identify the claim used at issuance. [Program](../programs-all/03343.wlfz) · [Recording](../runs/pilot/programs-all/03343/repro.log)

## Deferred issuance and captured strings

Commit queues a `done` obligation while the recipient lives. The XML does
not give a sync deadline. A `done` transition checks the live token's
awaiting state and retains the submitted draft with the observed result.
A second `done` on the same incarnation and a duplicate exact handle have
coverage diagnostics. The token string may be clipped by the recorder,
and the XML does not prescribe the representation of invalid tokens.
Captured strings without an exactness guarantee remain unnamed in the
issuance history. No archive case in the selected programs established
duplicate delivery or an exact handle collision. [Commit and done](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml#L163) · [Issued handle proofs](../model/Wayland/Proto/XdgActivationInvariants.lean)
