# Seat replay triage

The isolated native seat checker replayed 2,518 inputs in 66.85 seconds
with zero tool failures. It returned 2,405 consistent and 7,435
inconclusive connection prefixes, with zero divergent prefixes. The
selection includes the seat-matched corpora and all archived targeted
programs. Unmodeled extension requests and partial input recordings
limit the seat-only check. Eleven of 44 clause IDs have full evidence
within the supported prefixes. The same sweep before event tagging
had identical verdict totals.
[Replay and coverage rows](../runs/phase3-seat-worker/replay-events.tsv)

| Covered seat clause outcomes | Programs |
| --- | ---: |
| Seat binding effect | 266 |
| Pointer constructor initializes | 3 |
| Keyboard constructor initializes | 20 |
| Cursor request with unmatched enter serial | 1 |
| Pointer constructor reports missing capability | 166 |
| Keyboard constructor reports missing capability | 85 |
| Touch constructor reports missing capability | 90 |
| Seat capabilities observation | 1,117 |
| Seat name observed once | 1,109 |
| Seat name identifies global | 1,109 |
| Keyboard repeat info has nonnegative parameters | 130 |

The matched `wl_seat:0` results cover 283 distinct programs and 369
connection prefixes. One additional match has partial error attribution.
For example, the first `get_touch` in program 00126 receives
`wl_seat:0` at operation 7. The separate touch-drag probe's headless
touch-add control failed, and the subsequent constructor reports the
same capability error. These inputs provide missing-capability coverage;
the drag setup does not yield touch traffic.
[Corpus result](../runs/pilot/programs-all/00126/result.json)
· [Touch-drag archive](../runs/data-device-review/targeted/data-device/touch-drag/result.json)

## Findings

- **Gap, stale cursor serial and conflicting role.** At operation 140 in
  program 02032 the client sends `set_cursor(65535, layer_surface, …)`
  after the latest observed pointer enters with serial 14. The server
  eventually reports an error with a role-conflict diagnostic on
  `wl_surface#21`, code 0. The pointer role error and stale-serial
  ignore rules overlap. The recording shows one implementation choice
  and the Lean prefix proves the overlap independently. The standalone
  seat checker reaches an extension boundary before this exchange.
  [Program](../programs-all/02032.wlfz)
  · [Recording](../runs/pilot/programs-all/02032/repro.log)
  · [XML](../../../protocols/wayland/wayland.xml#L2155)
- **Gap, constructor following global removal.** The core tells the
  server to ignore requests on a removed global's surviving proxy.
  The seat constructor has a fresh ID argument, and the available
  text leaves the lifetime of that ID open in this case. There is a
  model coverage boundary for this constructor.
  [Gap details](../gaps/seat.md#constructor-after-a-seat-global-is-removed)
- **Corrected model bug, capability history.** An earlier rule treated
  an absent observed capability as never held. This made one legal
  explanation disappear. `olderCapabilityExplainsConstructor`
  checks the reachable absent-snapshot state, both request outcomes,
  and preservation of admitted history and current inactivity.
  [Proof](../model/Wayland/Proto/SeatInvariants.lean)
  · [XML](../../../protocols/wayland/wayland.xml#L2047)
- **Corrected model bug, seat name reuse.** The name-uniqueness action
  used every retained proxy as a witness of an active global name.
  Recorded `wl_registry.global_remove` now retires the identity
  while permitting old bindings to remain live.
  [XML](../../../protocols/wayland/wayland.xml#L2109)
