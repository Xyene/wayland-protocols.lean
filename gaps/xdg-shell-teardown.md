# XDG teardown

The cleanup scope is the XDG resource table and the explicitly named
core surfaces belonging to the client. Registry, compositor and output
bindings are outside that scope. The cleanup client sends only
destructors while the connection is live. Permanent role history
persists, and wire-ID reclamation through `delete_id` is a separate
transport property. The planner chooses a legal destructor that
strictly lowers the number of resources and backtracks when a choice
has no cleanup suffix. `plan_sound` verifies every returned plan, and
`popup_cleanup` checks a reachable state that owns a popup, toplevel,
two bases, two positioners, two core surfaces and a manager.

## Reachable blocker in the typed kernel

The unrestricted `XdgShell.Reachable` relation admits an external-role
projection as a core action. Put a toplevel on surface 5, with base 6
and role object 8. Execute `foreignRole 5 none "xdg_toplevel"` on a
foreign receiver. The projection preserves the permanent role and
clears the live role link, leaving the XDG payload for 8 intact.
Destroy 6, 5 and the manager. The only scoped candidate is then
`xdg_toplevel@8.destroy`. It needs base 6 to finish role teardown, but
6 is retired, so the model returns `wl_display.invalid_object`.

`blocked_reachable`, `blocked_has_orphan` and `blocked_no_destructor`
check the prefix, the retired base and the absence of a legal scoped
destructor. The XDG XML says, “An xdg_surface must only be destroyed after its
role object has been destroyed, otherwise a defunct_role_object error is raised.” The generic projection bypasses that
precondition in the typed kernel. The current conformance adapter never
decodes this external action. This blocker therefore applies to the
unrestricted kernel theorem. An XDG wire-only reachability theorem
would need explicit closure over supported request and rely actions.
[Proof](../model/Wayland/Proto/XdgShellTeardown.lean) · [XDG XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L474)

The candidate rank counts live scoped resources. The checker handles
deferred outputs separately, and drops a pending sequence when an
accepted destructor retires its recipient. The planner does not prove
that pending termination or reclamation events have been delivered.
