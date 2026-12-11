# Idle inhibition conformance

Nine local programs completed every operation with `compositor ok`
and replayed consistently in the composed model. Full coverage rose
from 4/8 to 5/8. Destroying the associated surface at operation 6 and
completing sync 7 credits
`zwp_idle_inhibitor_v1.effect.destroyed_surface`. The original
inhibitor remains live for explicit destruction.
[Destruction control](zwp_idle_inhibitor_v1.effect.destroyed_surface.wlfz)

| Open clause | Observation from the new controls |
| --- | --- |
| `effect.honor_visible_surface` | An input-only timer idles with the mapped inhibitor present. The sensitive timer idles after inhibitor destruction. |
| `effect.hidden_surface` | After confirmed null commits, fresh input-only timers idle and fresh sensitive timers idle after removing the inhibitor. Mapped opaque cover and workspace changes add visibility comparisons. |
| `effect.preexisting_idle_cycle` | The two notices are already idle before creation. Establishing the inhibitor on a mapped surface and mapping it after establishment yield different notification sequences. |

The idle-notify events and known surface lifetimes give comparative
evidence for the two gap keys. The composed replay lacks actual
compositor idle-state and per-output visibility observations, so the
three environmental clauses still lack full evidence.
[Observations and controls](../../divergences/idle-inhibit.md#phase-4-lifecycle-and-idle-notices) ·
[Gap and overlap audit](../../gaps/idle-inhibit.md) ·
[Record summaries](../../runs/phase4/idle-inhibit/record.tsv) ·
[Combined replay](../../runs/phase4/idle-inhibit/replay.tsv)
