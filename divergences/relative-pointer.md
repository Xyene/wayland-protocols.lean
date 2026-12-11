# Relative-pointer replay triage

The recorded registry advertises `zwp_relative_pointer_manager_v1`
version 1. A native checker composing seat and relative pointer replayed
all 260 matching archived corpus programs. It found 308 consistent and
749 inconclusive connection prefixes, zero divergent prefixes and zero
tool failures. One of five relative-pointer clauses has full processing
evidence. Thirteen confirmed manager binds came from nine distinct
programs. The manager destructor, child constructor and destructor, and
motion clause had no full evidence. The archive includes no targeted
relative-pointer inputs. [Registry](../runs/phase3-registry.tsv) · [Coverage replay](../runs/phase3-relative-pointer-worker/replay-final.tsv)

## Constructor prerequisites

The normalizer found two sent `get_relative_pointer` requests. In
`01884`, the core `get_pointer` request at operation 7 precedes the
relative constructor at operation 8. The native slice reaches
an unsupported text-input request earlier in the same prefix. In
`02928`, operations 4 and 5 perform the same two sends. Both recordings
report `wl_seat.missing_capability` for the earlier pointer constructor.
The core XML states, “It is a protocol violation to issue this request
on a seat that has never had the pointer capability.” The relative
constructor requires a `wl_pointer`. The recorded fatal error leaves
no confirmed relative child creation in either program. [01884 program](../programs-all/01884.wlfz) · [01884 recording](../runs/pilot/programs-all/01884/repro.log) · [02928 program](../programs-all/02928.wlfz) · [02928 recording](../runs/pilot/programs-all/02928/repro.log) · [Core XML](../../../protocols/wayland/wayland.xml#L2061)

## Findings

Zero compositor deviations and zero model bugs were found. The
source-pointer retirement interpretation is an XML gap with no
archived observation that resolves it. [Gap](../gaps/relative-pointer.md#source-pointer-retirement)
