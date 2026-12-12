# XDG activation replay triage

The activation-only native checker replayed 489 archived inputs with zero
tool failures. It returned 510 consistent and 1,557 inconclusive
connection-prefix verdicts, with zero divergences. Ten of 14 activation
clause IDs have full evidence. The raw normalized survey found 122 token
`done` deliveries and 22 activation protocol errors. The checker matched
the error interface, incarnation and code in 20 inputs. Its local scope
can lose other paths at unrelated requests, partial records and the
frontier bound. [Build and axiom audit](../runs/phase3-xdg-activation-worker/scratch-build.log) · [Replay](../runs/phase3-xdg-activation-worker/replay-verified.tsv) · [Normalized event inventory](../runs/phase3-xdg-activation-worker/survey.log)

| Key | Class | Evidence |
| --- | --- | --- |
| `repeat-commit-disposition` | Gap | The two commits at operations 3 and 4 target token incarnation 4. The next dispatch receives `done` and then error 0 on that token. The enum describes a previously used token without defining the first use. [Program](../programs-all/02809.wlfz) · [Recording](../runs/pilot/programs-all/02809/repro.log) |
| `setter-after-commit-disposition` | Gap | `00938` sends `set_serial` on the committed token at operation 9 and receives error 0 at operation 13. `01086` sends `set_surface` at 16 and receives `done` and error 0 at 17. `00210` sends `set_app_id` at 59 and receives error 0 at 65. The XML specifies the ordering using “Must be sent before commit.” [Serial record](../runs/pilot/programs-all/00938/repro.log) · [Surface record](../runs/pilot/programs-all/01086/repro.log) · [App ID record](../runs/pilot/programs-all/00210/repro.log) |
| `repeated-draft-serial` | Gap | Three `set_serial` requests precede any commit on token 9 and a roundtrip at operation 23 succeeds. The returned `done` events belong to other tokens. Setter replacement remains unspecified. [Program](../programs-all/03343.wlfz) · [Recording](../runs/pilot/programs-all/03343/repro.log) |

The final checker retains the legal code-0 explanation for late requests.
Twenty previously inconclusive connection prefixes become consistent
under that reading. Three inconclusive verdicts mention
`doneOutsideCommit`. The raw recordings for `02289`, `03063` and `03343`
place a commit before the affected delivery. The diagnostic comes from
a candidate that had processed too short a request prefix. It is
insufficient evidence of output before commit.

In `00074`, the manager is destroyed at operation 100 and the earlier
token object commits at 101 and receives `done` at 102. In `01772`,
a token delivered to c0 at 82 is used in c1's `activate` at 93 after
c0 destroys the token resource at 90. The recording shows an activation
request and the protocol preserves compositor discretion over its outcome.
[Manager lifetime record](../runs/pilot/programs-all/00074/repro.log) · [Token transfer record](../runs/pilot/programs-all/01772/repro.log) · [XML](../../../protocols/wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml)

The four clause branches without full coverage are the open duplicate
commit and the three open post-commit setter branches. Evidence of a
particular error matches the separate `already_used` clause.

## Phase 4 clause programs (s4)

Four clause-named programs each commit a token, observe `done` at a
roundtrip, then send the late request. The next roundtrip reports
`xdg_activation_token_v1:0` (already_used), message “The activation
token has already been used”, on the token. Each replay is consistent and
credits `xdg_activation_token_v1.error.already_used`. The open
`*.after_commit` branch gets no row. [Replay](../runs/phase4/xdg-activation/s4/replay.tsv)

- `xdg-activation/repeat-commit-disposition` gains
  [commit.after_commit](../generated/xdg-activation/xdg_activation_token_v1.commit.after_commit.wlfz).
- `xdg-activation/setter-after-commit-disposition` gains
  [set_serial.after_commit](../generated/xdg-activation/xdg_activation_token_v1.set_serial.after_commit.wlfz),
  [set_app_id.after_commit](../generated/xdg-activation/xdg_activation_token_v1.set_app_id.after_commit.wlfz)
  and [set_surface.after_commit](../generated/xdg-activation/xdg_activation_token_v1.set_surface.after_commit.wlfz).

### Late request attribution

The four `after_commit` controls send a setter or a second `commit` after
`commit`, and the compositor answers each with `already_used`. Replay keeps
both readings of a late request: the XML-open one and the `already_used`
error the enum allows. The error reading used to credit only
`xdg_activation_token_v1.error.already_used`, so the clause the request
reached stayed at zero. The `rejectLate` operation now names the request it
answers, and its decision carries that request's `after_commit` clause
together with the error clause. All four clauses now have full evidence.
This is a model finding. [Model](../model/Wayland/Proto/XdgActivation.lean) · [Replay adapter](../model/Wayland/Proto/XdgActivationReplay.lean) · [Programs](../generated/xdg-activation/)
