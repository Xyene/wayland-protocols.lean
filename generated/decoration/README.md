# Decoration conformance controls

The 13 headless recordings each report `compositor ok` with every operation
executed and zero skipped operations or protocol errors. The composed checker
returned `consistent` on each complete connection. Each program marks its
zero-based target operation and runs a confirmed roundtrip after it. Cleanup
releases each child before its parent where the protocol prescribes that order.
Connection teardown releases globals without a wire destructor.

## Target observations

The nine clause-named files all have a matching checker effect at the marked
operation. The KDE and XDG event observations below are from the corresponding
recorder output. [Combined replay](../../runs/phase4/decoration/replay.tsv)

| Program | Target | Observation |
| --- | ---: | --- |
| [KDE manager default](org_kde_kwin_server_decoration_manager.bind.default_mode.wlfz) | 1 | The bound manager reports `default_mode(2)` at op 2. |
| [KDE decoration construction](org_kde_kwin_server_decoration_manager.create.initial_mode.wlfz) | 5 | The manager reports default 2 before construction and the decoration reports `mode(2)` at op 6. |
| [KDE request mode](org_kde_kwin_server_decoration.request_mode.acknowledge.wlfz) | 6 | An initial `mode(2)` is followed by `mode(1)` at op 7 after the client requests 1. |
| [KDE release](org_kde_kwin_server_decoration.release.retire.wlfz) | 6 | The decoration release completes through op 7. |
| [XDG manager destruction](zxdg_decoration_manager_v1.destroy.retire_manager.wlfz) | 9 | The surviving child reports its initial mode at op 12 and its subsequent `set_mode` triggers another XDG surface configure at op 15. |
| [XDG decoration construction](zxdg_decoration_manager_v1.get_toplevel_decoration.create.wlfz) | 8 | The first surface commit leads to a decoration configure and a base configure at op 11. The client acknowledges the serial from that base event. |
| [XDG prefer mode](zxdg_toplevel_decoration_v1.set_mode.prefer_mode.wlfz) | 12 | The request completes and the base reports a fresh configure at op 13. |
| [XDG unset mode](zxdg_toplevel_decoration_v1.unset_mode.clear_preference.wlfz) | 13 | The request clears the prior preference and the base reports a fresh configure at op 14. |
| [XDG decoration destruction](zxdg_toplevel_decoration_v1.destroy.defer_client_mode.wlfz) | 12 | Destruction completes through op 13. A following surface commit and the remaining cleanup also complete. The exchange exposes resource lifetime and commit ordering. |

Four controls exercise accepted paths adjacent to documented gaps. The
version-2 constructor follows a configure, acknowledgement, buffer attach and
commit and receives a decoration configure at op 17. The version-1 null
attachment is accepted at op 9 and the following initial commit elicits a
decoration configure at op 12. A KDE decoration release completes after the
surface retires. On a shared KDE/XDG surface, an XDG decoration configure of 2
and the KDE acknowledgement of 1 both appear on the wire. The XML gives no
shared visible decoration policy.
[Buffered v2](control-xdg-buffered-v2.wlfz) ·
[Null attach](control-xdg-null-attach-v1.wlfz) ·
[Release after surface retirement](control-kde-release-after-surface.wlfz) ·
[Coexistence](gap-xdg-kde-coexistence.wlfz) ·
[Decoration gaps](../../gaps/decoration.md)

## Remaining baseline clauses

Full coverage remains 10 of 18. The positive controls add independent
witnesses to nine already covered IDs. The existing orphaned-parent error
has full Phase 3 evidence.

| Clause | Why this batch leaves it open |
| --- | --- |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.already_constructed` | Duplicate construction requires a protocol error. The archived attempt got a different reporting interface from the model; the Phase 3 finding documents the outcome. |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.buffered_v1` | The XML requires an error and leaves its reporting incarnation open when construction fails. The baseline has open-identity evidence. The new version-2 control exercises the supported counterpart. |
| `zxdg_toplevel_decoration_v1.before_configure.unconfigured_buffer` | The documented non-null attach case can enable shell and decoration errors together. The null attach control exercises the accepted counterpart. |
| `zxdg_toplevel_decoration_v1.set_mode.invalid_mode` | This is a rejection rule. The archived control completes its barrier with the invalid mode, as recorded in the Phase 3 finding. |
| `zxdg_toplevel_decoration_v1.set_mode.repeated_mode` | The XML prohibits the client from sending the same preference twice in succession and leaves the server response open. The new set and unset tests exercise distinct preference transitions. |
| `org_kde_kwin_server_decoration_manager.create.duplicate` | The model stops at the unspecified disposition of simultaneous decorations on one surface. |
| `org_kde_kwin_server_decoration.request_mode.dead_surface` | Requesting a policy after the associated surface retires has unspecified effects. The new retirement control exercises release. |
| `org_kde_kwin_server_decoration.request_mode.unknown_mode` | KDE's two wire slots are plain unsigned integers and behavior outside the described mode domain remains open. The new control exercises an in-domain change. |

The documented duplicate-and-buffer, early non-null buffer, and KDE orphan
with out-of-domain mode overlaps have model or Phase 3 evidence. The current
controls use the accepted sides of those conditions.
[Phase 3 findings](../../divergences/decoration.md) ·
[XDG XML](../../../../protocols/wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml) ·
[KDE XML](../../../../protocols/wlroots/server-decoration.xml)
