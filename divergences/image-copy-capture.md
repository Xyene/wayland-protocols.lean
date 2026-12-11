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
