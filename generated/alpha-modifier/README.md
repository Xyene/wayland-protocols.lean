# Alpha modifier conformance controls

Full coverage remains 6 of 6 clauses. Six new positive controls recorded
`compositor ok`, completed every operation, and replayed consistently
with the composed model. The four clause-named programs also show full
effect evidence at the marked operation.
[Combined replay](../../runs/phase4/alpha-modifier/replay.tsv)

| Program | Observed lifecycle |
| --- | --- |
| [Construct a modifier](wp_alpha_modifier_v1.get_surface.associate.wlfz) | A new modifier associates with a live surface at op 5. Both objects are retired in dependency order. |
| [Destroy the manager](wp_alpha_modifier_v1.destroy.keep_children.wlfz) | The manager is destroyed at op 6. Its surviving child stages the midpoint at op 8 and the surface commit completes at op 10. |
| [Destroy and replace the modifier](wp_alpha_modifier_surface_v1.destroy.reset_pending.wlfz) | A committed midpoint precedes the destructor at op 8. The same manager creates a replacement at op 10 before the commit applying the reset. A later write on the replacement also completes. |
| [Opacity on ARGB](wp_alpha_modifier_surface_v1.set_multiplier.pending.wlfz) | The client commits an alpha-bearing SHM buffer, then stages and commits unsigned factors 0, 2,147,483,648 and 4,294,967,295. All three writes earn effect coverage. |
| [Opacity on XRGB](control-opacity-on-xrgb.wlfz) | The same sequence runs with an XRGB buffer. Each opacity program receives four frame callbacks, including the initial frame and one after each factor change. |
| [Synchronized child](control-synchronized-child-commit.wlfz) | A child commit queues the midpoint, followed by an uncommitted zero write. A parent commit completes at op 13. The next child and parent commits apply the second value, and a final pair applies the reset after the modifier is destroyed. |

The two SHM controls observe the request arguments and completed commits.
The callbacks are scheduling evidence. The recorder supplies no captured
pixel values, so the comparison leaves the renderer's blending space
open.

The existing model proves that staging preserves the effective value and
that committing applies the pending factor. Both declarations depend on
`[propext]`. The reachable reset and synchronized-child snapshots use
`[propext, Classical.choice, Quot.sound]`. The synchronized snapshot has
the current multiplier from the cached child commit and the later,
uncommitted factor still pending.
[Model proofs](../../model/Wayland/Proto/AlphaModifierInvariants.lean) ·
[Axiom output](../../runs/phase4/alpha-modifier/axioms.txt) ·
[Prior gap evidence](../../gaps/alpha-modifier.md) ·
[Protocol XML](../../../../protocols/wayland-protocols/staging/alpha-modifier/alpha-modifier-v1.xml)
