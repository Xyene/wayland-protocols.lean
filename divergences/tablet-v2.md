# Tablet v2 replay triage

The tablet-only checker replayed 569 tablet-related corpus programs and
eight targeted archival programs. Across their connection streams it
reported 563 consistent and 1,989 inconclusive prefixes, with zero
divergences and zero tool failures. The inconclusive streams most often
lost a stderr prefix or reached a request outside this standalone projection.
The targeted smoke controls cover manager and seat resource lifecycle.
[Replay table](../runs/phase3-tablet-worker/replay.tsv) · [Proof audit](../runs/phase3-tablet-worker/invariants-build.log)

| Confirmed clause | Distinct programs |
| --- | ---: |
| `zwp_tablet_manager_v2.bind` | 11 |
| `zwp_tablet_manager_v2.get_tablet_seat.create` | 7 |
| `zwp_tablet_manager_v2.destroy.retire` | 4 |
| `zwp_tablet_seat_v2.destroy.retire` | 4 |

These are four of 25 request and shared-surface clause IDs. Through
`get_tablet_seat`, the controls exercise creating a child and using it
after destroying the manager or releasing the core seat binding. The
v1 global was advertised. The version 2 bus-type and dial events are in
the generated wire declarations and version-checked in the adapter.
[Manager control](../runs/tablet-v2/current/targeted/tablet-v2/bind-teardown/repro.log) · [Core-seat control](../runs/tablet-v2/current/targeted/tablet-v2/core-seat-release/repro.log) · [Wire metadata](../model/Wayland/Wire/TabletV2.lean)

The 4,357 corpus archives and eight targeted archives supplied zero
`tablet_added`, `tool_added` or `pad_added` deliveries in captured stderr.
The cursor reuse and stale-serial probes skipped the event-derived
requests. The pad frame probe skipped its unresolved device operations,
and the input control logged two failed tablet operations. Those runs
establish an evidence boundary for the device, tool, pad, group and axis
clauses, including the tool role error.
[Cursor reuse result](../runs/tablet-v2/current/targeted/tablet-v2/cursor-per-tool/result.json) · [Stale serial result](../runs/tablet-v2/current/targeted/tablet-v2/cursor-stale/result.json) · [Pad result](../runs/tablet-v2/current/targeted/tablet-v2/pad-frames/result.json) · [Input control result](../runs/tablet-v2/current/targeted/tablet-v2/headless-input-control/result.json)

The JSON catalog records four protocol gaps. Cursor role activation,
serial ordering, and cursor sharing have checked model witnesses. The
version 2 cleanup question follows from the XML's removal list. There
are zero attributed compositor deviations in the available recordings.
[Gap and overlap details](../gaps/tablet-v2.md) · [Finding catalog](tablet-v2.json)

## Targeted conformance probes

Nine probes completed with `compositor ok`. The Phase 3 checker found a
consistent prefix on every client. The runner reported failed tablet and
pad creation controls. Every recorded tablet seat was empty, and the
event-derived object names remained unresolved. The role-error request and
the gap requests therefore never went out. The registry offered manager
version 1 and the dial cleanup probe's version-2 request bound version 1.
[Record statuses](../runs/phase4/tablet-v2/record.tsv) · [Replay](../runs/phase4/tablet-v2/replay.tsv)

| Probe | Input condition or disposition |
| --- | --- |
| [Tablet announcement](../generated/tablet-v2/zwp_tablet_seat_v2.event/tablet_added.allocate.wlfz) | Hotplug a tablet after the subscription is active. |
| [Pad announcement](../generated/tablet-v2/zwp_tablet_seat_v2.event/pad_added.allocate.wlfz) | Hotplug a pad after the tablet. |
| [Tool announcement](../generated/tablet-v2/zwp_tablet_seat_v2.event/tool_added.allocate.wlfz) | Enter a mapped toplevel with a new pen. |
| [Cursor role error](../generated/tablet-v2/zwp_tablet_tool_v2.set_cursor.role.wlfz) | A pen in proximity supplies its current serial and uses the toplevel itself as a cursor. The model requires `zwp_tablet_tool_v2:0`. |
| [Inactive cursor and role](../generated/tablet-v2/gap-inactive-cursor-role.wlfz) | The pen owns the cursor and the eraser is out of proximity. |
| [Isolated stale serial](../generated/tablet-v2/gap-cursor-serial.wlfz) | A pen in proximity supplies serial zero with a null surface. |
| [Stale serial and role](../generated/tablet-v2/gap-cursor-serial-role.wlfz) | The eraser in proximity supplies the pen's serial and requests its cursor surface. |
| [Cursor sharing](../generated/tablet-v2/gap-cursor-sharing.wlfz) | The eraser in proximity supplies its own serial and requests the pen's cursor surface. |
| [Pad removal with a dial](../generated/tablet-v2/gap-pad-removal-dials.wlfz) | Request version 2 and try destroying the dial after its group and pad. |

Coverage remains 4 of 78 clauses. The 74 open IDs require a tablet, tool
or pad announcement. Seven also require version 2. The four lifecycle
controls were observed in every new recording. The table lists all open
rows by their receiver interface. [Clause IDs](../coverage.md)

| Receiver | Open IDs | Missing prerequisite |
| --- | ---: | --- |
| `zwp_tablet_seat_v2` | 3 | Tablet hotplug, pad hotplug or first use of a tool. |
| `zwp_tablet_v2` | 7 | Tablet announcement and removal. `bustype` also needs version 2 and a known bus type. |
| `zwp_tablet_tool_v2` | 27 | Tool announcement, focus and physical activity. Requests need a live tool proxy. |
| `zwp_tablet_pad_v2` | 10 | Pad announcement, focus, buttons and removal. |
| `zwp_tablet_pad_group_v2` | 8 | Group announcement, attached axes and mode changes. Dial announcement also needs version 2. |
| `zwp_tablet_pad_ring_v2` | 7 | A group with a ring, ring activity and mode serials. |
| `zwp_tablet_pad_strip_v2` | 7 | A group with a strip, strip activity and mode serials. |
| `zwp_tablet_pad_dial_v2` | 5 | Version 2, a group with a dial, dial activity and mode serials. |

### Model bug in observation coverage

The observer updated tablet state but supplied no clause IDs to the
coverage checker. The XML says of the dial announcement, “This event is
sent in the initial burst of events before the zwp_tablet_pad_group_v2.done
event.” A synthetic adapter fixture now checks that a valid version-2
announcement contributes `zwp_tablet_pad_group_v2.event/dial.initial_axis`.
It also checks that the same event supplies no evidence for version 1 or
when the child incarnation was already allocated. The adapter uses the
same clause execution for state updates and coverage. The fresh headless
recordings supply no tablet event evidence.
[Tablet XML](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L1052) · [Fixture and fix](../model/Wayland/Proto/TabletV2Replay.lean) · [Build](../runs/phase4/tablet-v2/build.log) · [Valid event replay](../runs/phase4/tablet-v2/dial-v2.tsv) · [Version-1 replay](../runs/phase4/tablet-v2/dial-v1.tsv) · [Duplicate replay](../runs/phase4/tablet-v2/dial-duplicate.tsv)
