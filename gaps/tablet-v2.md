# Tablet v2 specification gaps

The cursor overlap proofs build a legal model prefix with a tablet, two
tools on one seat, a focus surface, and a cursor surface. The first tool
enters with serial 21 and claims the cursor. The second tool targets the same
cursor in three reachable states described below. These are model witnesses.
The archived headless recordings have zero tablet, tool or pad announcements.
[Model witnesses](../model/Wayland/Proto/TabletV2Invariants.lean) · [Replay evidence](../divergences/tablet-v2.md)

## Cursor checks and effect ordering

| Enabled state clauses | Checked result |
| --- | --- |
| Tool ineligible and stale-serial check | Disjoint by `inactiveAndSerialDisjoint`. The serial check belongs to an eligible request. |
| Tool ineligible and conflicting role | Reachable before the second tool enters proximity. `idleCursorRoleOverlapReachable` also exercises the sharing language. |
| Eligible tool, stale serial and conflicting role | Reachable after the second tool enters with serial 22 and sends serial 21. `staleCursorRoleOverlapReachable` also exercises the sharing language. |
| Eligible tool, current serial, conflicting role and sharing language | Reachable for the second tool with serial 22. `sharedCursorOverlapReachable` checks the open disposition. |

The cursor effect guard requires eligibility, the current tool serial and a
compatible permanent role. The state phase considers restrictions together and
introduces no precedence edges. The current and obsolete axis feedback
serials are disjoint by `axisFeedbackGuardsDisjoint`.

### Inactive cursor and a conflicting role

> This request only takes effect if the tool is in proximity of one of the requesting client's surfaces or the surface parameter is the current pointer surface.

The cursor request also mandates a role error for an already roled surface.
When neither proximity nor the current-cursor exception applies, the text
leaves error checking outside the scope of “takes effect” open. The model
records `tabletV2.inactiveCursorRoleCheck` if both restrictions apply.
[Tablet XML](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L208)

### Stale proximity serial and a conflicting role

The serial argument is labelled “serial of the proximity_in event”. A second
request can supply a serial from a different tool, a previous proximity,
or an unrelated event. The disposition of a bad serial is unspecified.
If the target also has an incompatible role, the text leaves the order of
these checks open. The model records `tabletV2.cursorSerial` for the isolated
serial question and `tabletV2.cursorSerialAndRole` for the overlap.
[Tablet XML](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L208)

### Sharing a cursor across tools or with a mouse

> This cursor surface may be the same as the mouse cursor, and it may be the same across tools but it is possible to be more fine-grained.

The request-level wording says “A surface may only ever be used as the cursor
surface for one zwp_tablet_tool_v2” and raises an error for a different
tool or another role. The two passages leave unclear whether sharing refers
to one `wl_surface` incarnation or reuse of cursor content on individual
surfaces. `tabletV2.cursorSharing` represents the disposition under that
ambiguity. The accepted transitions keep permanent per-tool role identities.
[Protocol overview](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L95) · [Cursor request](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L235)

## Version 2 pad removal

> When this event is received, the client must destroy all rings, strips and groups that were offered by this pad, and issue zwp_tablet_pad_v2.destroy the pad itself.

Dials were introduced at version 2 and have their own destructor. The
removal sentence leaves dials out of the ordered list. The resource
destructors keep child resources available for separate destruction.
[Pad removal](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L1212) · [Dial destructor](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L1258)

## Observation boundaries

The recording prints the byte size of the group button array. The model can
check pad button indices against the announced count and propagate mode
serials to group axes. Checking the group ownership of an individual button
and choosing a way to display its optional feedback require more evidence.
The model permits an ignored pad-button feedback request.

The protocol couples a group mode notification to a pad enter, with no
fixed completion fence in the XML. Capture can end before a mode, tool
frame, or axis frame arrives. The model checks observed frames and their
local order. Tool physical identity, cross-surface button release policy and
cursor input-region contents remain outside the recorded projection.
[Group buttons](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L948) · [Mode switch](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L1015) · [Proximity-out](../../../protocols/wayland-protocols/stable/tablet/tablet-v2.xml#L397)
