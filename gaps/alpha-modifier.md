# Alpha modifier v1 gaps

The model tracks a one-to-one association between each alpha-modifier object and its surface incarnation. The multiplier is an exact unsigned 32-bit value. It starts at `UINT32_MAX` and is shared with the surface commit mechanism. Destroying the modifier stages `UINT32_MAX` while removing the association. The live surface's previous value remains current until the appropriate commit applies the pending reset. A manager destructor can run while its modifier objects are still usable. [Protocol XML](../../../protocols/wayland-protocols/staging/alpha-modifier/alpha-modifier-v1.xml) · [Model](../model/Wayland/Proto/AlphaModifier.lean)

## Overlaps and lifetime

| Clauses at one request | Result | Proof |
| --- | --- | --- |
| `get_surface.already_constructed` and `get_surface.associate` | The guards test complementary conditions for a valid surface and fresh object ID. The first guard rejects another manager's attempt as well. | `constructorPartition`, `anotherManagerCannotDuplicate` |
| `request.no_surface`, `set_multiplier.pending`, and `destroy.reset_pending` | For a known association, target liveness separates the fatal error from both success effects. The two success effects have disjoint request constructors. | `modifierPartition`, `orphanRejectsBothOperations` |
| Modifier destruction followed by replacement | The new live object inherits the surface's current multiplier and the reset remains pending. This sequence does not require the previous manager to remain live. | `lifetimeAndResetReachable` |
| Synchronized child commit and later write | Parent commit applies the cached multiplier while leaving the later uncommitted multiplier pending on the child. The witness uses real alpha and subsurface requests and the composed post-request hook. | `synchronizedCommitSnapshotsMultiplier` |

Generic receiver and argument validation runs before these clause groups. No protocol-specific error precedence edge is needed. The role assignment is unchanged by the add-on. [Proofs](../model/Wayland/Proto/AlphaModifierInvariants.lean)

## Compositor blending space

The XML leaves the exact meaning of the multiplier in a renderer's blending space open unless another extension specifies that space. The archive proves request processing and includes a half-scale factor of 2,147,483,648, but it contains no corresponding pixel samples. The model tracks the surface property's numeric application point. [Protocol XML](../../../protocols/wayland-protocols/staging/alpha-modifier/alpha-modifier-v1.xml) · [Example program](../programs-all/00591.wlfz)
