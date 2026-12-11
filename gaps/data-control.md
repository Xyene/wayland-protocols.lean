# ext-data-control and wlr-data-control

The model covers the four interfaces in both wire generations. Each child
retains its generation in the shared object table. A device additionally
retains its negotiated version and its seat's global identity after a seat
proxy is released. Both generations update the same `World.selection`
slots. The slot key is the seat and the selection kind. A successful
nonnull set consumes its source. Replacing or clearing a slot requests
cancellation on the old source's live interface, including sources from the
other selection protocols. Source destruction and observed cancellation
clear that source's ownership.

## Request and event interactions

| Clauses | Result |
| --- | --- |
| Unavailable primary request and device after finished | The receiver guards require opposite version predicates. `unavailableExcludesInactive` proves disjointness. |
| Unavailable primary request and ignored primary request | The ignore clause requires an available request. `unavailableExcludesUnsupported` proves disjointness. |
| Inactive or ignored request and any of publish, clear, or either used-source case | The latter clauses require an applied selection. `inactiveExcludesAppliedSelection` and `unsupportedExcludesAppliedSelection` exclude all such pairs. The latter follows the XML instruction to ignore a primary request when support is absent. |
| Clear and publish or either used-source case | Clear requires a null source. `clearAndPublishExclusive` and `nullAndUsedDisjoint` exclude the pairs. |
| Publish and either used-source case | Publish requires a fresh source. `activeSourceNeverFresh` and `freshAndUsedDisjoint` exclude reuse. |
| Used source with a named fault and used source before the enum | `reuseFaultsExclusive` proves that the enum version predicates are disjoint. |
| Clipboard and primary clauses | The kind predicates are mutually exclusive. They select different slots. `selectionFramesOtherSlots` and `selectionEventFramesOtherKind` prove the corresponding frames. |
| MIME advertisement, advertisement after clipboard publication, and advertisement after primary publication | `advertisementsExclusive` proves all three pairs disjoint. The effects after primary publication remain open. |
| Receive on an active advertised MIME, active unlisted MIME, and inactive offer | `receiveMimeBranchesExclusive`, `receiveBranchesExclusive`, and `unlistedMimeExcludesInactive` cover all three pairs. |
| Primary event version check and primary offer replacement | Both apply on an admitted event. The receiver check leaves the state intact and replacement updates the primary offer. |
| Other constructors, destructors, and event clauses | They dispatch on different typed messages or receivers. An introduced offer must belong to the device that assigns it. Replacement or a null event expires the preceding offer in the same kind. |

## Protocol and observation boundaries

- Both XML versions mention `set_selection` in the `invalid_offer` error
  and in the description of the request that adds a MIME type. A primary
  publication also consumes the source, but the text leaves open whether it
  closes MIME advertisement. The checker pauses at this request. In
  [00050](../programs-all/00050.wlfz) a wlr source is published to primary,
  gets cancelled, and receives an `offer` request before the only observed
  fatal error, `wl_display.invalid_object`, in a longer queue. The run does
  not isolate a late advertisement's disposition. [Recording](../runs/pilot/programs-all/00050/repro.log)
- Version 1 wlr XML mandates a fatal source reuse error without specifying its
  identity. The device in [01654](../programs-all/01654.wlfz) sends code 1,
  which is named starting at version 2. The scoped replay encounters a
  foreign output configuration request earlier in this program. [Recording](../runs/pilot/programs-all/01654/repro.log)
- Successful receive and send events establish the requested MIME and resource
  lifetimes. Descriptor I/O, contents, close order, and cross-connection
  identity are outside the recorded projection. Both XML descriptions are
  vague about receiving a type absent from the offer. The model allows this
  on an active offer and attributes it to a separate clause. [Triage](../divergences/data-control.md)
- An observed primary event establishes support. When it is unknown,
  request processing considers explicit apply and ignore branches. There is
  no lookahead. The current observation API reports an excluded ignore
  branch as a partial observation, so its reason can be the earliest reason
  displayed on a connection whose apply branch reaches a later boundary.
  Selection event callbacks on other connections are separate evidence.
- Device teardown and `finished` expire local offers while retaining their
  individually destroyable resources. `wl_registry.global_remove`
  contributes evidence of a seat going away and `wl_seat.release` releases
  only a proxy. The descriptions specify inert devices after seat
  destruction and give no deadline or error identity for races involving
  `finished`, `global_remove`, or requests to expired offers. The checker
  treats these as inconclusive.
- The initial clipboard selection and the initial primary selection when
  supported are specified at device binding. The observation contract
  checks delivered offers and their association with the device, but does
  not infer a missing initial event or precise delivery deadline from
  silence. External replacement of a selection can be reflected by
  cancellation and selection events without inferring a different client's
  source identity.

## Archived replay

The scoped replay searched 970 corpus programs that mention either wire
generation in 43.28 seconds. Across all connection records, including the
trace summaries represented as connection zero, it reported 1,039
consistent, 3,356 inconclusive, and zero divergent verdicts. Many prefixes
encountered another protocol, abbreviated trace evidence, or the search
bound. There were no execution failures. Both named fatal error branches
matched archived errors. After admitting unlisted MIME transfers, three
additional connection prefixes returned consistent. The exact generation
XML passed wire regeneration comparison. [Replay output](../runs/phase3-data-control-worker/replay-final.tsv)

The scoped corpus reached 22 of 31 clause IDs. It did not reach
`data_control.device.finished`, `data_control.device.selection.after_finished`,
`data_control.device.selection.used_source_before_enum`,
`data_control.device.set_primary_selection.unsupported`,
`data_control.device.set_primary_selection.version`, `data_control.offer.destroy`,
`data_control.offer.receive.inactive`, `data_control.source.destroy`, or
`data_control.source.offer.after_primary` with full evidence. A raw recorded
fatal error can establish the wlr version 1 gap even when replay has an
earlier unsupported request or the error's identity is open.

`DataControlInvariants.lean` contains 27 audited theorem outputs, all with
axioms from `propext`, `Classical.choice`, and `Quot.sound`. The receiver
frame uses `foreignReceiverFrame`. Product projection preserves private
data for peers. `sourceRetirementClearsOwnership`,
`selectionSetsOwner`, `selectionConsumesSource`,
`selectionCancelsReplacedSource`, and `acceptedOutputsHaveLiveRecipients`
check the core interaction. [Axiom audit](../runs/phase3-data-control-worker/proofs.log)
