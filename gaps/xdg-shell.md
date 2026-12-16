# Where xdg-shell leaves the response open

The headings match the `Gap` constructors in [XdgShell.lean](../model/Wayland/Proto/XdgShell.lean).
Each sequence gives the state-building operations needed for the gap and omits
registry, shared-memory, and input setup detail. In the sequences, “map” means
the empty initial commit, configure, acknowledgement, and buffered commit
handshake. Observations come from the local headless build of sway `9912109a`
with wlroots `42c5c04d`. The linked programs reproduce the sequences. Their
recorded traces are in `runs/pilot/targeted/<program>/repro.log`. Error numbers
are decimal, and operation indices in replay output are zero-based.

## Surface and role lifetime

### `bufferedBase`

> Creating an xdg_surface from a wl_surface which has a buffer attached or
> committed is a client error.

Source is the `xdg_surface` interface description. Attach a non-null buffer to a
bare `wl_surface` and call `get_xdg_surface`, with and without committing the
buffer first. [The pending-buffer probe](../targeted/pending-buffer-base.wlfz)
completed both roundtrips without error. [The committed-buffer probe](../targeted/current-buffer-base.wlfz)
reported `xdg_wm_base:3` (`invalid_popup_parent`) with the message
`xdg_surface must not have a buffer at creation`. The error itself is mandatory.
Name its interface and code, and state explicitly that an uncommitted attach
counts.

### `secondBase`

> Creating an xdg_surface does not set the role for a wl_surface.

Source is the `xdg_surface` interface description. Call `get_xdg_surface(wl)`
twice without constructing a role. sway reports `xdg_wm_base:0` (`role`) on
the second constructor with the message `role object still exists`. Specify
whether a `wl_surface` can have two live bases and which error a duplicate gets.
[Program](../targeted/second-base.wlfz)

### `baseOnlyDestroy`

> When a client wants to destroy a wl_surface, they must destroy this role
> object before the wl_surface, otherwise a defunct_role_object error is sent.

Source is the core `wl_surface` description. Create a `wl_surface` and
`xdg_surface`, leave the base without a role object, then destroy the
`wl_surface`. sway reports code 4 with `surface was destroyed before its role
object`. The client has already discarded the reporting proxy, so the log
shows `?#0`. `get_xdg_surface` explicitly says the base itself is not a role.
Specify whether clients must destroy the base before the core surface and
what becomes of a still-live base if the core surface is destroyed.
[Program](../targeted/live-base-only.wlfz)

## Popup parent and mapping

### `cyclicParent`

> This creates an xdg_popup object for the given xdg_surface and gives
> the associated wl_surface the xdg_popup role.

> The parent of an xdg_popup must be mapped (see the xdg_surface
> description) before the xdg_popup itself.

Sources are `xdg_surface.get_popup` and the `xdg_popup` interface description.
Create base A, then send `A.get_popup(new, A, pos)` with a complete positioner.
sway completes the roundtrip without error or a popup event. This exercises
construction, before the separate mapping precondition applies.
[Self-parent program](../targeted/self-parent.wlfz)

