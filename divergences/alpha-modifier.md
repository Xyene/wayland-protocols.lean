# Alpha modifier v1 replay triage

Found one compositor deviation and one XML gap. The usual scoped replay combined XDG, subsurface, and alpha modifier. It visited all 341 matching archives in 11.84 seconds, with zero tool failures and 374 consistent, 1,055 inconclusive and two divergent connection prefixes. Both divergences also occur in the XDG and subsurface baseline. Ten inconclusive prefixes became consistent. [Replay](../runs/phase3-alpha-modifier-worker/replay.tsv) · [Comparison](../runs/phase3-alpha-modifier-worker/comparison.txt) · [Lean audit](../runs/phase3-alpha-modifier-worker/build.log)

## Destroying a modifier after its surface

`wp_alpha_modifier_surface_v1` says, “Once the wl_surface is destroyed, all request on this object will raise the no_surface error.” The destructor is equivalent to setting `UINT32_MAX`, with the same double-buffered semantics. A modifier object remains addressable after surface destruction so that `no_surface` can be reported on that object. [Protocol XML](../../../protocols/wayland-protocols/staging/alpha-modifier/alpha-modifier-v1.xml)

In `00591`, connection `c0` associates modifier `amw` with surface `w0` at op 35 and destroys the manager at op 75. After a confirmed roundtrip at op 76, the client destroys the XDG role and its base. It then destroys `w0` at op 80, destroys `amw` at op 81, and receives a confirmed roundtrip at op 82. There is no `no_surface` error. `04365` independently executes the same lifetime sequence and also completes the final roundtrip. These are the shortest archived inputs with this sequence, at 83 operations each. The contrasting `00790` destroys a surface, completes a roundtrip, then sends `set_multiplier` to its orphaned modifier. The following roundtrip reports `wp_alpha_modifier_surface_v1.no_surface` with code 0. [00591 program](../programs-all/00591.wlfz) · [00591 recording](../runs/pilot/programs-all/00591/repro.log) · [04365 program](../programs-all/04365.wlfz) · [04365 recording](../runs/pilot/programs-all/04365/repro.log) · [00790 recording](../runs/pilot/programs-all/00790/repro.log)

The ordinary mixed replay reaches a frontier bound or a neighboring unmodeled protocol before these late operations. Both the native and reference checkers return divergence for both archives in a lifetime projection. It retains recorded `c0` synchronization and error evidence, compositor creation requests, surface destruction, and all alpha requests at their original operations. The omitted graphical and XDG observations can neither make `amw` a different incarnation nor change request ordering. In each archive the XDG role object is already destroyed by the time `w0.destroy` is processed. [Projection script](../runs/phase3-alpha-modifier-worker/project-lifetime.py) · [00591 frontier](../runs/phase3-alpha-modifier-worker/orphan-destroy-00591-frontier.tsv) · [00591 reference](../runs/phase3-alpha-modifier-worker/orphan-destroy-00591-reference.tsv) · [04365 frontier](../runs/phase3-alpha-modifier-worker/orphan-destroy-04365-frontier.tsv) · [04365 reference](../runs/phase3-alpha-modifier-worker/orphan-destroy-04365-reference.tsv)

## Recorded coverage

| Clause | Ordinary sweep entries | Additional lifetime evidence |
| --- | ---: | --- |
| `wp_alpha_modifier_v1.get_surface.associate` | 12 | Confirmed constructors before the final fault |
| `wp_alpha_modifier_v1.get_surface.already_constructed` | 1 | `01232` reports manager code 0 |
| `wp_alpha_modifier_v1.destroy.keep_children` | 0 | `00591` op 75 through sync 76 |
| `wp_alpha_modifier_surface_v1.request.no_surface` | 2 | `00790` and `00897` match child code 0 |
| `wp_alpha_modifier_surface_v1.set_multiplier.pending` | 12 | Both input surfaces set several exact factors |
| `wp_alpha_modifier_surface_v1.destroy.reset_pending` | 0 | `00591` op 71 through sync 76 |

Each table count is a coverage row. The destructor witness establishes processing of a valid reset request. The numerical result after commit is modeled and proved. It has no direct render evidence. The unresolved blending-space choice is documented separately. [Gap audit](../gaps/alpha-modifier.md)
