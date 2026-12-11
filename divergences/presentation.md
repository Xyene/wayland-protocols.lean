# Presentation time replay triage

The native XDG and presentation slice replayed 266 matching corpus inputs
in 7.08 s with zero tool failures. It returned 229 consistent, 820
inconclusive and four divergent connection prefixes. The five targeted
presentation recordings each returned one consistent prefix. All 14
presentation clause IDs have positive coverage in that combined set.
Invalid event arguments and version-3 behavior have no execution evidence.
The 52-job scoped build and 12 audited theorem outputs passed with only
standard Lean axioms. The generated wire module matches the workspace XML.

The four divergent prefixes, on c1 in corpus inputs 00534, 00700, 02025
and 02046, end in the recorded XDG error `xdg_wm_base:4` for a wrong
configure serial. These prefixes belong to the XDG triage. The corpus also
contains positive controls. Input 01833 at op 47 supplies identical
presentation tuples for two feedback objects on the same submission.
Input 04124 at op 41 supplies a `sync_output` followed by `presented`.
[Corpus replay](../runs/phase3-presentation-worker/corpus-final.tsv) · [Targeted replay](../runs/phase3-presentation-worker/targeted-final.tsv) · [Axiom audit](../runs/phase3-presentation-worker/final-build.log) · [Paired result](../runs/pilot/programs-all/01833/repro.log) · [Output binding](../runs/pilot/programs-all/04124/repro.log)

## Findings

| Finding | Class | Recorded behavior |
| --- | --- | --- |
| `presentation/commit-association` | Gap | Feedback requested between two commits produced no event distinguishing which commit it belonged to. |
| `presentation/discard-before-submission` | Gap | Destroying a surface before its first commit delivered a terminal `discarded` event on pending feedback. |
| `presentation/feedback-progress` | Gap | Both feedback objects remained pending through the available same-submission trace after a processed surface commit. |

See the quoted clauses, observed operations, and evidence in the gap report.
The recorded evidence supports three interpretation gaps.
[Presentation gaps](../gaps/presentation.md)
