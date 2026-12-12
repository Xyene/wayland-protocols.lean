# XDG shell clause programs

Each program below was recorded headlessly (`compositor ok`, every
operation executed, nothing skipped or degraded) and replayed with the
combined `--coverage` checker.
[Programs](../../runs/phase4/xdg-shell/s4/programs.txt) · [Record](../../runs/phase4/xdg-shell/s4/record.tsv) · [Replay](../../runs/phase4/xdg-shell/s4/replay.tsv)

| Program | Target op | Observed | Replay | Triage |
| --- | ---: | --- | --- | --- |
| [xdg_surface.get_toplevel.role](xdg_surface.get_toplevel.role.wlfz) | 15 | The base's popup is destroyed, then `get_toplevel` on the same base reports `xdg_wm_base:0` (role). | consistent; full `clause-error` row (15→16) | — |
| [xdg_surface.get_toplevel.already_constructed](xdg_surface.get_toplevel.already_constructed.wlfz) | 7 | A second `get_toplevel` while the first is alive reports `xdg_wm_base:0`, not `xdg_surface:2`. | divergence at the target's roundtrip | `xdg-shell/duplicate-role-error` |
| [xdg_surface.get_popup.already_constructed](xdg_surface.get_popup.already_constructed.wlfz) | 13 | A second `get_popup` while the first is alive reports `xdg_wm_base:0`, not `xdg_surface:2`. | divergence at the target's roundtrip | `xdg-shell/duplicate-role-error` |
| [xdg_popup.grab.parent_never_grabbed](xdg_popup.grab.parent_never_grabbed.wlfz) | 17 | The child grabs under a parent popup with no grab. Two roundtrips complete with no error and no `popup_done`. | divergence (mandatory error missing) | `xdg-shell/nested-grab-no-error`, `xdg-shell/missing-parent-grab-error-identity` |
| [xdg_positioner.set_anchor.undefined_value](xdg_positioner.set_anchor.undefined_value.wlfz) | 4 | Anchor 9 reports `xdg_positioner:0` (“invalid anchor value”). | inconclusive: `Gap.invalidAnchorValue` at op 4 | `xdg-shell/undefined-anchor-value` |
| [xdg_positioner.set_constraint_adjustment.undefined_bits](xdg_positioner.set_constraint_adjustment.undefined_bits.wlfz) | 4 | Mask 64 reports `xdg_positioner:0` (“invalid constraint_adjustment value”). | inconclusive: `Gap.unknownConstraintBits` at op 4 | `xdg-shell/unknown-constraint-adjustment-bits` |
| [xdg_wm_base.destroy.defunct_surfaces](xdg_wm_base.destroy.defunct_surfaces.wlfz) | 7 | `wm.destroy` with a live toplevel base reports code 1 (“xdg_wm_base was destroyed before children”) on a client-destroyed object. | consistent; `clause-partial-error` only | — |
| [toplevel-live-popup-and-incompatible](toplevel-live-popup-and-incompatible.wlfz) | 13 | `get_toplevel` on a base whose popup is alive reports `xdg_wm_base:0`. Both `already_constructed` and `role` are enabled, and the XML gives no precedence. | consistent; open-identity `clause-gap` rows for `xdg_surface.get_toplevel.already_constructed` and `xdg_surface.get_toplevel.role` (13→14) | `xdg-shell/constructor-error-precedence` (gap) |

## Existing programs that already reach these clauses

These come from replaying the archived recordings with `--runs runs/phase4/final`.
[Replay](../../runs/phase4/xdg-shell/s4/aux/existing-replay.tsv)

- [popup-incomplete-and-live](popup-incomplete-and-live.wlfz) and
  [popup-live-and-incompatible](popup-live-and-incompatible.wlfz) give
  open-identity (`clause-gap`) rows for
  `xdg_surface.get_popup.already_constructed`, because another constructor
  fault is enabled at the same time.
- [xdg-manager-destroy-with-base](xdg-manager-destroy-with-base.wlfz) gives a
  partial row for `xdg_wm_base.destroy.defunct_surfaces`.
- [positioner-invalid-anchor-enum](positioner-invalid-anchor-enum.wlfz) stops
  at the same `invalidAnchorValue` gap as the new program.
- The archived recording of
  [popup-reposition-unmapped](popup-reposition-unmapped.wlfz) has no
  `summary.txt` under `runs/phase4/final`, so the replay reports it as FAILED.

## Remaining clauses

- `xdg_surface.destroy.defunct_role_object` and
  `xdg_wm_base.destroy.defunct_surfaces`: partial evidence is the most
  this recorder can give. Both errors answer a destructor request.
  libwayland-client retires the proxy when it sends the request, so the
  error arrives as `[destroyed object]` with object 0 and no interface.
  The decoder marks `id` and `iface` unknown (`decode.py`
  `observe_failure`), and `fullyAttributed` needs both, so the row is
  `clause-partial-error`. No program shape changes this, including one
  with a single candidate object: the missing fields come from
  libwayland, not from ambiguity. Sending the destroy with `rawreq` keeps
  the proxy alive, but `raw` makes an opaque record that the model cannot
  check. Existing partial programs:
  [xdg_surface.destroy.defunct_role_object](xdg_surface.destroy.defunct_role_object.wlfz),
  [xdg-base-destroy-with-role](xdg-base-destroy-with-role.wlfz),
  [popup-teardown-base-first](popup-teardown-base-first.wlfz) and the new
  [xdg_wm_base.destroy.defunct_surfaces](xdg_wm_base.destroy.defunct_surfaces.wlfz).
