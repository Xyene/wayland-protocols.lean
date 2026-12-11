# Decoration protocol gaps

The model uses `zxdg_decoration_manager_v1` version 2 XML and its
version-1 preconditions, plus the version-1 KDE server decoration XML.
XDG decoration shares accepted surface lifecycle and acknowledgement
with XDG shell. A configure offers a mode and a later acknowledged
surface commit applies it. The checker tracks that state from protocol
messages. Window borders are outside the recorded interface.
[XDG decoration XML](../../../protocols/wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml) · [KDE XML](../../../protocols/wlroots/server-decoration.xml)

## Error identity and overlaps

- **Buffered version-1 constructor.** “For objects of version 1, creating an xdg_toplevel_decoration from an xdg_toplevel which has a buffer attached or committed is a client error”. The named decoration error describes a buffer before configure. The XML leaves the reporting incarnation open when the requested decoration does not exist. The archived run identifies the manager, where code 0 is undefined. The version-2 control completes the same sequence and receives a decoration configure. [Version 1](../runs/decoration/targeted/decoration/xdg-buffered-v1/repro.log) · [Version 2](../runs/decoration/targeted/decoration/xdg-buffered-v2/repro.log)
- **Duplicate and buffer.** The same constructor can target a mapped toplevel with a live version-1 decoration. The distinct clauses for the duplicate and buffer require errors, and the XML gives no priority or common reporting identity. The constructor represents this as a terminal gap with both clauses enabled. The two archived controls exercise the individual conditions. [Duplicate control](../runs/decoration/targeted/decoration/xdg-duplicate/repro.log) · [Buffer control](../runs/decoration/targeted/decoration/xdg-buffered-v1/repro.log)
- **Early non-null attach across XDG protocols.** Before the initial configure, both shell and version-1 decoration require an error. The clauses prescribe `xdg_surface.unconfigured_buffer` and `zxdg_toplevel_decoration_v1.unconfigured_buffer`, respectively. The composed state has a required error with open identity. The archived probe completes two roundtrips without any error. The null-attachment control completes its roundtrips too. Whether an early null attachment counts as manipulating a buffer remains open. [Non-null recording](../runs/decoration/targeted/decoration/xdg-attach-v1/repro.log) · [Null control](../runs/decoration/targeted/decoration/xdg-attach-null-v1/repro.log)
- **Repeated XDG preference.** The sentence requiring clients to prevent configure loops limits successive identical `set_mode` calls, and leaves the server response and error identity open. The archived request with the same mode receives a new base configure. The XML also supplies no deadline for the configure after a mode request or an unset request, so an outstanding configure alone leaves a finite prefix admissible. [Repeated request](../runs/decoration/targeted/decoration/xdg-same-mode/repro.log)

The checked overlaps cover decoration construction, shared early
attachment, and KDE request mode. An early attachment with an invalid
core offset could also present competing buffer and offset requirements.
Destroying a decorated toplevel with a live popup could combine the
decoration orphan check with the shell's popup lifetime conditions. Those
compound cases remain open for a shared proof and independent controls.

## KDE request interpretation

- **Out-of-range mode.** The enum documents modes 0, 1 and 2. The request and response carry plain unsigned integers, and the text says the server acknowledges a request with the same mode. Mode 3 is echoed by the server. The XML leaves open whether other values require an error or can be echoed or ignored. [Recording](../runs/decoration/targeted/decoration/kde-invalid-mode/repro.log)
- **Duplicate creation.** The constructor explains what a decoration indicates about client support. The XML supplies no exclusivity or priority rule for resources attached to the same surface. The recorded second object receives its own initial mode event. [Recording](../runs/decoration/targeted/decoration/kde-duplicate/repro.log)
- **Surface lifetime.** The `release` destructor does not mention surface destruction. One recording destroys the surface, sends the surviving decoration a mode request, and later releases the decoration. The wire exchange shows no new mode before the synchronization barriers. The XML leaves effects on a retired surface and the object's lifetime open. An invalid mode on that orphaned resource can independently enable both ambiguous conditions. [Recording](../runs/decoration/targeted/decoration/kde-parent-destroy/repro.log)
- **Concurrent XDG and KDE decoration.** The KDE protocol says the requested mode is acknowledged with a matching event. XDG decoration allows the compositor to select another mode. The two specifications give no cross-protocol precedence when both resources refer to the same surface. The coexistence recording receives KDE mode 1 after previously receiving XDG decoration mode 2, then receives an XDG surface configure. The visible decoration policy cannot be determined from these messages. [Recording](../runs/decoration/targeted/decoration/kde-xdg-coexist/repro.log)
