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

## Phase 4 replay

All five controls returned `compositor ok` and six consistent connection
verdicts after the decoder fix below. The mapped controls reached presentation feedback,
including two matching `presented` tuples delivered after manager retirement.
The separate-connection destruction control received `discarded` with and
without a commit. The paired-destruction control received `discarded` twice
for one submission. Full clause coverage remains 14 of 14. [Gap observations](../gaps/presentation.md#phase-4-headless-controls) · [Record summary](../runs/phase4/presentation/record.tsv) · [Replay](../runs/phase4/presentation/replay.tsv)

### Feedback incarnation reuse

The previous normalizer lost attribution for the second `discarded` in the
same-connection destruction control. The two terminal events reuse wire
ID 6 at ops 6 and 11. The second `feedback` request has a fresh normalized
incarnation, but the normalizer finds a retired same-interface candidate on
that wire ID and marked the second delivery `unmatched event source`. The
checker returned inconclusive. The protocol describes the lifetime as
“Once a presentation_feedback object has delivered a 'presented' or
'discarded' event it is automatically destroyed.” The two valid retirements
are a normalization finding. [Program](../generated/presentation/feedback-incarnation-reuse.wlfz) · [Recording](../runs/phase4/presentation/generated/presentation/feedback-incarnation-reuse/repro.log) · [Previous replay](../runs/phase4/presentation/replay-before-decoder-fix.tsv) · [XML](../../../protocols/wayland-protocols/stable/presentation-time/presentation-time.xml#L137)

Event-source resolution now tracks retirement by a terminal event. When a
later delivery reuses an old wire ID and one newer live candidate remains,
the event anchors the newer incarnation. The replay attributes the two
`discarded` events to distinct objects and credits both retirements. Eight
decoder tests passed, including the sequential feedback regression.
[Decoder](../replay-work/decode.py) · [Decoder tests](../replay-work/fixtures/test_decode.py) · [Fixed replay](../runs/phase4/presentation/replay.tsv)
