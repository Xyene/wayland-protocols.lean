# XDG shell clause overlaps

## Competing constructor errors

The [positioner description](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L141) says, “Passing an incomplete xdg_positioner object when positioning a surface raises an invalid_positioner error.” The named error belongs to `xdg_wm_base` and has code 5. The [base interface](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L422) says, “The wl_surface for any given xdg_surface can have at most one role.” The [error entry](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L464) describes `xdg_surface.already_constructed` as “Surface was already constructed.” The `get_popup` request creates a role object and gives its underlying surface the popup role. The [core surface description](../../../protocols/wayland/wayland.xml#L1477) makes the role permanent and permits giving the same role again unless the extension forbids it.

The model uses `already_constructed` for a second constructor while a role object lives, and `xdg_wm_base.role` for a constructor that conflicts with the permanent role. The same-role witness leaves the permanent role equal to `xdg_popup` throughout. The XML does not give an ordering between the already-constructed check and the positioner's completeness check. It also leaves room to read “when positioning a surface” as applying only after the constructor's receiver preconditions hold. Both errors end the session. The overlap leaves the required error identity open.

[The checked Lean prefix](../model/Wayland/Proto/XdgShellOverlap.lean) binds `wl_compositor` and `xdg_wm_base`, creates two bases, assigns a toplevel to the parent, and creates one complete and one incomplete positioner. It creates a valid popup on the child base with the complete positioner. The final request asks the same base for another popup with a fresh new ID, the same valid parent and the incomplete positioner. Independent model controls use the incomplete positioner before assigning a role, or keep the live popup and use the complete positioner. The complete-positioner request also succeeds with no existing role.

The [incomplete-positioner recording](../runs/pilot/targeted/incomplete-positioner/repro.log) shows error 5 on `xdg_wm_base` at the roundtrip at operation 14. [Corpus program 0056](../programs/0056.wlfz) has a repeated popup constructor with a complete positioner whose [recording](../runs/pilot/programs/0056/repro.log) shows `xdg_wm_base:0` on connection c1 at the roundtrip at operation 36. The [duplicate toplevel control](../runs/pilot/targeted/double-role/repro.log) produces the same error. The controls give observed error identities for those separate cases. The combined fault here is a model witness.

A second construction prefix gives the child base a toplevel role. Keeping that role object alive exercises simultaneous role mismatch and already-constructed guards. Destroying the toplevel object clears the live-role guard while preserving the permanent role, which isolates the mismatch with a complete positioner. Pair it with the incomplete positioner to exercise the mismatch and incomplete-positioner guards together. The model records distinct simultaneous mandatory errors as `constructorPrecedence`. The source text needs to state which error applies, or explicitly permit either identity.

| Enabled pair | Reachable witness | Error identities in the model |
| --- | --- | --- |
| Incomplete positioner and live role | `incompleteAndLiveOverlap` | Manager error 5 and receiver error 2 |
| Live role and role mismatch | `liveAndMismatchOverlap` | Receiver error 2 and manager error 0 |
| Incomplete positioner and role mismatch | `incompleteAndMismatchOverlap` | Manager errors 5 and 0 |

Each witness proves the third clause disabled and checks the fatal `constructorPrecedence` result on the final request. The paired effects differ by interface or by code. The witnesses use a live positioner argument and fresh output ID, so wire argument validation is out of scope. Requests that combine either state error with a [degenerate anchor](xdg-shell.md#degenerateanchor) or an [unclear parent](xdg-shell.md#rolelessparent) remain open for interpretation.

The recorded sway build reports `xdg_wm_base.invalid_positioner` in the
incomplete-and-live and incomplete-and-mismatch controls, and
`xdg_wm_base.role` in the live-and-mismatch control. Replay confirms a
mandatory error with open identity in all three cases. [Incomplete and live](../generated/xdg-shell/popup-incomplete-and-live.wlfz) ·
[Incomplete and mismatch](../generated/xdg-shell/popup-incomplete-and-incompatible.wlfz) ·
[Live and mismatch](../generated/xdg-shell/popup-live-and-incompatible.wlfz) ·
[Replay](../runs/phase4/xdg-shell/session2-replay.tsv)

`toplevelFaultsOverlap` checks the mirror case. A `get_toplevel` on a live popup base enables both the live-role error and the permanent-role mismatch. With a live toplevel it produces only `already_constructed`. After destroying the popup its base produces only `xdg_wm_base.role`. The two identities differ by interface and code. The XML supplies no ordering for the combined case.

`baseRoleAndBufferCompatible` checks a `get_xdg_surface` on an already roled surface with a pending buffer. It constructs a toplevel, accepts its initial commit and configure acknowledgement, and attaches a buffer. The role clause names the mandatory manager error, and the buffer clause permits that identity because it only requires an error. The decision records both clause IDs.

## Core attachment offset and XDG initial configuration

A version-6 core surface with an XDG base that has yet to configure
meets two fatal guards when the client attaches a non-null buffer with
`x = 1`. Core requires `wl_surface.invalid_offset`. XDG requires
an `xdg_surface.unconfigured_buffer` error under the model's reading.
Each has code 3 on its own interface. `attachFaultsOverlap` proves
reachability and checks both single-fault controls. The combined request
requires a fatal error and leaves its identity open.
[Core XML](../../../protocols/wayland/wayland.xml#L1570) ·
[XDG XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L440) ·
[Lean witness](../model/Wayland/Proto/XdgShellOverlap.lean)
