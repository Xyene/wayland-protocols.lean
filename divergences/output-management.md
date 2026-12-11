# Output management v4 archived triage

The scoped checker replayed 9 pilot and 379 extended corpus programs in
9.34 seconds with zero tool failures. The traces yielded 421 consistent,
1,297 inconclusive, and eight divergent connection prefixes. Those eight
prefixes concern two distinct deviations. Replay confirmed 33 of 38
clause IDs and matched the post-stop mandatory error with open identity.
There were no targeted lexical matches.
[Replay](../runs/phase3-output-management-worker/final-replay.tsv)
· [Raw event and error audit](../runs/phase3-output-management-worker/raw-events.tsv)

## Repeated configuration-head properties succeed

`zwlr_output_configuration_head_v1` says “It is a protocol error to set the
same property twice.” In `01728` the recorded client sends two identical
valid `set_adaptive_sync(1)` requests to one configuration head at
operations 25 and 26. Its configuration receives `succeeded` for the
test at operation 28. The first setting is valid, and no competing
mandatory fault applies to the repeated request. The same behavior is
recorded with four repeated valid settings in `00344`.
[XML](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L542)
· [01728 program](../programs-all/01728.wlfz)
· [01728 recording](../runs/pilot/programs-all/01728/result.json)
· [00344 recording](../runs/pilot/programs-all/00344/result.json)

The final combined replay identifies two more controls for the same rule.
`01021` sends the same custom mode to one configuration head at operations
18 and 19, and the same-connection sync at operation 23 completes. In
`01414`, both `set_transform(2)` requests at operations 30 and 31 target
one configuration head. Its sync at operation 35 completes. That
transform repeat is the first duplicate setter on the child, preceding
the later repeated scales. In each archive the configuration used an
advertised serial and each repeat used a valid value. The combined
checker rejects both prefixes at the stated sync. [01021 recording](../runs/pilot/programs-all/01021/result.json)
· [01414 recording](../runs/pilot/programs-all/01414/result.json)
· [First rejecting observation](../runs/phase3-final-divergence-changes.txt)

`01414` sends a third request for the same property with an undefined
adaptive-sync value. The recording then reports error 6. The first
repeat, at operation 54, independently satisfies the duplicate guard.
At operation 55 both guards would apply to a server that continued
processing the repeat. The XML leaves combined error identity open.
[Overlap proof](../model/Wayland/Proto/OutputManagementInvariants.lean)
· [01414 recording](../runs/pilot/programs-all/01414/result.json)

## A mode from another head is accepted

The `invalid_mode` enum names the case “mode doesn't belong to head.”
`04355` advertises distinct heads `HEADLESS-2` and `HEADLESS-1` and a
different mode object for each. At operation 37 the client sends the mode
advertised by `HEADLESS-2` on the enabled configuration child for
`HEADLESS-1`. That is the first mode setter on that child. A later sync
on the same connection, operation 45, confirms the request was processed
without a fatal error. `00582` independently repeats the exchange with
a later completed roundtrip. Each listed archive recreates the two heads
from its own recorded input.
[XML](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L549)
· [04355 program](../programs-all/04355.wlfz)
· [04355 recording](../runs/pilot/programs-all/04355/result.json)
· [00582 recording](../runs/pilot/programs-all/00582/result.json)

## Stale serial and competing errors

The archive `03048` creates an empty configuration using a serial with no
matching advertised output snapshot and receives `cancelled` when
submitting it. The XML does not specify whether the omission check applies
to a stale or unknown snapshot. In `01414` the compositor eventually
selects the adaptive-sync enum fault in the presence of a repeated
property. Both are specification gaps.
[Stale snapshot archive](../runs/pilot/programs-all/03048/result.json)
· [Gaps and pair audit](../gaps/output-management.md)

The duplicate-property and wrong-head-mode errors have no matched
coverage, and the bad adaptive-sync identity appears in a recording
whose earlier duplicate is already divergent. The `failed` response
never appears in the selected archives. A post-stop required error
matches without attribution.

## Generated controls

The headless recorder completed all 17 inputs with a successful compositor
summary. Combined replay returned nine consistent, three divergent, and five
inconclusive prefixes. The exact adaptive-sync enum error adds full evidence
for one clause, bringing output management to 34 of 38. The direct
post-stop request received `wl_display:0` with open mandated identity.
Validation of a configuration disabling the sole head returned
`succeeded`. Enabling adaptive sync also returned `succeeded`. The XML
permits all three test outcomes and the headless setup leaves `failed`
unobserved. [Replay](../runs/phase4/output-management/replay.tsv)
· [Recorded summaries](../runs/phase4/output-management/record.tsv)
· [Test outcomes](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L480)

The position-repeat control issues valid `set_position(0, 0)` twice on the
same configuration head. At operation 9 the connection completes the
roundtrip. The wrong-mode control sends the second advertised head's mode
as the first mode setter for the first head. It completes the roundtrip at
operation 12. The two controls isolate the already indexed `already_set`
and `invalid_mode` deviations. A separate overlap sets an eligible mode
before asking the same head to use a mode from the other head. It completes
the roundtrip at operation 13 despite both guards requiring a fatal error.
The other four overlap controls received the corresponding invalid-value
error. Their guards leave the choice of fatal identity open. [Repeated property](../generated/output-management/zwlr_output_configuration_head_v1.set.already_set.wlfz)
· [Wrong mode](../generated/output-management/zwlr_output_configuration_head_v1.set_mode.invalid_mode.wlfz)
· [Overlap](../generated/output-management/overlap-repeat-foreign-mode.wlfz)
· [XML](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L542)

The model had credited the released second head as definitely present even
after a later snapshot. In the new recording the environment unplugs the
second output after its client proxy is released. The manager delivers
`done(3)` at operation 13 and the new configuration of the remaining head
receives `succeeded` at operation 17. The release prose says, “This request
indicates that the client will no longer use this head object.” The fixed
model preserves completeness obligations for the already published snapshot
and for live heads, and marks a released head's presence at a later
publication as unknown. Replay reaches `outputManagement.releasedHeadPresence`
because it cannot relate the withdrawn registry global directly to that
released head. [Program](../generated/output-management/gap-release-before-head-removal.wlfz)
· [Recording](../runs/phase4/output-management/generated/output-management/gap-release-before-head-removal/repro.log)
· [Release XML](../../../protocols/wlroots/wlr-output-management-unstable-v1.xml#L341)
· [Completeness proofs](../model/Wayland/Proto/OutputManagementInvariants.lean)

The other inconclusive inputs use a finished head, a finished mode, a head
from a different manager binding, or a configuration head after the parent
has submitted. The expected-outcome checker checks the recorded setup with
synthetic target observations for the two isolated deviations, both possible
overlap errors, and the `failed` reply. All five expected observations have
composed witnesses. [Expected-outcome checker](../generated/output-management/check-model.py)
· [Model verification](../runs/phase4/output-management/model-verification.tsv)
· [Gap controls](../gaps/output-management.md)
