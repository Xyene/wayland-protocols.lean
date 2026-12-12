# Security-context conformance (phase 4, session 4)

No programs were added in this session. Both assigned clauses depend on
inputs that the harness can't produce and that the replay adapter doesn't
model. `SecurityContext.lean` exposes them only through the
environmental hooks `signalHangup` and `lateFault`, which the comment there
says are not observed in replay.

### Remaining clauses

- `wp_security_context_manager_v1.close_fd.stop_accepting`: needs a
  hangup on `close_fd` after `commit`, then a refused connection on
  `listen_fd`. The harness's `h:pipe_r` close descriptor keeps its write
  end open for the whole program (in
  [control-deferred-validation-proxy-retirement](control-deferred-validation-proxy-retirement.wlfz)
  the sandboxed `connect c1 sec` is accepted after commit). `h:devnull`
  can't signal hangup (`security-context/close-descriptor-contract`), and
  no op closes a descriptor mid-program. The replay also has no hangup
  observation, so even a recorded refusal couldn't produce a `COVERED`
  row.
- `wp_security_context_v1.commit.eventual_invalid_metadata`: the error
  depends on the compositor checking metadata against out-of-band
  information. sway has no such validator in the headless runner, and the
  replay has no mismatch evidence (`lateFault` is environmental only), so
  no client session can reach the clause
  (`security-context/deferred-metadata-attribution`).

## Named gaps without programs

- `originEvidenceConflict`: evidence fallback: conflicting sandboxed/non-sandboxed evidence for the creating connection.

