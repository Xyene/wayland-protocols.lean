# XDG size, geometry and resize evidence

All programs below are under [targeted/xdg-size](../targeted/xdg-size/).
Two headless runs per input with `tools/run-program.sh`, sway `9912109a`,
wlroots `42c5c04d`; both advertise `xdg_wm_base` version 5. Indices count
operations from zero. The three primary programs have the same divergence
boundary in [A](../runs/size-a.tsv) and [B](../runs/size-b.tsv). There are
no degraded arguments or skipped stimuli. The only skip is a roundtrip
**after** a fatal error. These are three distinct wlroots findings.

## A minimum width survives unmapping

[XML, xdg_toplevel](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L634):
“The xdg_toplevel returns to the state it had right after xdg_surface.get_toplevel.”
“Attaching a null buffer to a toplevel unmaps the surface.”

[unmap-limits](../targeted/xdg-size/unmap-limits.wlfz) sets minimum width
64 at 10, commits at 12, handles the initial configure, then maps with a
128×128 buffer at 18. Null attach 20, commit 21 and roundtrip 22 remove
that buffer; `wl_buffer#7.release` is observed. The client sets **only**
a maximum width of 32 at 23 and makes its empty initial commit at 24.
At 25 it gets `xdg_toplevel#10:2` (“client provided an invalid min or max
size”). There is no minimum in the reset state. Explicitly clearing the
minimum first in [unmap-clear](../targeted/xdg-size/unmap-clear.wlfz)
gets a new configure and successful roundtrips 26–27. With no unmap,
[commit-conflict](../targeted/xdg-size/commit-conflict.wlfz) correctly
gets that error at 11.

`xdg_surface_role_commit` calls the role reset at unmap;
[reset_xdg_toplevel](../../../src/wlroots/types/xdg_shell/wlr_xdg_toplevel.c#L523)
clears metadata and requests, but not the size limits. The next
[validation](../../../src/wlroots/types/xdg_shell/wlr_xdg_toplevel.c#L138)
compares both pending fields. [A](../runs/size-a/targeted/xdg-size/unmap-limits/repro.log) ·
[B](../runs/size-b/targeted/xdg-size/unmap-limits/repro.log)

## Edge contact is not positive effective geometry

[XML, set_window_geometry](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L541):
“The width and height of the effective window geometry must be greater than zero. Setting an invalid size will raise an invalid_size error.”

[empty-geometry](../targeted/xdg-size/empty-geometry.wlfz) maps a 128×128
buffer with no subsurfaces, viewport, transform or scale change. At 17 it
sets `(128,0,16,16)` and at 18 commits. The rectangle only touches the
right edge: clamping leaves width zero. Roundtrips 19 **and** 20 complete
without `xdg_surface#9:5` or any error. This is about a mapped surface,
not a choice of bounds in the absence of a buffer. The implementation
[intersects and falls back to the original rectangle](../../../src/wlroots/types/xdg_shell/wlr_xdg_surface.c#L259)
with a log message about future disconnection. The behavior appears
intentional for compatibility. The [rotated control](../targeted/xdg-size/rotated-overlap.wlfz)
leaves one pixel on each axis and later changes the transform without a
fresh setter; both commits survive. [A](../runs/size-a/targeted/xdg-size/empty-geometry/repro.log) ·
[B](../runs/size-b/targeted/xdg-size/empty-geometry/repro.log)

## Resize error sent on the base instead of the role

[XML, resize](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L817):
“Values not matching a variant of the enum will cause the invalid_resize_edge protocol error.”
[wl_display.error](../../../protocols/wayland/wayland.xml#L71):
“The code identifies the error and is defined by the object interface.”

[resize-edge](../targeted/xdg-size/resize-edge.wlfz) maps and acknowledges
the toplevel. A second connection supplies a virtual pointer; the first
gets `wl_pointer#12.enter` on `wl_surface#8` and a button press with
serial 6 at 39. At 40 the focused client passes that serial to
`xdg_toplevel#10.resize` with edge 3 (not an enum variant). At 41 it
gets `xdg_surface#9:0`, “provided value is not a valid variant of the
resize_edge enum”. Code 0 is `invalid_resize_edge` on `xdg_toplevel`,
not on `xdg_surface`. [The handler](../../../src/wlroots/types/xdg_shell/wlr_xdg_toplevel.c#L320)
posts the role code on `toplevel->base->resource` before sending a request
signal to sway. With edge 5 [the control](../targeted/xdg-size/valid-edge.wlfz)
survives the roundtrip at 41 and the release. [A](../runs/size-a/targeted/xdg-size/resize-edge/repro.log) ·
[B](../runs/size-b/targeted/xdg-size/resize-edge/repro.log)

## Replay corrections

- The previous geometry handler accepted every positive width and height
  without saving the rectangle for commit. In `programs-all/01316.wlfz`
  c1 was consistent despite the off-surface geometry at 45, commit 46 and
  successful sync 47. Now it loses the old witness, but the earlier frontier
  loss precludes a divergence. `empty-geometry` isolates the fault. Core
  now saves valid transforms as well as scale for surface-local extents.
- `programs-all/00388.wlfz` op 3 is a denied harness command, not a second
  connection. `programs-all/02035.wlfz` skips a c1 operation at 1 before
  connecting c1 at 2. Neither skip should award a consistent verdict for
  a fictitious connection. The decoder retains the skip records; grouping
  no longer instantiates these streams. `orphan-skips` checks both cases.

See [open questions and proof scope](../gaps/xdg-size.md).
