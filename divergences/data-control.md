# ext-data-control and wlr-data-control

The archived runs establish two protocol gaps. They provide no confirmed
compositor deviation.

## Version 1 source reuse has no named error code

In [programs-all/01654.wlfz](../programs-all/01654.wlfz), a version 1 wlr
device sets the clipboard to source 14 twice at normalized operations 29 and
30. A roundtrip delivers new clipboard offers from the first set and a fatal
device error with code 1. The request says “Attempting to use a previously
used source is a protocol error.” The XML declares the device error enum at
version 2. The checker requires a fatal error and leaves its identity open at
version 1. The archive shows code 1 as the compositor's choice.

[Recording](../runs/pilot/programs-all/01654/repro.log) · [Summary](../runs/pilot/programs-all/01654/summary.txt) · [XML](../../../protocols/wlroots/wlr-data-control-unstable-v1.xml)

## Receive forwards MIME types absent from the offer

In [programs-all/01661.wlfz](../programs-all/01661.wlfz), the active wlr
primary offer advertises `str0013`. The two requests for `text/plain`
produce two `send("text/plain", fd)` events on the source. In
[programs-all/01760.wlfz](../programs-all/01760.wlfz), an ext offer advertises
`text/plain;charset=utf-8` and a request for `text/plain` produces
`send("text/plain", fd)`. Both have a completed roundtrip after the transfers.
Both XML descriptions say the client “indicates the MIME type it wants to
receive.” Neither specifies the server's handling of an unlisted type. The
first checker pass made the wlr occurrence inconclusive at the receive
request. The current clauses admit forwarding on an active offer and track
that branch separately. The recordings establish event delivery and the MIME
string. The transfer contents and descriptor lifetimes remain opaque.

[wlr recording](../runs/pilot/programs-all/01661/repro.log) · [ext recording](../runs/pilot/programs-all/01760/repro.log) · [wlr XML](../../../protocols/wlroots/wlr-data-control-unstable-v1.xml) · [ext XML](../../../protocols/wayland-protocols/staging/ext-data-control/ext-data-control-v1.xml)

## Matched error branches

[Program 00968](../programs-all/00968.wlfz) records the wlr version 2
`used_source` error on reuse across selection kinds and the ext
`invalid_offer` error on a source that has published the clipboard. These
are conforming fatal responses. Its separate connections distinguish the
source and device error despite their equal numeric error codes.
[Summary](../runs/pilot/programs-all/00968/summary.txt)

## Targeted conformance probes

The runner completed 12 programs with `compositor ok`. Seven connections
replayed consistently and five reached an inconclusive boundary. Coverage
increased from 22 to 25 of 31 clause IDs. Both wire families delivered
`finished` at operation 10 before advertising removal of the transient seat
global in the same roundtrip. The clipboard-clear controls received the
replacement selection and destroyed the old offer and source.
[Record statuses](../runs/phase4/data-control/record.tsv) · [Replay](../runs/phase4/data-control/replay.tsv) · [Ext notification](../generated/data-control/data_control.device.finished.wlfz) · [Wlr notification](../generated/data-control/control-wlr-device-finished.wlfz) · [Offer destructor](../generated/data-control/data_control.offer.destroy.wlfz) · [Source destructor](../generated/data-control/data_control.source.destroy.wlfz)

| Clause or gap | Recorded behavior and checker result |
| --- | --- |
| `data_control.device.selection.after_finished` | The ext device received `finished` and the registry reported seat removal. A later null clipboard set completed through sync without a selection event or error. The checker stopped at `dataControl.requestAfterFinished`. [Program](../generated/data-control/data_control.device.selection.after_finished.wlfz) |
| `data_control.device.selection.used_source_before_enum` | The first v1 wlr clipboard set was confirmed. The repeated source raised device code 1. The checker matched a mandatory fatal error with open identity because the XML declares that enum from version 2. [Program](../generated/data-control/data_control.device.selection.used_source_before_enum.wlfz) |
| `data_control.device.set_primary_selection.unsupported` | Available v2 wlr and ext devices both advertised primary selection. The headless evidence supplies no primary-disabled device on which to exercise the ignore branch. [Wlr notification recording](../runs/phase4/data-control/generated/data-control/control-wlr-device-finished/repro.log) |
| `data_control.device.set_primary_selection.version` | A wire request for the v2-only opcode on a wlr v1 device raised `wl_display:1` and named the unsupported version. Phase 3 replay stops at the raw request boundary. [Program](../generated/data-control/data_control.device.set_primary_selection.version.wlfz) |
| `data_control.offer.receive.inactive` | An expired ext offer remained allocated through a null clipboard selection. The receive request completed through sync without `send` or error. The default search reached the frontier width limit. The reference enumerator and a focused replay with width 4,096 both reached `dataControl.inactiveOffer` at operation 12. [Program](../generated/data-control/data_control.offer.receive.inactive.wlfz) · [Reference replay](../runs/phase4/data-control/inactive-reference.tsv) · [Wider focused replay](../runs/phase4/data-control/inactive-focused-wide.tsv) |
| `data_control.source.offer.after_primary` | Both wire generations raised source code 1 at the first MIME advertisement after primary publication. The XML names clipboard publication in its source-offer description. The checker stopped at the unspecified primary branch. [Ext program](../generated/data-control/data_control.source.offer.after_primary.wlfz) · [Wlr program](../generated/data-control/gap-late-primary-offer-wlr.wlfz) |
| Unlisted MIME forwarding | Both active clipboard offers advertised `text/plain`. Requesting `application/unknown` delivered `send` with exactly that string to the source. Both checked consistently. [Ext program](../generated/data-control/gap-unlisted-mime-ext.wlfz) · [Wlr program](../generated/data-control/gap-unlisted-mime-wlr.wlfz) |

The `DataControlInvariants` build passed 19 jobs with standard Lean axioms.
Its overlap audit excludes the competing modeled request guards. The
primary event's version check and offer replacement remain compatible.
[Proof build and axiom audit](../runs/phase4/data-control/build.log) · [Guard audit](../gaps/data-control.md)
