# Transient seat v1 replay triage

The scoped sound replay composed Seat and TransientSeat and visited all 543 matching recordings from `programs/` and `programs-all/` in 16.25 s with zero tool failures. No targeted program matched. Connection results were 566 consistent, 1,780 inconclusive and zero divergent. The largest incompleteness category was 1,450 truncated stderr prefixes. Unrelated protocols were outside this slice. [Replay](../runs/phase3-transient-seat-worker/replay-final.tsv)

Twenty axiom audits passed with subsets of `propext`, `Classical.choice` and `Quot.sound`. The distinct owner theorem requires no axioms. Both negotiated interfaces come from generated wire declarations. [Proof audit](../runs/phase3-transient-seat-worker/proof-build.log)

## Clause coverage

| Clause | Programs |
| --- | ---: |
| `ext_transient_seat_manager_v1.bind.manager` | 96 |
| `ext_transient_seat_manager_v1.create.allowed` | 101 |
| `ext_transient_seat_manager_v1.create.denied` | 0 |
| `ext_transient_seat_manager_v1.destroy.frame_handles` | 0 |
| `ext_transient_seat_v1.ready.advertised_seat` | 101 |
| `ext_transient_seat_v1.denied.once` | 0 |
| `ext_transient_seat_v1.destroy.remove_seat` | 14 |
| `wl_registry.global.transient_seat_advertisement` | 295 |
| `wl_registry.global_remove.transient_seat_inert` | 34 |
| `wl_registry.global_remove.transient_seat_advertisement` | 49 |

Seven of ten clause IDs were reached. The normalized trace scan has 473 ready notices with their registry advertisements already delivered, including streams cut off by model scope. The 34 programs with retained inert-removal witnesses admit schedules where a handle was still live. All 99 corresponding normalized same-connection removal notifications follow a sent destructor, leaving the early-removal cause unresolved. Manager destruction appears 20 times as a sent request in intervals without a retained coverage witness in this slice. [Normalized observations](../runs/phase3-transient-seat-worker/claims.txt)

## Findings

- **Protocol gap `transient-seat/authorization-policy`.** The XML leaves the privilege predicate to the compositor. [02942](../programs-all/02942.wlfz) receives the approved branch, with `global(56, "wl_seat", 9)` followed by `ready(56)` at operation 15. No denial reached a recording. [Trace](../runs/pilot/programs-all/02942/repro.log)
- **Protocol gap `transient-seat/early-removal-policy`.** The XML permits a seat to go away while its handle is still live and leaves trigger and timing open. [03089](../programs-all/03089.wlfz) observes removal after the normal explicit destroy and supplies the comparison case. [Trace](../runs/pilot/programs-all/03089/repro.log)
- **Corrected model bug `transient-seat/refuted-schedule-masks-prefix`.** The initial adapter treated a contradictory timing or authorization alternative as unknown. On [03089](../programs-all/03089.wlfz) it reported `readyNeedsNewAdvertisement` at operation 6 despite a complete explanation of that advertisement and notice. The final adapter refutes an existing-name or wrong-phase hypothesis without recording evidence loss. The same trace now checks the early grant and stops at an unrelated unsupported tablet request at operation 12. This correction removed 79 misleading reasons and preserved all 2,346 verdict classes. [Initial replay](../runs/phase3-transient-seat-worker/replay.tsv), [final replay](../runs/phase3-transient-seat-worker/replay-final.tsv)

Zero confirmed compositor deviations. See the [gap audit](../gaps/transient-seat.md) and [machine-readable findings](transient-seat.json).
