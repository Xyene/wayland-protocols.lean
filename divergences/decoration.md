# Decoration replay triage

Operations are zero-based. The verdicts below use the native frontier checker
with the XDG shell and decoration product. The sweep replayed 985 matching
corpus inputs and all 15 targeted recordings, with zero tool failures. Of the
targeted prefixes, 8 were consistent, 3 divergent and 4 inconclusive.
[Archived replay](../runs/phase3-decoration-worker/replay-final.tsv)

| Finding | Class | Recorded replay verdict |
| --- | --- | --- |
| `decoration/xdg-invalid-mode` | Deviation | `divergence` |
| `decoration/kde-invalid-mode` | Gap | `inconclusive` at `decoration.invalidKdeMode` |
| `decoration/error-object` | Deviation | `divergence` for duplicate construction, `consistent` for buffered version 1 and its version-2 control |
| `decoration/v1-early-attach` | Deviation | `divergence` |
| `decoration/v1-attach-error-precedence` | Gap | `divergence` establishes the missing required error. Its identity remains open |
| `decoration/constructor-precedence` | Gap | Reachable model witness for the joint fault. Archived controls cover the individual faults |
| `decoration/kde-duplicate` | Gap | `inconclusive` at `decoration.duplicateKdeDecoration` |
| `decoration/kde-retired-surface` | Gap | `inconclusive` at `decoration.kdeDeadSurface` |
| `decoration/xdg-repeated-mode` | Gap | `inconclusive` at the frontier bound |
| `decoration/xdg-kde-coexistence` | Gap | `consistent` for the visible protocol messages |

Four corpus divergences reach an error on the decoration manager with code
1 after decoration construction, matching the known wrong reporter.
The other 23 stop at core or shell error observations. Nineteen end in
`xdg_wm_base:4`, three in `wl_surface:2`, and one in `xdg_wm_base:0`.
Their decisive operations identify the scope of the decoration findings.
[Decisive prefixes](../runs/phase3-decoration-worker/triage-prefixes.jsonl)

### XDG mode validation

Mode 3 is outside the `zxdg_toplevel_decoration_v1.mode` enum, whose values
are 1 and 2. The version-2 probe sent `set_mode(3)` at op 8 and completed
both roundtrips at ops 9–10. The recording reports zero protocol errors
and zero skipped operations. The request says “If an invalid mode is
supplied by the client, the invalid_mode protocol error is raised by the
compositor.” A completed same-connection roundtrip establishes that the
fatal-error request was processed. [Program](../targeted/decoration/xdg-invalid-mode.wlfz) · [Recording](../runs/decoration/targeted/decoration/xdg-invalid-mode/repro.log) · [XDG decoration XML](../../../protocols/wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml#L127) · [Core sync XML](../../../protocols/wayland/wayland.xml#L37)

### KDE mode domain

The KDE decoration reported `mode(3)` during the roundtrip at op 8
after `request_mode(3)` at op 7. The enum calls 0, 1 and 2 the “Possible
values to use in request_mode and the event mode.” Both wire arguments
are plain uints and the prose says the server acknowledges a decoration
request with an event “with the same mode.” The XML leaves the
acknowledgement or rejection of an out-of-domain request unspecified.
The in-domain control receives the requested values 0, 1 and 2.
[Program](../targeted/decoration/kde-invalid-mode.wlfz) · [Recording](../runs/decoration/targeted/decoration/kde-invalid-mode/repro.log) · [Control recording](../runs/decoration/targeted/decoration/kde-modes/repro.log) · [KDE XML](../../../protocols/wlroots/server-decoration.xml#L65)

### XDG constructor error reporting

The version-2 duplicate constructor got error 1 on
`zxdg_decoration_manager_v1#5` at op 9 after the second constructor
at op 8. The version-1 constructor with a committed buffer got
error 0 on that manager interface at op 18 after the constructor
at op 17. The manager defines neither code. The decoration interface
defines `already_constructed` as 1 and `unconfigured_buffer` as 0.
Core `wl_display.error` requires the code to be defined by the reporting
object's interface. The decoration XML leaves the exact reporting
incarnation for constructor failure open. The model currently uses the
existing decoration for the duplicate and requires an error without a
specific identity for buffered version 1. That latter projection
explains the error without checking the reporter. Version 2 expressly
allows construction with a committed buffer and its control completes
both roundtrips with a decoration configure.
[Duplicate program](../targeted/decoration/xdg-duplicate.wlfz) · [Duplicate recording](../runs/decoration/targeted/decoration/xdg-duplicate/repro.log) · [Version-1 program](../targeted/decoration/xdg-buffered-v1.wlfz) · [Version-1 recording](../runs/decoration/targeted/decoration/xdg-buffered-v1/repro.log) · [Version-2 control](../runs/decoration/targeted/decoration/xdg-buffered-v2/repro.log) · [Core error XML](../../../protocols/wayland/wayland.xml#L71) · [Constructor XML](../../../protocols/wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml#L59) · [Error enum](../../../protocols/wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml#L99)

The final combined replay also rejects buffered constructor reports on the
manager in `01332` at operation 52 and `01336` at 55. The fourth-batch
checker could explain these errors using an earlier unattributed SHM pool
error. The final checker requires that earlier error's interface to agree
with the recording. [First rejecting observations](../runs/phase3-final-divergence-changes.txt)

### Version-1 preconfigure attachment

The decoration is created at op 10, and the client issues a non-null buffer
attach at op 11 before a configure from either interface. The next two
roundtrips complete without an error. The version-1 constructor description
requires attempts to “attach or manipulate a buffer prior to the first
xdg_toplevel_decoration.configure event” to be treated as errors. XDG shell
also requires a fatal error here. The composed model rejects this prefix
despite the ambiguity in which error identifies the combined violation.
The null-buffer control completes its roundtrips. The separate XDG orphan
control delivers the expected decoration error 2 when the toplevel is
destroyed first. [Program](../targeted/decoration/xdg-attach-v1.wlfz) ·
[Recording](../runs/decoration/targeted/decoration/xdg-attach-v1/repro.log) ·
[Null control](../runs/decoration/targeted/decoration/xdg-attach-null-v1/repro.log) ·
[Orphan control](../runs/decoration/targeted/decoration/xdg-orphan/repro.log) ·
[Cross-protocol analysis](../gaps/decoration.md)

### Clause coverage

Ten of the 18 XML-backed request clauses produced full evidence in this
slice. The uncovered error identities include invalid XDG mode, early
buffer and duplicate constructor. Their targeted recordings instead show
the specific deviations above. Named gap evidence includes the buffered
version-1 constructor. The model checks duplicate construction with a
committed buffer and the two independent KDE request-mode gaps on a
retired surface in reachable prefixes. [Proof audit](../runs/phase3-decoration-worker/invariants-build.log)
