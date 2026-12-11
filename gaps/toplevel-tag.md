# XDG toplevel tag clause audit

The manager has no child or event. Its two setters address an existing `xdg_toplevel` from XDG shell and record the last string submitted for that incarnation. They accept requests before the initial commit and after it. Destroying the manager leaves that metadata alone. An accepted `xdg_toplevel.destroy` clears the retired incarnation from the projection, leaving other toplevels untouched. A later `get_toplevel` creates a fresh incarnation even when it reuses the same surface or wire number. This lifecycle concerns the live request state. The XML deliberately leaves persistent window identification, conflict handling and the actual use of metadata to the compositor. [Manager and setters XML](../../../protocols/wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml#L26) · [XDG destructor](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L649)

## Empty strings

The XML requires tags to be suitable for configuration files and recommends translated descriptions. It gives no tag grammar or length and no meaning for empty tag or description strings. In [04247](../programs-all/04247.wlfz), two empty tags for a live toplevel at operations 26 and 27 complete the roundtrip at operation 29. This also happens with a single empty tag in [01590](../programs-all/01590.wlfz). A setter with an empty description in [03825](../programs-all/03825.wlfz) reaches its next roundtrip, although another description was sent before that fence. These records establish processing without a terminal error. The protocol has no event that reveals whether emptiness clears the current metadata, is retained as a value, or has no effect. The model keeps the literal submitted text as request evidence, with no assumption about policy or display. [Tag XML](../../../protocols/wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml#L48) · [Description XML](../../../protocols/wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml#L69)

## Overlap and lifecycle proofs

The three argument clauses share one dispatch point. `setterPartition` proves exactly one enabled clause for every context, and therefore also for every reachable context. No precedence is needed.

| Clause pair | Reason they cannot overlap |
| --- | --- |
| Invalid toplevel and tag setter | The target cannot be both absent or ill-typed and live with the required interface. |
| Invalid toplevel and description setter | The same liveness test partitions the target states. |
| Tag setter and description setter | The typed requests address different fields. |

The bind and destructor have different request kinds and phases. `tagFramesDescription` and `descriptionFramesTag` check the independent writes. `duplicateTagsAcrossManagers` constructs two live XDG toplevels, gives them the same tag from different manager instances, and destroys one manager. Both strings remain associated with their original toplevels. `toplevelRetirementLifecycle` then destroys one toplevel, checks the peer's metadata and proves that the surviving manager rejects a reference to the retired toplevel. `duplicateTagDoesNotAdmitWrongInterface` checks a live XDG base passed instead of its toplevel role object. The replay sample [03414](../programs-all/03414.wlfz) contains this wrong-type call, which the harness skipped before sending. The rejection is therefore a model result. [Lean proofs](../model/Wayland/Proto/ToplevelTagInvariants.lean) · [Recording](../runs/pilot/programs-all/03414/repro.log)
