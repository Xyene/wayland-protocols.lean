# Image copy capture replay triage

The Seat and image-copy slice replayed 786 matching archived programs in 26.09 seconds. The 128-width sweep had 832 consistent and 2,615 inconclusive connection prefixes. Forty-nine moved from inconclusive in the Seat baseline to consistent. The focused replay below resolves a width limit on the live-source options case. The sweep exercised 28 of 40 clause IDs. [Replay](../runs/phase3-image-copy-capture-worker/final-replay.tsv) · [Baseline](../runs/phase3-image-copy-capture-worker/final-baseline.tsv) · [Audit](../runs/phase3-image-copy-capture-worker/final-audit.log)

## Undefined session options are accepted

The first seven operations of `02089` create an output image source on live `HEADLESS-1` and pass `255` as `create_session.options` at c0 op 5. The op 6 roundtrip receives `buffer_size(1280, 800)`, `shm_format(1)` and `done` on the new session. This response precedes every other connection and environment command in the 29-operation program. `paint_cursors` is bit 0 and the only defined option. The XML says “If the options bitfield is invalid, the invalid_option protocol error is sent.” The 4,096-width output, seat and capture replay gives divergence for c0, and the slow reference enumerator agrees. The archived `03134` c0 prefix also takes the successful path with `255` before its later unplug operation. [XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L43) · [Program](../programs-all/02089.wlfz) · [Recording](../runs/pilot/programs-all/02089/repro.log) · [Bounded checker](../runs/phase3-image-copy-capture-worker/control-02089.tsv) · [Reference](../runs/phase3-image-copy-capture-worker/control-02089-reference.tsv)

## Output removal during construction

In `03134` c1, the op 30 roundtrip delivers `global_remove(55)` and three capture `stopped` events after an unplug control at op 23 and factory requests starting at op 25. Before the shared removal evidence was threaded into the capture rules, this connection yielded divergence. The focused replay now yields inconclusive at op 25 with `imageCopyCapture.removedOutputTiming`. This is the source-removal gap, with a distinct earlier live-source deviation on c0. [Program](../programs-all/03134.wlfz) · [Recording](../runs/pilot/programs-all/03134/repro.log) · [Focused replay](../runs/phase3-image-copy-capture-worker/control-03134.tsv) · [Gap audit](../gaps/image-copy-capture.md)

## Archived controls

| Control | Recorded behavior |
| --- | --- |
| [`01231`](../runs/pilot/programs-all/01231/repro.log) | A second `get_capture_session` raises `duplicate_session` on a cursor session. |
| [`01685`](../runs/pilot/programs-all/01685/repro.log) | `capture` without an attachment raises `no_buffer`. |
| [`04111`](../runs/pilot/programs-all/04111/repro.log) | A zero-width `damage_buffer` raises `invalid_buffer_damage`. |
| [`04187`](../runs/pilot/programs-all/04187/repro.log) | Allocating a frame before retiring the first raises `duplicate_frame`. |
| [`04333`](../runs/pilot/programs-all/04333/repro.log) | A second `capture` raises `already_captured`. |

The slice attributes successful allocation, damage accumulation, capture start and frame retirement, and it reaches all frame completion events. The protocol coverage audit lists the unexercised clauses and the separate controls for output removal and invalid options. [Gap and coverage audit](../gaps/image-copy-capture.md)

[Machine-readable findings](image-copy-capture.json)

## Phase 4 controls for source removal and frame lifetime

An output-removal control observed `global_remove(55)` at operation 7 and
only then sent the source constructor at operation 8 on the retained output
binding. A session constructed from the new source reported `stopped` at
operation 11. The model stops at the named removal-timing gap on the source
constructor. An independent control completed the session's initial constraint
batch before unplugging, observed `stopped` and `global_remove` on the next
dispatch, and then destroyed the session. This second control has a consistent
combined verdict. [Removal before factories](../generated/image-copy-capture/gap-output-removal-before-factory.wlfz) · [Removal after the batch](../generated/image-copy-capture/control-output-removal-after-batch.wlfz) · [First recording](../runs/phase4/image-copy-capture/gap-output-removal-before-factory/repro.log) · [Second recording](../runs/phase4/image-copy-capture/control-output-removal-after-batch/repro.log)

The client allocated a frame, then destroyed its session at operation 10
without sending `attach_buffer` or `capture`. At operation 11 the
compositor sent `failed(2)` on the existing frame. The client destroyed that
frame at operation 12 and completed its final roundtrip. The XML says
“This request doesn't affect ext_image_copy_capture_frame_v1 objects created
by this object.” The `failed` event describes the outcome of an attempted
copy. The `stopped` failure reason describes session unavailability. The
resource survival agrees with the destructor rule. Scope remains open on
whether the server may send a terminal notification to an existing editable
frame before any copy attempt. Both the combined and focused checkers stop
at the failure event because the model requires an attempted capture.
[Program](../generated/image-copy-capture/control-session-keeps-live-frame.wlfz) · [Recording](../runs/phase4/image-copy-capture/control-session-keeps-live-frame/repro.log) · [Combined replay](../runs/phase4/image-copy-capture/control-session-keeps-live-frame/replay.tsv) · [Session XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L191) · [Failure XML](../../../protocols/wayland-protocols/staging/ext-image-copy-capture/ext-image-copy-capture-v1.xml#L355)
