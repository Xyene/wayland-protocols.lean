# Primary selection v1 replay triage

The archive-only replay used the combined model and checked 507 matching
programs (8 pilot, 499 extended). It yielded 601 consistent and 1,664
inconclusive connection prefixes, zero divergent prefixes and zero tool
failures in 43.25 seconds. Forty-four programs reached primary-selection clauses. The
replay reached 17 of 23 clauses. The uncovered clauses were the witnessed
press, offer expiry on keyboard leave, inactive and unadvertised receive,
source cancellation, and use of a cancelled source. The
XML has no primary-selection-specific error enum. Invalid receiver or
constructor arguments use shared core errors and had no confirmed
primary-selection witness. [Coverage replay](../runs/phase3-primary-selection-worker/replay-integrated-rebuilt.tsv) · [Clause audit](../gaps/primary-selection.md)

## Serial for transfer admission

00738 uses the serial from the sender's `wl_keyboard.enter` to set the
primary selection. The other client receives a fresh offer and both MIME
announcements before selection and makes two `receive("text/plain", fd)`
requests. The recorded sender then receives two `source.send` events
for that type. Both connections have consistent explanations. The XML
describes a recent press serial for requesting data. The receive
request carries a MIME type and FD, and the set-selection argument
cites the event that triggered the request. This is a protocol gap. [00738 program](../programs-all/00738.wlfz#L62) · [00738 recording](../runs/pilot/programs-all/00738/repro.log) · [Serial description](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L52)

## Receive for an unadvertised type

03578 requests `app_id` on an offer which announced `text/plain` and
`UTF8_STRING`. Three earlier text transfers were recorded. There is no
`source.send("app_id", …)` before the recipient's terminal error. A
short raw receive shares the interval before the confirming roundtrip;
the receiver replay reaches the frontier width bound. The XML describes
MIME advertisement and transfer without specifying the server's response
to an unavailable MIME type. This is a protocol gap, with the receiver's
disposition underdetermined by the recording. [03578 program](../programs-all/03578.wlfz#L68) · [03578 recording](../runs/pilot/programs-all/03578/repro.log) · [Receive description](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L154)

The triage found two protocol gaps, zero model bugs and zero confirmed
compositor deviations. [Findings](primary-selection.json)
