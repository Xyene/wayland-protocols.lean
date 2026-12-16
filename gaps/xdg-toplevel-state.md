# XDG toplevel window-state projection

The fullscreen and maximize setters and unsetters each promise a
configure. Replay can match the toplevel/base configure pair after a
supported request. Policy, output preference, restored geometry and
visual presentation are not predicted. Replay does not equate a sync or
finite trace end with a deadline for a deferred configure, and does not
assume a fixed one-to-one delivery count for a burst. The XML does not
explicitly say when pending window-state replies may be coalesced. In
particular it is the *client* that can discard all but the last configure.
The model does not add a supersession edge under that clause.
[XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L559)

An initial empty commit has its own configure obligation. Requests before
that commit can be reflected in the initial configure; the projection
does not require a separate configure for them. An already-delivered
initial configure cannot pay a later request. In the configured but
never-mapped interval the XML does not give a completion boundary. Sway
did not send another configure after [this request](../targeted/xdg-state/after-initial-configure.wlfz)
(op 14), through both [A](../runs/c4/state-a/targeted/xdg-state/after-initial-configure/repro.log)
and [B](../runs/c4/state-b/targeted/xdg-state/after-initial-configure/repro.log).
Its fullscreen request listener is installed at map, so later mapping
can still apply the intent. This is not a standalone timeout finding.
[XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L433)

The recorder only prints the byte length of `states` and
`wm_capabilities`. Replay checks initial capability-event order on v5+,
nonnegative configure dimensions and the known-empty capability case.
It cannot check same-state maximize payloads, prove nonempty array
membership, or tell that an unsolicited configure was caused by an
unsupported request. Capability deliveries annotate a role incarnation;
replay checks the evidence at the base configure rather than opening
another window for hidden request processing at each advertisement.
Capability delivery alone does not establish resource lifetime or pay a
configure obligation. The v5+ optional-response branch for unknown
membership is not positive evidence of a capability. The source-backed
findings use repeated isolated controls, not a replay timeout.
[Findings](../divergences/xdg-toplevel-state.md)

`show_window_menu` needs a user action. The recorder can establish that
it delivered a press serial from the named seat, but absence is not proof
of misuse. The XML does not specify the server's response to a stale or
invented serial, or guarantee a menu. `set_minimized` has no observable
state or response requirement. Neither request incurs configure debt.
[XML](../../../protocols/wayland-protocols/stable/xdg-shell/xdg-shell.xml#L731)
