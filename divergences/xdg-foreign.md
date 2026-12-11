# XDG foreign replay triage

The isolated XDG Shell and XDG foreign replay processed 919 archived
programs in 21.85 seconds with zero tool failures. It produced 928
consistent, 2,966 inconclusive and 14 divergent connection prefixes.
All 14 divergences localize to separately scoped `xdg_wm_base` error
records. Fourteen of 30 XDG foreign clause IDs have full recorded
evidence. [Replay](../runs/phase3-xdg-foreign-worker/replay.tsv) · [Divergence localization](../runs/phase3-xdg-foreign-worker/localized.tsv) · [Axiom audit](../runs/phase3-xdg-foreign-worker/validation.log)

## Undefined v1 error code

Program 02990 executes 13 operations before its connection terminates.
It constructs a bare `wl_surface` and requests v1 export at operation
10. The roundtrip at operation 12 reports `4294967295` on
`zxdg_exporter_v1#4`, with the message “surface must be an xdg_toplevel.”
The v1 interface defines no error enum. The core contract says the code
is defined by the reporting object’s interface, and its global error
enumeration does not include this value. The replay remains
inconclusive at the open v1 response. The error identity in the archived
record establishes the core deviation independently. The archive also
records the same undefined value on v1 importer references in programs
01171 and 02243. [Small corpus program](../programs-all/02990.wlfz) · [Recording](../runs/pilot/programs-all/02990/repro.log) · [Core error XML](../../../protocols/wayland/wayland.xml#L71)

## Recorded controls and interpretation gaps

- V2 export of an XDG base before its role constructor raises
  `zxdg_exporter_v2.invalid_surface`, code 0. A v2 parent request with
  an invalid child also raises the declared code 0 on the imported
  reference. [Export control](../runs/pilot/programs-all/01276/repro.log) · [Parent control](../runs/pilot/programs-all/01333/repro.log)
- V2 re-export after retiring the toplevel resource raises the same
  export error. This leaves the meaning of the permanent role in the
  phrase “xdg_toplevel equivalent” open. [Recording](../runs/pilot/programs-all/01544/repro.log) · [XML](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml#L80)
- An already invalidated reference accepts a later parent request
  through a same-client roundtrip. The XML explains invalidation and
  leaves the later request disposition open. [Recording](../runs/pilot/programs/0018/repro.log) · [XML](../../../protocols/wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml#L190)

The [gap and overlap audit](../gaps/xdg-foreign.md) covers the two
reachable combinations of parent faults and the cycle reporting
boundary.
