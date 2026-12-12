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

## Recordings with synthetic input devices

The probes above ran against a build without the test-only `synth` command, so
no tablet, tool or pad ever appeared. They were re-recorded against a build
of the same sway and wlroots commits with `tools/synth-input.patch`
(`builds/master-synth`, recorder `replay-work/run-program-synth.sh`), where
`ctl "synth …"` creates real input devices. Three program fixes were needed:

- The cursor probes attached a 300×200 buffer but aimed the pen at the
  centre of the tiled 1276×773 content area, outside the surface, so the
  tool never entered. They now commit the buffer for the second configure
  and aim at layout point (100, 100), inside the buffer.
- The eraser has no hardware serial, so each proximity-out removes it. The
  serial-role and sharing probes now name the second eraser before using it.
- Each `wl_shm` bind is followed by a roundtrip. Its format burst used to
  interleave with pending requests and kept every tablet probe at the
  frontier width bound.

Four new programs drive the remaining event clauses: pen proximity, motion,
contact, button and the pressure, distance and tilt axes
([tool-contact-axes](../generated/tablet-v2/tool-contact-axes.wlfz)); airbrush
slider and wheel and lens rotation
([tool-axes-airbrush-lens](../generated/tablet-v2/tool-axes-airbrush-lens.wlfz));
cursor replacement, attach offset, commit and an inactive request
([tool-cursor-hotspot](../generated/tablet-v2/tool-cursor-hotspot.wlfz)); and
pad focus, button, ring and strip frames and feedback with the current and a
stale mode serial
([pad-focus-axes-mode](../generated/tablet-v2/pad-focus-axes-mode.wlfz)). A
synthetic pad pairs with its tablet when a tool enters proximity, and it
enters a surface on the next keyboard focus change, so that program maps a
second toplevel after a pen visit. A pad leave for a surface the client has
already destroyed reaches the client as a null object, which the model cannot
match to the focused surface; the program removes the pad before destroying
the last toplevel.

Every accepted event now contributes its clause. Tablet-v2 coverage rose from
4 to 68 of 78 clause IDs. The ten left: six dial clauses and
`zwp_tablet_v2.event/bustype` need manager version 2, and the registry offers
version 1; `set_cursor.serial_source` and `set_cursor.shared_cursor` reach
their named gaps (`tabletV2.cursorSerial`, `tabletV2.cursorSharing`,
`tabletV2.cursorSerialAndRole`); `set_cursor.role` diverges.
[Recordings](../runs/phase4/s5/final/generated/tablet-v2/) · [Replay](../runs/phase4/s5/generated-merged.tsv)

### Cursor role error on the wrong interface (deviation)

With the pen in proximity, `set_cursor` with its current serial and the
toplevel's own surface is answered with `wl_display.error` on the
`wl_surface`, code 0 ("Cannot assign role wp_tablet_tool-cursor to
wl_surface@9, already has role xdg_surface"). The XML defines the error on the
tool: “If the surface already has another role or has previously been used as
cursor surface for a different tool, a protocol error is raised”, with
`zwp_tablet_tool_v2.error.role`. The replay diverges at op 31. This is the
same shape as `data-device/drag-icon-role-error-interface`.
Key: `tablet-v2/cursor-role-error-interface`.
[Program](../generated/tablet-v2/zwp_tablet_tool_v2.set_cursor.role.wlfz) · [Recording](../runs/phase4/s5/final/generated/tablet-v2/zwp_tablet_tool_v2.set_cursor.role/result.json)
