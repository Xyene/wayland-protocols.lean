# Security context replay triage

The sound checker replayed 216 matching archived corpus inputs and 189
recorded targeted controls in 12.10 seconds on an XDG, Seat and
SecurityContext product, with zero tool failures.
The slice had 283 consistent, 767 inconclusive and 12 divergent
connection-prefix verdicts. The XDG and Seat baseline explains the same
12 divergences. Forty previously inconclusive prefixes became
consistent. The slice reached 13 of 17 clause IDs and confirmed zero
security-context deviations. [Replay](../runs/phase3-security-context-worker/replay-final.tsv) ·
[Comparison](../runs/phase3-security-context-worker/compare.txt) ·
[Proof audit](../runs/phase3-security-context-worker/proofs.log)

## Error and lifecycle controls

- The manager rejected an invalid listening descriptor with error 1 in
  `03562`. Archived clause coverage has four exact manager error-1
  matches. The replay keeps opaque descriptor contents distinct from a
  known invalid descriptor. [Program](../programs-all/03562.wlfz) ·
  [Recording](../runs/pilot/programs-all/03562/repro.log)
- The child received `already_used` on a setter after commit in
  `00782`. The slice confirms five exact matches. The smaller
  `00988` overlap repeats a field already set before commit, and ends
  with the same error. The XML leaves the priority with `already_set`
  open. [00782 recording](../runs/pilot/programs-all/00782/repro.log) ·
  [00988 recording](../runs/pilot/programs-all/00988/repro.log)
- Duplicate sandbox-engine, application and instance setters each
  produce their specified `already_set` error in retained explanations.
  There are eight exact matches. `00452` has the application control
  and `01289` the instance control. [00452 recording](../runs/pilot/programs-all/00452/repro.log) ·
  [01289 recording](../runs/pilot/programs-all/01289/repro.log)
- In `03604` c1 destroys the manager at operation 47, sends a setter to
  the previously committed child at 48 and receives the child's
  `already_used` at 49. The child remains the reporting object after
  manager retirement. [Recording](../runs/pilot/programs-all/03604/repro.log)

## Uncovered clauses

No retained archive reached `create_listener.nested`,
`commit.eventual_invalid_metadata`, `close_fd.stop_accepting` or
`creator_disconnect.keep_accepting`. The latter three depend on
hidden or environmental evidence. The two checked fault overlaps have
typed reachable controls. The first has direct archived evidence only
for the invalid-listening-descriptor branch and the second has a
confirmed combined case. [Gap and overlap analysis](../gaps/security-context.md) ·
[Machine-readable findings](security-context.json)

## Phase 4 controls

Ten local headless programs returned `compositor ok`. The combined checker
reported 14 consistent and one inconclusive connection prefix, with zero
divergences. The security-context clause count is 13/17. The isolated
instance-setter control adds a fully attributed child error 2. Each of the
three repeated-setter overlaps returned child error 1, as did a first setter
after commit. [Record summaries](../runs/phase4/security-context/record.tsv) ·
[Replay](../runs/phase4/security-context/replay.tsv) ·
[Proof audit](../runs/phase4/security-context/axioms.log)

- When the manager is destroyed at operation 4, the existing child still
  accepts its engine metadata and commit at operations 6–7. The completed
  barriers at 5 and 8 give full coverage for manager retirement and child
  registration. The separate contextual client completes a sync at operation
  10, followed by the child's destruction and the creator's sync at 11–12.
  This follows the manager XML's lifetime promise.
  [Program](../generated/security-context/control-manager-retired-before-commit.wlfz) ·
  [Recording](../runs/phase4/security-context/generated/security-context/control-manager-retired-before-commit/repro.log) ·
  [Manager destructor XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L48)
- The creator's registration and proxy teardown are synchronized at operation
  6. The creator disconnects at 7 and a new contextual client reads registry
  events at 8 and completes its sync at 9. This supplies recorded evidence for
  continued acceptance after creator disconnect. Replay checks each connection
  independently, so this cross-connection clause remains at zero in the
  checker report. [Program](../generated/security-context/wp_security_context_manager_v1.creator_disconnect.keep_accepting.wlfz) ·
  [Recording](../runs/phase4/security-context/generated/security-context/wp_security_context_manager_v1.creator_disconnect.keep_accepting/repro.log) ·
  [Lifetime XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L65)
- The manager is advertised to the ordinary connection and absent from the
  contextual client's registry after a completed sync. This is one of the XML's
  two prescribed nesting protections. The constructor-error branch stays open
  in clause coverage. [Program](../generated/security-context/wp_security_context_manager_v1.create_listener.nested.wlfz) ·
  [Recording](../runs/phase4/security-context/generated/security-context/wp_security_context_manager_v1.create_listener.nested/repro.log) ·
  [Nesting XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L34)
- The close-descriptor control recorded `wl_display:2` at operation 6 and
  the follow-up contextual connection was refused. The XML assumes a
  descriptor that can signal hangup and leaves this control's outcome open.
  The combined checker returns inconclusive at the display error. A
  controlled hangup on a registered descriptor needs an environment action
  absent from the runner. [Program](../generated/security-context/gap-close-descriptor-without-hangup.wlfz) ·
  [Recording](../runs/phase4/security-context/generated/security-context/gap-close-descriptor-without-hangup/repro.log) ·
  [Descriptor XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L63)
- The deferred-validation control receives a contextual connection after
  clean creator-side commit and proxy retirement. The runner provides no
  out-of-band metadata mismatch and the XML gives the optional error no
  delivery deadline. The typed mismatch control is checked in Lean.
  [Program](../generated/security-context/control-deferred-validation-proxy-retirement.wlfz) ·
  [Proof](../model/Wayland/Proto/SecurityContextInvariants.lean) ·
  [Commit XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L167)
