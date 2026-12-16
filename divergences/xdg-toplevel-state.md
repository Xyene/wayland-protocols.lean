# XDG toplevel window-state requests

Two sway behaviors and one wlroots behavior violate XDG shell promises
in the headless master build. Request and observation indices are zero-based.
Neither run of any program skipped an operation. Only the before-ack menu
probe returned a protocol error. The trace prints the size, not the
contents, of protocol arrays.

## Same-mode fullscreen requests lose their configure

[XML: set_fullscreen](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L1080):
“After requesting that the surface should be fullscreened, the compositor
will respond by emitting a configure event.”

[XML: unset_fullscreen](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L1109):
“After requesting that the surface should be unfullscreened, the
compositor will respond by emitting a configure event.”

| Program | Request op | Observed response in both runs |
| --- | ---: | --- |
| [set-already-fullscreen](../targeted/xdg-state/set-already-fullscreen.wlfz) | 41 | No configure through roundtrips 42, 44, 46 and final sync. The first request got `xdg_toplevel.configure(1280, 800, array[24])` and `xdg_surface.configure(5)` at 29, then the client acknowledged 5 and committed. [A](../runs/c4/state-a/targeted/xdg-state/set-already-fullscreen/repro.log) · [B](../runs/c4/state-b/targeted/xdg-state/set-already-fullscreen/repro.log) |
| [unset-already-windowed](../targeted/xdg-state/unset-already-windowed.wlfz) | 28 | No configure through roundtrips 29, 31, 33 and final sync. The surface was mapped and its last configure, serial 4, was already acknowledged. [A](../runs/c4/state-a/targeted/xdg-state/unset-already-windowed/repro.log) · [B](../runs/c4/state-b/targeted/xdg-state/unset-already-windowed/repro.log) |

The [state-changing control](../targeted/xdg-state/fullscreen-transition.wlfz)
received both configure pairs (at 29 and 42) in [A](../runs/c4/state-a/targeted/xdg-state/fullscreen-transition/repro.log)
and [B](../runs/c4/state-b/targeted/xdg-state/fullscreen-transition/repro.log).
Sway advertises fullscreen and handles the wlroots fullscreen request
signal (`src/sway/sway/desktop/xdg_shell.c:303–304,395–424`). The handler
relies on `container_set_fullscreen` and layout/transaction changes to
schedule a configure. The former returns immediately on the same mode
(`src/sway/sway/tree/container.c:1313–1317`); unchanged XDG content size
skips the transaction configure (`src/sway/sway/desktop/transaction.c:805–838`).
Thus no reply is scheduled on the tested request path. The waits and
roundtrips isolate the path; XML does not give a timeout or make sync a
configure deadline.

## Unsupported maximize request schedules a configure

[XML: wm_capabilities](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L1222):
“The compositor will ignore requests it doesn't support.”

[Program](../targeted/xdg-state/maximize-capabilities.wlfz), op 28:
`set_maximized` produces `xdg_toplevel.configure(1276, 773, array[20])`
then `xdg_surface.configure(5)`, both at op 29 in [A](../runs/c4/state-a/targeted/xdg-state/maximize-capabilities/repro.log)
and [B](../runs/c4/state-b/targeted/xdg-state/maximize-capabilities/repro.log).
The identical [idle control](../targeted/xdg-state/idle-control.wlfz) has
no such configure in [A](../runs/c4/state-a/targeted/xdg-state/idle-control/repro.log)
or [B](../runs/c4/state-b/targeted/xdg-state/idle-control/repro.log).
Both advertise `wm_capabilities(array[4])`, which is exactly one entry;
sway source sets it to fullscreen only (`src/sway/sway/desktop/xdg_shell.c:303–304`).
The same source's maximize listener explicitly schedules the unsolicited
reply to this unsupported request (lines 385–392). This is not a claim that
the maximize bit changed, nor a requirement to maximize the surface.

## Unsupported window menu faults before the configure is acknowledged

The same `wm_capabilities` sentence applies: “The compositor will ignore
requests it doesn't support.”

[Program](../targeted/xdg-state/window-menu-before-ack.wlfz), op 53:
`tc.show_window_menu` uses pointer press serial 7, delivered at op 52 on
the auxiliary window's mapped parent. `tc` already has a role and its
initial configure (serial 5) but has not acknowledged it. Both
[A](../runs/c4/state-a/targeted/xdg-state/window-menu-before-ack/repro.log)
and [B](../runs/c4/state-b/targeted/xdg-state/window-menu-before-ack/repro.log)
report `xdg_surface#13:1` (“surface has not been configured yet”) at op 54.
In the otherwise equivalent [ack-only control](../targeted/xdg-state/window-menu-after-ack.wlfz),
the auxiliary window still has no buffer, but the request completes in
[A](../runs/c4/state-a/targeted/xdg-state/window-menu-after-ack/repro.log)
and [B](../runs/c4/state-b/targeted/xdg-state/window-menu-after-ack/repro.log).

Sway advertises fullscreen only. The error originates in wlroots:
`src/wlroots/types/xdg_shell/wlr_xdg_toplevel.c:263–274` tests the
acknowledged-configure flag before emitting the menu signal instead of
ignoring the unsupported request. The XML ties acknowledgement to
committing new content and does not require an acknowledgement for a
menu request in response to a user action.
