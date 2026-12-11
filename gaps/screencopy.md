# Screencopy gaps

## Capture and copy lifetimes

Frame events require a live frame. Full and region capture create fresh frames that inherit the manager's version. Manager destruction keeps its frames live, and a frame destructor works during enumeration, an in-flight copy, or a terminal phase. Versions 1 and 2 use the SHM offer to close enumeration. Version 3 allows one offer per buffer type, then one `buffer_done`. The frame description also permits failure throughout the interval before `ready`. The model checks positive evidence from the delivered sequence and leaves a pending frame open when a recording ends.

Successful copies require one `flags` event, a valid presentation timestamp, and, for damage copies, one or more `damage` events. The clauses allow the flags and damage block in either order before `ready`. The XML puts both immediately before or followed by `ready` and gives no explicit ordering between them. One existing recording delivers flags, damage, and ready in sequence. Ordinary copies reject damage events. [Frame description and events](../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L84) · [Recording 00007](../runs/pilot/programs-all/00007/repro.log)

## Error overlap

`captureGuards_disjoint` separates whole-output and region creation. `copyEffects_disjoint` separates the ordinary and damage copy effects. Event effects receive distinct signals, and the offer and terminal phase guards reject repeat events. Rule dispatch handles the version check before considering a versioned method's semantic guards. [Model and proof audit](../model/Wayland/Proto/ScreencopyInvariants.lean)

`copyFaultOverlap_reachable` checks a reachable prefix with two SHM buffers next to a live version 3 frame. The compositor offers 1,280 × 800, sends `buffer_done`, and accepts the matching first copy. A second copy supplies the 10 × 10 buffer. The two error descriptions classify this as an already-used frame and as invalid buffer attributes. Their combination requires a fatal error and leaves its identity open. `copyFaultControls` checks the same prefix with the two faults isolated, giving code 1 for the first mismatched copy and code 0 for the repeat matching copy. There is an archived isolated invalid-dimension control and an archived repeated-copy control. A named overlap witness is checked in Lean. [Copy and error XML](../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L113) · [Controls](../runs/pilot/programs-all/01954/result.json) · [Repeat copy](../runs/pilot/programs-all/01307/result.json)

## Underspecified outcomes

- An invalid size or format may be read as a protocol error from the `invalid_buffer` entry or a failed copy from the copy description. The adapter enumerates the rejection and attempted-copy choices when evidence permits invalid attributes. A known invalid buffer cannot lead to a successful copy. [Copy and error XML](../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L113)
- The frame description says the client can copy after enumeration and should destroy the frame after failure. It supplies no outcome for copying too early or copying after an unused frame has failed. Those states have named gap clauses. [Frame description](../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L84)
- Region clipping uses logical output coordinates. The XML supplies no valid-domain clause for signed width and height or a rejection requirement for a negative extent. Program 00002 requests width −2,147,483,648 and records an SHM offer with width 2,147,483,648 and stride zero, followed by failure. The offer cannot be used literally as a `wl_shm_pool.create_buffer` dimension, whose wire type is signed. [Region XML](../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L57) · [Program](../programs-all/00002.wlfz) · [Recording](../runs/pilot/programs-all/00002/repro.log)

## Observation boundaries

The checker stores requested output, region, cursor flag, offered layouts, and damage-event count. A recorded SHM constructor supplies width, height, stride, and format. A shared buffer extent can rule out incompatible dimensions for other producers. An unknown buffer type, layout, or format remains open unless incompatible dimensions or an empty offer set already rule out success. The recorded protocol evidence does not establish image pixels, cursor composition, logical-to-buffer coordinate transforms, or the actual per-manager accumulated changed region. No matching archive delivers `linux_dmabuf`. [Adapter](../model/Wayland/Proto/ScreencopyReplay.lean) · [Event XML](../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L191)

## Positive region extending past the output edge

A headless output reports logical dimensions of 1280 × 800. At the
origin (1264, 784) a 32 × 32 region produces a 32 × 32 SHM offer and
a failed copy. A 16 × 16 region at the same origin produces a 16 × 16
offer and succeeds. The region request specifies clipping, and the
frame description permits failure before ready. The failed exchange
leaves the offered layout before failure and the exact pixel contents
of any clipped result open.
[Straddling control](../generated/screencopy/clip-positive-region.wlfz) ·
[Contained control](../generated/screencopy/region-within-output.wlfz) ·
[Recorded evidence](../divergences/screencopy.md#additional-headless-controls)
