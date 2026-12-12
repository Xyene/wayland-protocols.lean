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

## Generated controls

Four controls completed with `compositor ok` and the combined checker accepts
all eight connection prefixes. The virtual keyboard supplies a held press at
op 29. `set_selection` uses the observed serial at op 32 and the device
receives an offer at op 33. A separate focus control maps another client's
toplevel and observes keyboard leave at op 53 while the first offer remains
selected. The replacement control uses a new press and a fresh source. The
first source receives `cancelled` at op 44 and the second offer becomes
active. [Press control](../generated/primary-selection/zwp_primary_selection_device_v1.set_selection.press_witness.wlfz) · [Focus control](../generated/primary-selection/zwp_primary_selection_device_v1.selection.focus_lost.wlfz) · [Cancellation control](../generated/primary-selection/zwp_primary_selection_source_v1.cancelled.retire_contents.wlfz) · [Combined replay](../runs/phase4/primary-selection/replay.tsv)

The transfer control requests the advertised `text/plain` type and records
128 bytes sent and received. The keyboard-press serial is carried by
`set_selection` and the transfer uses the resulting offer. The wire format
leaves the receiving side's press association open. [Transfer control](../generated/primary-selection/gap-transfer-serial.wlfz) · [Transfer recording](../runs/phase4/primary-selection/gap-transfer-serial/result.json) · [XML receive signature](../../../protocols/wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml#L154)

Coverage rises from 17/23 to 20/23 XML-backed clauses. `receive.inactive`,
`receive.unadvertised` and `cancelled.invalid` concern open dispositions for
expired offers, unavailable MIME types and reuse of invalidated sources.
Their combined receive witness remains covered by the typed overlap proof.
There were no divergent verdicts or new findings in the successful lifecycle
controls. [Uncovered branch audit](../gaps/primary-selection.md#unusable-offers-and-cancelled-sources)

The composed generator verified the four targets and their c0 teardown
against the recorded prerequisite groups. Those groups supply keyboard
input and focus events from c1. The full checker independently accepts both
connections through their last syncs. [Generator inputs](../runs/phase4/primary-selection/generator-inputs.jsonl) · [Verified targets](../runs/phase4/primary-selection/generator-results.jsonl)

## Phase 4 session 4 programs

All three programs publish the client's own primary selection while a
virtual keyboard on a second connection holds a key on the client's
toplevel. Every request is followed by a roundtrip.
[Record](../runs/phase4/primary-selection/s4/record.tsv) ·
[Replay, width 1024](../runs/phase4/primary-selection/s4/replay-w1024.tsv)

- [Unadvertised receive](../generated/primary-selection/zwp_primary_selection_offer_v1.receive.unadvertised.wlfz)
  reproduces [Receive for an unadvertised type](#receive-for-an-unadvertised-type):
  `receive("image/png")` at op 53 on a `text/plain` offer is forwarded as
  `send("image/png")` to the source. The replay stops at the target with
  the gap `primarySelection.unadvertisedMime` (width 1024; the default
  width hits the frontier bound).
- **Gap.** [Receive on a replaced offer](../generated/primary-selection/zwp_primary_selection_offer_v1.receive.inactive.wlfz):
  after a second source replaces the first (the first is cancelled and a
  new offer arrives), `receive` on the old offer at op 60 produces no
  `send` and no error. The XML says, “The data_offer is valid until a new
  offer or NULL is received.” It defines no consequence.
- **Gap.** [Setting a cancelled source](../generated/primary-selection/zwp_primary_selection_source_v1.cancelled.invalid.wlfz):
  `set_selection` at op 60 with the source cancelled at op 58 cancels the
  current source and sends `selection(NULL)`, as for a NULL source. The
  XML only says, “This primary selection source is no longer valid.”

The last two replays end at the frontier bound at the default width and
at widths 1024 and 4096 ([4096 replay](../runs/phase4/primary-selection/s4/replay-w4096.tsv)),
so the target verdict is masked. The receive program's prefix is explained
through the replacement at op 58. The cancelled-source program's prefix
is explained through the events at op 61, but the target request gets no
row. The bound comes from the replacement `set_selection` or from the key
events of the virtual keyboard; the cause was not isolated. Taking the
serial from `wl_keyboard.enter` instead of a key press did not help.

## Named-gap programs (phase 4, s4g)

[gap-inactive-and-unadvertised](../generated/primary-selection/gap-inactive-and-unadvertised.wlfz)
adds evidence to the inactive-offer gap
(`primary-selection/inactive-offer-receive`). After a NULL clear,
`receive("image/png")` on the cleared offer at op 55 produces no `send`
and no error. The replay names `primarySelection.inactiveAndUnadvertised`
at `--width 8192`.
