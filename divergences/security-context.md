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
