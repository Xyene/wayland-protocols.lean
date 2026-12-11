# Pointer gestures replay triage

The isolated Seat, XDG shell and pointer-gestures product replayed all 414
archived corpus programs mentioning this family, with 545 consistent, 1,184
inconclusive and two divergent connection prefixes. The divergences in
`00992` and `02795` concern wrong configure serial errors on `xdg_wm_base`,
already indexed in XDG shell. No pointer gesture deviation was established.
[Replay](../runs/phase3-pointer-gestures-worker/replay-final.tsv) · [00992 log](../runs/pilot/programs-all/00992/repro.log) · [02795 log](../runs/pilot/programs-all/02795/repro.log) · [XDG triage](xdg-shell.md)

The 16 XML-backed clauses have two fully exercised IDs. A manager bind
appears in eight distinct covered programs. The pinch constructor is
corroborated by the roundtrip at operation 104 in `04196`, after bind at
102 and constructor at 103. The following synthetic control operations,
including pinch begin and update at 106 and 107, failed. A check of all
4,357 archived corpus logs found zero swipe, pinch or hold event deliveries.
The remaining clauses, including all event cases and the manager-release
and version branches, lack coverage evidence in this sweep.
[Program](../programs-all/04196.wlfz) · [Recording](../runs/pilot/programs-all/04196/repro.log)

Two specification gaps concern identity and ordering across subscriptions,
and delivery after release of the underlying pointer. They have
machine-readable entries and independent model or XML justification.
[Gap analysis](../gaps/pointer-gestures.md)
