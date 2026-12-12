# Data-control conformance

## Named gaps without programs

The model reaches none of these five names for any client session.

- `dataControl.sourceClauseOverlap`: `advertiseClause` needs `used = none`,
  `invalidOfferClause` needs `used = some .clipboard` and
  `latePrimaryOfferClause` needs `used = some .primary`. The guards are
  pairwise disjoint (`advertisementsExclusive` in
  `DataControlInvariants.lean`). Unreachable overlap.
- `dataControl.receiveClauseOverlap`: the three receive guards
  (active ∧ listed, active ∧ unlisted, inactive) partition every
  request. No overlap and no empty match is possible
  (`receiveBranchesExclusive`, `receiveMimeBranchesExclusive`,
  `unlistedMimeExcludesInactive`). Unreachable.
- `dataControl.selectionClauseOverlap`: unsupported-primary, use,
  clear, used-source and early-used-source split on primary support,
  the null source, `used` and the device version. They are pairwise
  disjoint (`clearAndPublishExclusive`, `freshAndUsedDisjoint`,
  `nullAndUsedDisjoint`, `reuseFaultsExclusive`,
  `unsupportedExcludesAppliedSelection`). Unreachable overlap.
- `dataControl.offerOnInvalidSource` and
  `dataControl.selectionSourceUnproven`: both need a live source with
  `used = none` and `cancelled = true`. `cancelledClause` accepts a
  `cancelled` event only for a used source, and nothing else sets
  `cancelled`. The XML matches this: cancellation means the source "has
  been replaced by another data source". The empty-match fallbacks
  cannot fire. `DataControlInvariants.lean` states this as
  `CancelledSourcesUsed` (every cancelled source has `used = some _`) and
  proves that each writer of `sources` keeps it (create, offer,
  selection, `cancelled`, retirement through `putSource`). Under it,
  `advertisementsTotal` shows one offer clause always applies, and
  `unusedSourceNotCancelled` rules out the source the selection
  fallback needs.