A descendant constructor needs two bases. Send `B.get_popup(newB, A, pos)`
while A lacks a role, then `A.get_popup(newA, B, pos)`. The first request is
already a [roleless-parent case](#rolelessparent). sway rejected it with
`xdg_wm_base:3` and `a popup parent must have a role`, so the run did not reach
the descendant constructor on a surviving connection.
[Descendant-parent program](../targeted/descendant-parent.wlfz)

Both sequences would create cycles in the object graph under a reading that
admits both constructors and checks the mapped-parent precondition only at
mapping time. They are counterexamples to deriving a forest of **constructed**
objects from the mapping rule alone. The model stops at either open constructor
instead of granting a cyclic edge. Require the non-null parent at construction
to have a live toplevel or popup role and forbid the new popup's own surface and
any descendant as parent, with `invalid_popup_parent`. The task identifies
wlroots `c2d20149` as a post-build change that rejects cyclic parents.

### `rolelessParent`

> A role must be assigned before any other requests are made to the
> xdg_surface object.

Source is the `xdg_surface` interface description. The wording covers the
request receiver. The `get_popup` parent argument is also an `xdg_surface`.
Call `B.get_popup(newB, A, pos)` when A never had a role, or when A's
toplevel object was destroyed while A's base is still live. sway reports
`xdg_wm_base:3` in the first case and completes both roundtrips silently
in the second. State whether the argument needs a live role object or just
a role previously assigned to the surface.
[Never assigned](../targeted/roleless-parent.wlfz) · [Role object destroyed](../targeted/destroyed-role-parent.wlfz)

### `missingParent`

> If null is passed as a parent, a parent surface must be specified using
> some other protocol, before committing the initial state.

Source is `xdg_surface.get_popup`. Construct a null-parent popup and make its
first empty commit without supplying an extension parent. sway sends
`xdg_surface:1` (`not_constructed`) with `xdg_popup has no parent`. The text
sets a deadline for specifying the parent. Name the receiver and error code
when the deadline is missed.
[Program](../targeted/missing-parent.wlfz)

### `unmappedParent`

> The parent of an xdg_popup must be mapped (see the xdg_surface
> description) before the xdg_popup itself.

Source is the `xdg_popup` interface description. Map a toplevel, construct
popup P without mapping it, then construct its child Q. Configure and
acknowledge Q and commit a non-null buffer to Q. sway sent Q's initial
`xdg_popup.configure` and `xdg_surface.configure` and accepted the buffered
commit through both roundtrips. The trace does not establish whether Q was
mapped or visible. Specify whether an early buffered commit is rejected,
deferred, or accepted with mapping inhibited.
[Program](../targeted/unmapped-popup-parent.wlfz)

With an unmapped **toplevel** parent, sway also withholds the child's initial
configure after an empty commit, which is a separate prediction from the
buffered commit and is recorded in [D9 in the divergence report](../divergences/xdg-shell.md#d9-initial-configure-under-an-unmapped-toplevel).

### `parentEnds`

> This request destroys the role surface and unmaps the surface;
> see "Unmapping" behavior in interface section for details.

> The parent of an xdg_popup must be mapped (see the xdg_surface
> description) before the xdg_popup itself.

Sources are `xdg_toplevel.destroy` and the `xdg_popup` interface description.
Map a toplevel and a popup under it. Destroy the toplevel role object or
unmap it with a null buffer commit. In both runs sway sent the child's
`popup_done` and allowed roundtrips. The text names the child's mapping
precondition without describing what parent teardown does to the child.
The model also treats a grab whose stored parent role resource has gone
away as open. Replay stops at the earlier teardown when it still has a
live child. Specify child dismissal and its order, and how requests with
the old parent are handled.
[Destroy](../targeted/parent-teardown.wlfz) · [Unmap](../targeted/parent-unmap.wlfz)

## Grabs

### `grabAgain`

> This request makes the created popup take an explicit grab.

Source is `xdg_popup.grab`. Map T, get a `wl_keyboard.key` press serial,
create popup P under T, then send P two grabs using that serial with a
roundtrip after each, before P's initial commit. The serial was received
and both requests ran. sway completed the roundtrips without error or
`popup_done`. There is no wire event that confirms the first grab was taken
or explains the effect of the second. Specify whether repeating the
request is idempotent, invalid, or replaces the existing grab.
[Program](../targeted/grab-repeat-key.wlfz)

### `grabNotTop`

> If the parent is another xdg_popup it means that the popups are nested,
> with this popup now being the topmost popup.

> If the topmost grabbing popup is destroyed, the grab will be returned
> to the parent of the popup, if that parent previously had an explicit grab.

Source is `xdg_popup.grab`. Under mapped T, create P and request a grab with
a real key-press serial, then create sibling Q and request the same seat
using that serial. sway completes both roundtrips without error, configure
or `popup_done` for either popup. The trace does not confirm both grabs.
In a second sequence, create P and its child Q, then ask P for a grab.
sway reports `xdg_wm_base:2` with `xdg_popup was not created on the topmost
popup`. That second probe uses serial 0, adding an invalid-serial condition.
[Sibling branch](../targeted/grab-sibling-key.wlfz) · [Existing descendant](../targeted/grab-with-child.wlfz)

The model also uses this gap when a parent holds its grab on another seat,
or when a nested grab's parent is not the seat's current grabbing head.
These variants share the unspecified choice of how to reconcile a request
with the existing stack. The two runs above exercise the sibling and
existing-descendant cases. The text permits a client to ask for two sibling
grabs under T with fresh input serials on the same seat. If both were
granted while the earlier grab remained active, P and Q would be
incomparable. Neither the grab parent rule nor the topmost keyboard-focus
rule specifies that granting Q ends P's grab. That is the counterexample
to inferring a single per-seat chain. To make the property mandatory,
permit a new grab only on a direct child of the seat's current grabbing
head while its stack is nonempty, and specify the denial or error for
other requests and the same-seat requirement for nested grabs.

### `noParentGrab`

> If the parent is a popup that did not take an explicit grab, an error
> will be raised.

Source is `xdg_popup.grab`. Map a nongrabbing popup P under T, create child Q
under P, and ask Q to grab using a previously received key-press serial.
sway completed both roundtrips without an error or Q's `popup_done`.
The XML requires an error but does not name its interface or code. This
run's missing error is a [deviation](../divergences/xdg-shell.md#d4-child-grab-without-a-parent-grab).
[Program](../targeted/grab-child-key.wlfz)

### `nullParentGrab`

> The parent of a grabbing popup must either be an xdg_toplevel surface
> or another xdg_popup with an explicit grab.

Source is `xdg_popup.grab`. Create a null-parent popup and request a grab
before supplying an extension parent or committing. sway completes two
roundtrips with no error or `popup_done`. This short probe uses serial 0.
Specify whether the extension parent must be supplied before any grab,
and the response to an early grab.
[Program](../targeted/null-parent-grab.wlfz)

### `invalidGrabSerial`

> This request must be used in response to some sort of user action like a
> button press, key press, or touch down event. The serial number of the
> event should be passed as 'serial'.

Source is `xdg_popup.grab`. Map a toplevel, create its popup, then grab with
serial 0 and no input event. sway completes two roundtrips without error
or `popup_done`. The text says a denied grab immediately dismisses the
popup and leaves open whether ignoring an invalid serial is a denial.
Specify whether invalid, stale, reused and other-seat serials must trigger
denial with `popup_done`, a protocol error, or can be ignored.
[Program](../targeted/grab-stale-serial.wlfz)

## Popup configuration

### `repositionUnmapped`

> Reposition an already-mapped popup.

Source is `xdg_popup.reposition`. Map T, construct its popup P, send P's
initial empty commit and `reposition(pos, 7)` without mapping P. sway
sends the initial configure and then `repositioned(7)` followed by
`xdg_popup.configure` and `xdg_surface.configure`. The text does not
give a response for violating the mapped precondition. Say whether to
defer, ignore, or raise an error.
[Program](../targeted/reposition-before-map.wlfz)

### `dismissedPopup`

> The popup_done event is sent out when a popup is dismissed by the
> compositor. The client should destroy the xdg_popup object at this
> point.

Source is `xdg_popup.popup_done`. After mapping a popup, click outside to
receive `popup_done`. In separate runs, send `wl_surface.commit`,
`xdg_popup.grab`, or `xdg_popup.reposition` before destroying it. sway
completes the roundtrips without further popup events or errors. The
grab probe passes serial 0. The same post-dismissal requests also complete
after [parent teardown](../targeted/dismissed-requests.wlfz).
Specify whether the role object becomes inert until its destructor and
whether commits on its underlying `wl_surface` can start another
configuration.
[Commit](../targeted/clicked-away-commit.wlfz) · [Grab](../targeted/clicked-away-grab.wlfz) · [Reposition](../targeted/clicked-away-reposition.wlfz)

### `degenerateAnchor`

> For an xdg_positioner object to be considered complete, it must have a
> non-zero size set by set_size, and a non-zero anchor rectangle set by
> set_anchor_rect.

Source is the `xdg_positioner` interface description. With a positive
positioner size, set its anchor rectangle to `10×0` and call
`get_popup`. sway completes the roundtrips silently. With `0×0` it
rejects construction with `xdg_wm_base:5` (`invalid_positioner`).
Use a `1×0` anchor to reposition a mapped popup and sway sends
`repositioned(41)` and both configures. Say whether “non-zero” means
positive area or at least one nonzero dimension. The model requires the
specified error for `0×0` and leaves the one-zero-dimension case open.
[Construct](../targeted/zero-height-anchor.wlfz) · [Zero-by-zero control](../targeted/zero-anchor.wlfz) · [Reposition](../targeted/reposition-degenerate-anchor.wlfz)

### `popupReconfigure`

> A newly-unmapped surface is considered to have met condition (1) out
> of the 3 required conditions for mapping a surface if its role surface
> has not been destroyed, i.e. the client must perform the initial commit
> again before attaching a buffer.

> For version 2 or older, the configure event for an xdg_popup is only
> ever sent once for the initial configuration. Starting with version 3,
> it may be sent again if the popup is setup with an xdg_positioner with
> set_reactive requested, or in response to xdg_popup.reposition requests.

Sources are the `xdg_surface` interface description and
`xdg_popup.configure`. Map a nonreactive popup, unmap with a null-buffer
commit, then make a second empty commit while retaining the role object.
sway sends a second `xdg_popup.configure` and `xdg_surface.configure`
at versions 2 and 5. The generic rule calls for repeating the initial
handshake. The role text leaves its interaction with that handshake
unclear, in particular whether “once” is per role object or per map
cycle. State which role events accompany the required base configure
when a popup is reinitialized.
[Version 2](../targeted/popup-remap-v2.wlfz) · [Version 5](../targeted/popup-remap.wlfz)

### `invalidAnchorValue` and `unknownConstraintBits`

`set_anchor` takes an anchor enum and `set_constraint_adjustment` takes a bitmask. Neither description specifies the response to an undefined value. The recording for `00868` reports `xdg_positioner.invalid_input` for anchor 42 on c0 and mask 999 on c2. The same archive provides the explicit `set_gravity` invalid-input control on c1. The checker keeps the first two as inconclusive and predicts the error the XML names for gravity.
[Program](../programs-all/00868.wlfz) · [Recording](../runs/pilot/programs-all/00868/repro.log) · [Positioner XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L205)

## Toplevel parents and placement hints

`xdg_toplevel.set_parent` says both “Setting a parent which is not mapped
is equivalent to setting a null parent” and “the parent must be different
from the child toplevel, otherwise the invalid_parent protocol error is
raised.” The model does not order the two clauses for an unmapped self
parent. The `unmapped-self` probe records `xdg_toplevel:1` twice; the
XML does not say whether to test the supplied parent or the effective
null parent in this overlap. The mapped self and mapped descendant probes
exclude the overlap. A descendant can only have ancestors reached through
mapped targets; an unmapped caller can still name a mapped parent.
[XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L663) ·
[Probes](../targeted/xdg-parent/) ·
[Run A](../runs/c4/parent-a/targeted/xdg-parent/unmapped-self/repro.log) ·
[Run B](../runs/c4/parent-b/targeted/xdg-parent/unmapped-self/repro.log)

`xdg_positioner.set_parent_configure` says the compositor “may use this
information together with set_parent_size” and names no error for a
foreign, stale or invented serial. The stored hint does not acknowledge
or consume any configure. The parent is not even specified until the
positioner is used. The checker does not infer geometry or an error from
the hint, or enforce visual stacking based on the toplevel parent graph.
The version-2 control deliberately uses a raw opcode; it tests the wire
method gate, not configure-serial validity.
[XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L397)
