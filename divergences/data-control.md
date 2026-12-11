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
