# Keyboard shortcuts inhibition conformance controls

Four headless programs completed every operation with `compositor ok`
and replayed as consistent. Four extra trials repeated the two retirement
controls. The protocol retains full evidence for 6 of 6 modeled clauses.
[Combined replay](../../runs/phase4/keyboard-shortcuts-inhibit/replay.tsv)

| Program | Recorded behavior | Client time |
| --- | --- | ---: |
| [Lifetime and replacement](control-lifetime-and-replacement.wlfz) | The first inhibitor survives retirement of its manager and seat proxy. Destroying that child frees the pair and a second manager can replace it for the same logical seat. The replacement stays destroyable after the surface is destroyed. [Recording](../../runs/phase4/keyboard-shortcuts-inhibit/control-lifetime-and-replacement/repro.log) | 4 ms |
| [Focus and authorization notices](control-focus-and-authorization-notices.wlfz) | The first inhibitor gets `active` at op 27. Keyboard focus moves away at op 37 and returns at op 39 with no intervening inhibitor notice. Unmapping the focused surface at op 41 changes focus silently at op 42. A second inhibitor gets `active` at op 44, and explicit seat-wide withdrawal sends `inactive` to both at op 46. [Recording](../../runs/phase4/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices/repro.log) | 13 ms |
| [Retire inhibitor first](control-child-retirement-notice.wlfz) | The initial grant arrives at op 6. Retiring the inhibitor before its surface leaves only that grant in all three trials. [Recording](../../runs/phase4/keyboard-shortcuts-inhibit/control-child-retirement-notice/repro.log) | 2 ms |
| [Retire surface first](control-surface-retirement-notice.wlfz) | The initial grant arrives at op 6. Two barriers precede the surface destructor at op 8. All three trials deliver `inactive` at the next barrier op 9. [Recording](../../runs/phase4/keyboard-shortcuts-inhibit/control-surface-retirement-notice/repro.log) | 2 ms |

The XML says “the compositor will restore its own keyboard shortcuts but
no ‘inactive’ event is emitted in this case” for surface destruction,
unmapping and keyboard focus loss. The retirement pair reproducibly links
delivery of the notice to the first barrier after surface destruction.
The consistent replay places the withdrawal before the compositor's
hidden processing of the destructor. The client-side log establishes
delivery order, leaving the causal attribution of the notice open.
[XML](../../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L108)
· [Surface-first repeats](../../runs/phase4/keyboard-shortcuts-inhibit/repeats/control-surface-retirement-notice/)
· [Inhibitor-first repeats](../../runs/phase4/keyboard-shortcuts-inhibit/repeats/control-child-retirement-notice/)

The focus-return recording establishes that no new authorization notice
was delivered during the observed refocus. The model separates the
last explicit authorization from effective inhibition. Actual keyboard
shortcut routing and the disposition of a duplicate association during
explicit withdrawal remain open.
[Gap audit](../../gaps/keyboard-shortcuts-inhibit.md)
· [Model invariants](../../model/Wayland/Proto/KeyboardShortcutsInhibitInvariants.lean)

Each trial used `tools/run-program.sh` and the combined
`replay --coverage` executable. There were zero divergent verdicts,
skipped operations, failed control commands or abnormal summaries.

## Named gaps without programs

- `constructorOverlap`: unreachable overlap: `duplicateInhibitor` (`hasPair`) and `createInhibitor` (`!hasPair`) are complementary.

