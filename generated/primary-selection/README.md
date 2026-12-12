# Primary-selection conformance (phase 4, session 4)

[Record](../../runs/phase4/primary-selection/s4/record.tsv) ·
[Replay](../../runs/phase4/primary-selection/s4/replay.tsv) ·
[Replay, width 1024](../../runs/phase4/primary-selection/s4/replay-w1024.tsv) ·
[Triage](../../divergences/primary-selection.md#phase-4-session-4-programs)

| Program | Target op | Outcome |
| --- | ---: | --- |
| [offer.receive.unadvertised](zwp_primary_selection_offer_v1.receive.unadvertised.wlfz) | 53 | gap-inconclusive `primarySelection.unadvertisedMime` (width 1024); the compositor forwards `send("image/png")` |
| [offer.receive.inactive](zwp_primary_selection_offer_v1.receive.inactive.wlfz) | 60 | inconclusive (frontier bound at widths up to 4096); the compositor ignores the request (no `send`, no error) |
| [source.cancelled.invalid](zwp_primary_selection_source_v1.cancelled.invalid.wlfz) | 60 | inconclusive (frontier bound at widths up to 4096); the compositor treats the cancelled source as NULL (cancels the current source, `selection(NULL)`) |

The virtual keyboard runs on a separate connection, and every request is
followed by a roundtrip. With batched requests, or with the virtual
device on the same connection, the checked connection hits the frontier
bound earlier.

### Remaining clauses

- `receive.inactive` and `cancelled.invalid` are written and recorded,
  but the frontier bound masks their verdict at the default width and at
  1024 and 4096 ([4096 replay](../../runs/phase4/primary-selection/s4/replay-w4096.tsv)).
  The cause, the replacement `set_selection` or the virtual keyboard's key
  events, was not isolated; an enter serial instead of a key press did
  not help. Both clauses are XML-open gaps, so the best possible outcome
  is gap-inconclusive.

## Named model gaps (phase 4, s4g)

Both programs clear the selection with a NULL source instead of
replacing it ([record](../../runs/phase4/primary-selection/s4g/record.tsv)).
At `--width 1024` both still end at the frontier bound
([replay](../../runs/phase4/primary-selection/s4g/replay.tsv)). At
`--width 8192` both name their gap at the target
([replay](../../runs/phase4/primary-selection/s4g/replay-w8192.tsv)).

| Program | Target op | Verdict (8192) | Compositor at the target |
| --- | ---: | --- | --- |
| [gap-cancelled-source](gap-cancelled-source.wlfz) | 55 | `primarySelection.cancelledSource` | `offer` on the cancelled source is ignored: no event, no error |
| [gap-inactive-and-unadvertised](gap-inactive-and-unadvertised.wlfz) | 55 | `primarySelection.inactiveAndUnadvertised` | `receive("image/png")` on the cleared offer is ignored: no `send`, no error |

The earlier `receive.inactive` and `cancelled.invalid` programs stopped
at the bound at 4096. Replayed from their s4 recordings at `--width 8192`,
they name `primarySelection.inactiveOffer` and
`primarySelection.cancelledSource` at op 60
([replay](../../runs/phase4/primary-selection/s4g/replay-s4-w8192.tsv)).
`cancelled.invalid` therefore also reaches `cancelledSource`, through
`set_selection` rather than `offer`.
