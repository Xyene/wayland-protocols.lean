# XDG replay checker fixtures

Build the replay executable, then run these commands from `jobs/lean-xdg`.

```sh
python3 -I replay-work/checker-fixtures.py
python3 -I replay-work/checker-fixtures.py --reference
python3 -I replay-work/checker-fixtures.py --list
python3 -I replay-work/checker-fixtures.py --emit reposition-both
```

These synthetic normalized records exercise the checker. Operation and row
indices identify fixture rows. The linked archived runs supply sway evidence.

- The popup setup and coalesced response follow the archived
  [mapped-reposition recording](../../runs/pilot/targeted/mapped-reposition/repro.log).
  The positive controls accept a reply for token 12 alone or complete replies
  for tokens 11 and 12. The negative controls use an unrequested token or
  place the only new, nonreactive popup configure before its reposition reply.
  The fixture includes ordinary shm buffer construction, with descriptor
  contents outside the observation projection.
- The [ack-twice recording](../../runs/pilot/targeted/ack-twice/repro.log)
  supplies the duplicate acknowledgement and the code collision between
  `xdg_surface:4` and `xdg_wm_base:4`. The controls test the expected error
  identity, a different interface, a different live incarnation on the same
  interface, and a record that retains only code 4. An explicit completed
  same-connection roundtrip conflicts with a fatal duplicate ack. The same
  roundtrip is legal when the runner skipped the duplicate request.
- The grab controls all use a delivered key-press serial. They exercise a
  prompt `popup_done`, a successfully configured and mapped popup, and a
  later `popup_done` after mapping. The first outcome alone cannot distinguish
  a policy denial from another permitted dismissal. No fixture treats a
  later event as proof of a specific earlier grab-policy choice.
- The initial configure can remain pending through completed roundtrips
  because the XML does not give that response a finite deadline. The
  [unmapped-parent recording](../../runs/pilot/targeted/unmapped-parent/repro.log)
  motivated this control. In the truncated fixture, a lost initial
  configure could have authorized the acknowledgement serial. That case
  requires an inconclusive result.

- The `limits-*` controls stage a conflict with a previously committed
  maximum. They admit early or commit-time rejection, allow the pending
  pair to be repaired, and reject a wrong object or a completed sync
  after committing the conflict. `geometry-*` distinguishes a one-pixel
  intersection from edge contact, tests last-setter replacement and
  the viewport coverage boundary, and checks that simultaneous mandatory
  faults can leave the identity open but not admit success.
- `orphan-skips` checks the number of verdicts as well as their values.
  The suite compares ordinary and coverage replay for each fixture and
  checks the first impossible observation on divergences. `--reference`
  also runs the native complete-path enumerator.

The suite checks verdicts over finite observation prefixes. Deferred obligations
and undisclosed compositor decisions can remain open at the end of a prefix.
