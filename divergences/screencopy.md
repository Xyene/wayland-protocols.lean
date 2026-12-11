# Screencopy replay triage

The native Seat and Screencopy product replayed 245 matching archived programs, including both corpus directories. There are 311 consistent and 707 inconclusive connection prefixes, with zero divergences or replay failures. With Seat alone the same prefixes yield 266 consistent and 752 inconclusive verdicts. All 45 changes are inconclusive to consistent. The scoped replays took 8.54 seconds and 5.88 seconds respectively. The largest remaining inconclusive category is loss of the recorded stderr prefix, followed by requests outside the scoped model and the frontier width bound. [Replay](../runs/phase3-screencopy-worker/replay.tsv) · [Comparison](../runs/phase3-screencopy-worker/compare.tsv)

## Findings

| Classification | Evidence | Disposition |
| --- | --- | --- |
| Gap | In program 01954, distinct clients receive frame error 1 for mismatched SHM dimensions at ops 13 and 24. Program 00949 receives code 1 for an invalid format. | The `invalid_buffer` error is listed and the `copy` description also says a failed copy sends `failed`. The recorded fatal errors fit an allowed reading. |
| Gap | `copyFaultOverlap_reachable` constructs a successful copy followed by a copy of an incompatible second buffer. Program 01954 queues two mismatched copies on its second client. | Both error guards can be active. The program has no valid first copy to isolate the paired fault. Its first invalid copy can explain the code 1 at op 24. |
| Gap | In program 00002 frame 6 announces an SHM width of 2,147,483,648 and stride zero after a signed request width of −2,147,483,648, then sends `failed`. | The request description requires clipping but leaves the negative-size domain and disposition unspecified. A later failure is permitted. |
| Gap | In program 00007 frame 7 sends `flags(0)`, then one full-output `damage` rectangle, then `ready`. | Both effects precede `ready`. The XML leaves their relative ordering implicit. |
| Gap | Copy during enumeration or after failure of a frame never submitted for copy. | Both branches have named gaps. No recorded prefix in the scoped run exercised either branch. |

[01954](../runs/pilot/programs-all/01954/result.json) · [00949](../runs/pilot/programs-all/00949/result.json) · [00002](../runs/pilot/programs-all/00002/repro.log) · [00007](../runs/pilot/programs-all/00007/repro.log) · [XML and overlap audit](../gaps/screencopy.md) · [Machine-readable findings](screencopy.json)

## Clause coverage

The scoped check reached 14 of 18 clauses. The four uncovered clauses are manager destruction, DMA-BUF offer, copy before enumeration completes, and copy after failure of an unused frame. It fully attributed code 0 on three recorded prefixes and code 1 on three. Raw matched archives contain 18 instances of code 1, three instances of code 0, and no DMA-BUF offers. The scoped model reaches fewer errors because some earlier evidence is missing or an unrelated protocol or search boundary intervenes. The archived corpus includes SHM offers, buffer completion, ordinary and damage copy requests, flags, damage, ready, and failure. No compositor deviation is confirmed for screencopy. [Clause and error rows](../runs/phase3-screencopy-worker/replay.tsv)

## Additional headless controls

- **Model bug, missing evidence for release after successful capture.**
  Three SHM copy controls reach a successful `ready` followed by
  `wl_buffer.release`, and their Phase 3 prefixes stop at that release.
  The core XML says the event is “Sent when this wl_buffer is no
  longer used by the compositor.” The combined model now records
  the accepted copy's known SHM buffer and uses the validated
  successful frame event as completion evidence. All three controls
  replay through teardown.
  [Program](../generated/screencopy/capture-after-manager-release.wlfz) ·
  [Recording](../runs/phase4/screencopy/generated/screencopy/capture-after-manager-release/repro.log) ·
  [First stops](../runs/phase4/screencopy/first-phase3-stop.tsv) ·
  [Core XML](../../../protocols/wayland/wayland.xml#L553)
- **Gap, SHM offer for a positive region straddling an output.**
  A 32 × 32 request at 1264, 784 on a verified 1280 × 800 logical
  output advertises 32 × 32, then fails with an offer-matching
  buffer. A 16 × 16 request at the same origin advertises 16 × 16
  and succeeds. The XML says “The region will be clipped to the
  output's extents.” The frame description also permits failure at
  any point before `ready`. The first exchange exposes no
  successfully copied region and leaves the choice of offer before
  failure open.
  [Straddling program](../generated/screencopy/clip-positive-region.wlfz) ·
  [Recording](../runs/phase4/screencopy/generated/screencopy/clip-positive-region/repro.log) ·
  [Contained control](../generated/screencopy/region-within-output.wlfz) ·
  [XML](../../../protocols/wlroots/wlr-screencopy-unstable-v1.xml#L57)
