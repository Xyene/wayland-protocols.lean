# Fractional-scale gaps

The model covers the manager and add-on at version 1. It stores an exact
preferred-scale numerator with denominator 120, keyed by the add-on's
incarnation. A scale association belongs to a core surface incarnation
across manager binds. It grants no surface role. The shared surface table
supplies parent liveness, while the add-on remains available for its own
destructor after a surface or manager is retired. [Protocol XML](../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml)

## Constructor overlap

`constructorPartition` proves that the construction and
`fractional_scale_exists` clauses are mutually exclusive and exhaustive on
typed, live arguments. The guards query the same surface association across
all manager binds. `duplicateAcrossManagers` supplies a reachable prefix
and checks the full error identity on the second manager. The receiver and
typed argument checks run in the shared validation phases. There is no
precedence edge between protocol state clauses. [Invariants](../model/Wayland/Proto/FractionalScaleInvariants.lean)

The other request clauses have disjoint receiver or opcode applicability.
An observed preferred-scale transition requires a live add-on and, in the
covered projection, a live associated surface. The child destructor
removes its association and resets the suggestion. `orphanCanBeDestroyed`
checks the order manager, surface, then add-on. `recreateAfterChildDestroy`
checks that retiring an add-on releases its live surface for a new
association. [Lifecycle probe](../targeted/surface-timing/fractional-lifetime.wlfz)

## Underlying surface retirement

The child destructor says, “When this object is destroyed, preferred_scale
events will no longer be sent.” The XML gives no corresponding rule for
destruction of the underlying `wl_surface` while the add-on remains live.
The archived lifecycle probe confirms the client can still destroy the
add-on after retiring its manager and surface. Its two syncs follow the
last destructor, so there is no observed interval bounded by a sync while
the surface is retired and the add-on is still live.

The model accepts the orphan's destructor. Replay treats a later
suggestion after the surface retirement as inconclusive when scheduling
cannot place the send earlier. This leaves event delivery timing and the
status of any pending suggestion at parent retirement open. [Lifecycle recording](../runs/surface-timing/targeted/surface-timing/fractional-lifetime/repro.log) · [Child destructor XML](../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L85)

## Suggestion domain and timing

The XML describes a suggestion whose numerator is a wire `uint` and whose
denominator is 120. It supplies no positive lower bound, initial delivery
deadline, or explicit requirement to suppress a repeated numerator. The
model preserves any wire numerator and leaves the compositor's choice and
timing open. The archived inputs contain positive values 120, 150, 180 and
240. [Event XML](../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L92)

## Buffer setup and rounding

The description explains client buffer setup through `wp_viewport` and
says the `wl_surface` buffer scale “should remain set to 1.” The
fractional-scale checker treats the preferred scale as advice and leaves
the actual buffer geometry and viewport requests to the corresponding
models. The XML specifies halfway-away-from-zero size rounding for
toplevels and expressly leaves subsurface position and size rounding
undefined. [Protocol description](../../../protocols/wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml#L28)