- `xdg_surface.ack_configure.invalid_serial`: every recorded shape reports
  `xdg_wm_base:4` (invalid_surface_state) instead of `xdg_surface:4`. That
  covers an unissued serial ([xdg_surface.ack_configure.invalid_serial](xdg_surface.ack_configure.invalid_serial.wlfz),
  [xdg-ack-unknown-serial](xdg-ack-unknown-serial.wlfz)) and a duplicate
  ack (`targeted/ack-twice.wlfz`). The deviation is
  `xdg-shell/ack-serial-interface`. The XML's other case, acking a serial
  older than the last acked one, needs the older serial after a newer
  configure has arrived. `$ev` holds only the latest value, so the
  program format can't express it. Full evidence needs a compositor fix.
- `xdg_surface.get_toplevel.already_constructed` and
  `xdg_surface.get_popup.already_constructed`: the single-fault shapes
  diverge on this compositor (above). Each clause now has open-identity
  rows from an overlap shape:
  [toplevel-live-popup-and-incompatible](toplevel-live-popup-and-incompatible.wlfz)
  for the toplevel clause, and the two popup programs listed earlier for
  the popup clause.
- `xdg_popup.grab.parent_never_grabbed`: a divergence (missing mandatory
  error). The clause is a mandatory-error gap, so a full row is
  impossible. Even a compositor that raised the error would give only a
  `clause-gap` row. The program uses serial 0 because the same request
  with a real key-press serial (`targeted/grab-child-key.wlfz` shape,
  [recording](../../runs/phase4/xdg-shell/s4/aux/grab-keyserial-recording/repro.log))
  also gets no error, but its replay stops at the frontier width bound
  after the popup constructors, even at `--width 1024`
  ([replay](../../runs/phase4/xdg-shell/s4/aux/grab-keyserial-w1024.tsv),
  [program as recorded](../../runs/phase4/xdg-shell/s4/aux/grab-keyserial-recording/program.wlfz)).
  The model checks the parent's grab before the serial, so serial 0
  reaches the same clause.
- `xdg_positioner.set_anchor.undefined_value` and
  `xdg_positioner.set_constraint_adjustment.undefined_bits`: these are
  non-mandatory gaps (`Gap.invalidAnchorValue`, `Gap.unknownConstraintBits`).
  `coverageRows` emits a `clause-gap` row only when an error matches a
  mandatory-error gap, so an inconclusive stop at the target is the best
  outcome. The coverage counts stay 0.

## Named gaps (phase 4, gap round)

Each program fences every request with a roundtrip. Input uses a virtual
keyboard or pointer on a separate connection `c1`. Recordings and replay are in
`runs/phase4/xdg-shell/s4g/` ([replay](../../runs/phase4/xdg-shell/s4g/replay.tsv)).

| Gap | Program | Replay | What sway did |
| --- | --- | --- | --- |
| `unmappedParent` | [gap-unmapped-parent](gap-unmapped-parent.wlfz) | inconclusive, op 55 | Child Q of an unmapped popup P got its initial configure. Q's buffered commit was accepted with no error. sway sent `wl_surface.preferred_buffer_scale(1)` to Q. |
| `popupReconfigure` | [gap-popup-reconfigure](gap-popup-reconfigure.wlfz) | inconclusive, op 53 | After a null-buffer unmap, the empty commit got a second `xdg_popup.configure` followed by `xdg_surface.configure`. |
| `repositionUnmapped` | [gap-reposition-unmapped](gap-reposition-unmapped.wlfz) | inconclusive, op 45 | `reposition(pos, 7)` on a configured but unmapped popup got `repositioned(7)`, `xdg_popup.configure` and `xdg_surface.configure`. |
| `dismissedPopup` | [gap-dismissed-popup](gap-dismissed-popup.wlfz) | inconclusive, op 74 | A virtual-pointer click away from the popup got `popup_done`. The later commit on the dismissed popup completed silently. |
| `parentEnds` | [gap-parent-ends-mapped](gap-parent-ends-mapped.wlfz) | inconclusive, op 49 | Destroying T with mapped child P got P's `popup_done` in the next roundtrip. The gap is named only because the other explanation stops at op 51, the commit on dismissed P (`dismissedPopup`). In that explanation the compositor dismisses P just before the destroy. The [control without that commit](control-parent-ends-mapped-no-commit.wlfz) replays consistent, as the older [gap-parent-ends](gap-parent-ends.wlfz) does. |
| `noParentGrab` | [gap-no-parent-grab](gap-no-parent-grab.wlfz) | divergence | Q's grab (serial 0) under a mapped nongrabbing popup P got no error and no `popup_done`. The gap requires an error, so this is the existing deviation `xdg-shell/nested-grab-no-error` (D4). |
| `grabAgain` | [gap-grab-again](gap-grab-again.wlfz) | inconclusive, op 59 | A second grab with the same real key-press serial, sent before the map, got no event and no error. |
| `grabNotTop` | [gap-grab-not-top](gap-grab-not-top.wlfz) | inconclusive, op 49 | P's grab after its child Q exists got `xdg_wm_base` error 2 (`not_the_topmost_popup`). A sibling-branch variant with a real key serial replayed consistent, so this program uses the existing-descendant case. |
