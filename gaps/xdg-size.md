# XDG size validation: open questions and overlap audit

[set_max_size and set_min_size](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L950)
both say “Values set in this way are double-buffered, see wl_surface.commit.”
An unspecified axis (zero) is not a finite upper bound. The hint is not an
obligation on the compositor to configure the window to that size.

1. **Transient conflicts.** Commit maximum width 32; set minimum 64, then
   maximum 128, then commit. [repaired-pair](../targeted/xdg-size/repaired-pair.wlfz)
   operations 9–11 survive syncs 12–13. The setters call a conflicting
   *request* illegal, but neither states whether to validate a temporary
   pair or only the final double-buffered state. Replay permits immediate
   rejection and staging as alternatives. A conflict still present when
   applied must fail: the width and height controls `commit-conflict` and
   `minimum-conflict` both get `xdg_toplevel:2` at 11. The kernel proof
   [repairBeforeCommit](../model/Wayland/Proto/XdgShellOverlap.lean) reaches
   a pending conflict, checks the error if committed and shows that clearing
   the minimum first repairs it without changing the current hint.
   Specify the validation
   point, including a setter overwritten before application and an invalid
   pending pair on the commit that discards state (`xdgSize.invalidAtUnmap`).
   This is separate from the **valid** pair in the next map cycle.
2. **One negative minimum axis.** Both dimensions must be nonnegative.
   The maximum setter says “Using strictly negative values for width or
   height will result in an invalid_size error.” The minimum setter says
   “Using strictly negative values for width and height will result in an
   invalid_size error.” A single negative is illegal; does the second
   sentence also specify its error? [one-negative-minimum](../targeted/xdg-size/one-negative-minimum.wlfz)
   sets `(0,-1)` at 6 and gets `xdg_toplevel:2` at 8, as do `(-1,-1)`
   and maximum `(0,-1)` in the controls. `xdgSize.oneNegativeMinimum`
   stops rather than turning “and” into “or”. Align the two sentences.
3. **Two commit errors.** [geometry-and-hints](../targeted/xdg-size/geometry-and-hints.wlfz)
   sets an edge-touching rectangle at 17 ([effective geometry rule](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L541))
   and a negative maximum height at 18. The successful roundtrip at 19
   excludes the early rejection. Commit 20 enables `xdg_surface:5` and
   `xdg_toplevel:2`; at 21 the latter arrives. No XML orders the faults.
   `xdgSize.commitOverlap` requires an error but neither picks a winner
   nor counts either clause as fully attributed from this run. The
   `geometry-overlap` and `geometry-overlap-silent` fixtures exercise the
   other error and forbidden success respectively.

## Scope

[Size](../model/Wayland/Proto/XdgSize.lean) checks that the two setter
branches partition the inputs, opposite conflict directions are disjoint,
and all four limit faults have the same receiver and code. The two
coordinate tests for empty intersection are alternatives for the same
geometry fault. It can coincide with any limit fault, as above; no extra
precedence edge. The transform setter's valid (0–7) and invalid branches
are disjoint, and `commit_lastTransform` checks replacement. The rotated
control uses the **new** transform and scale at the same commit, then no
re-clamp when the transform alone changes. This models validation, not
window placement or the persisted decoration extents.

No effective-geometry prediction for popups, unknown dimensions, a viewport
or subsurface tree, or an explicit setter applied without a buffer. The
latter needs clarification of bounds before mapping. The former are
implementation limits, including conservative stops after child or viewport
teardown. Resize needs a mapped surface and an observed same-seat press
on that surface. That is evidence of input, **not** a proof of freshness
or a prediction of interactive admission. No invalid-edge conclusion is
drawn for a missing press. [Findings and recordings](../divergences/xdg-size.md)
