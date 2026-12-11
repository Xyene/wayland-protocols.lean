# Keyboard shortcuts inhibition gaps

The version 1 manager associates one inhibitor object with a core surface
incarnation and the underlying seat. Multiple bindings of either the seat
or the manager share that association. The protocol adds no surface role.
The child destructor retires its own resource and releases the association.
A compositor's active and inactive notices record its latest authorization
decision. Effective inhibition also requires a live, mapped surface with
keyboard focus on the associated seat. [Protocol XML](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml)

## Overlap and lifecycle

`constructorPartition` proves that creation and `already_inhibited` are
mutually exclusive and exhaustive after receiver and argument validation.
`duplicateAcrossBindings` reaches the error through distinct managers and
distinct bindings of the same seat. `separatePairsCanCoexist` reaches a
second association when either the seat or the surface differs.
`childDestroyReleasesPair` reaches replacement after child destruction.
The two destructor clauses use distinct receivers and the two notice
clauses use disjoint opcodes, as proved by `noticesPartition`. The XML
provides no precedence edge. [Invariants](../model/Wayland/Proto/KeyboardShortcutsInhibitInvariants.lean)

The manager destructor says only “Destroy the keyboard shortcuts inhibitor
manager.” The child destructor removes the association. The model keeps the
child alive across destruction of the manager, a seat proxy or the surface.
When the surface retires the association becomes irrelevant and the
child can still be destroyed. Physical seat removal is outside the
observed seat-proxy lifecycle. The model treats a notice whose send cannot
be placed before surface retirement as inconclusive. The recording for
`01629` confirms child destruction after manager retirement and leaves
the parent's surface and seat live. [Manager destructor](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L49) · [Lifecycle proof](../model/Wayland/Proto/KeyboardShortcutsInhibitInvariants.lean) · [Recording](../runs/pilot/programs-all/01629/repro.log)

## Allocated association and effective inhibition

The manager raises `already_inhibited` “[i]f shortcuts are already inhibited
for the specified seat and surface.” The child can stay alive while it is
inactive or irrelevant. The model applies the error to the allocated
association. This reading accounts for archived error 0 after back-to-back
construction in `01370`, without a delivered `active` notification. The
recording cannot show when normal shortcut routing changed. The XML leaves
duplicate construction after explicit withdrawal open to an
effective-state reading. [Constructor XML](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L55) · [Recording](../runs/pilot/programs-all/01370/repro.log)

## Notification and focus evidence

The XML allows the compositor to retain special shortcut combinations and
lets the user disable or re-enable inhibition by a compositor-defined
mechanism. When focus is lost, the surface is unmapped or the surface is
destroyed, restrictions on routing cease without an `inactive` event.
`confirmedEffectiveRequiresFocus` and the three irrelevance theorems apply
this rule using the shared focus and surface tables. The projection treats
`active` as the last explicit grant even when the client has no keyboard
focus evidence. It has no independent record of reserved shortcuts or when
the compositor decided to activate. It cannot check deadlines or whether a
previous grant requires another notice upon focus returning.
[Inhibitor description](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L78) · [Active event](../../../protocols/wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml#L120)

The two notice effects require a live inhibitor with a live associated
surface and frame other inhibitors. The recorded control command in
`00163` is followed by both notices on the same inhibitor in one roundtrip.
That delivery order identifies the object and latest authorization. It
leaves the precise send times and keyboard routing between notices open.
[Recording](../runs/pilot/programs-all/00163/repro.log)
