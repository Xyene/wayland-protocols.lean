# Virtual keyboard v1

A successful constructor associates a child with the core key of a live
`wl_seat` and starts with no keymap. The child retains that seat key when
the client releases the seat proxy. A successful XKB keymap load enables
key and modifier requests. The modifier update stores the last submitted
masks and group on that child. Requests produce no required server events
on either virtual keyboard interface. Actual seat input and the resulting
serials are available through the core keyboard observations. [Protocol XML](../../../protocols/wlroots/virtual-keyboard-unstable-v1.xml#L30) · [Seat release](../../../protocols/wayland/wayland.xml#L2129)

## No-keymap format

The extension references `wl_keyboard.keymap_format`, which defines format
0 as “no keymap; client must understand how to interpret the raw keycode”.
The virtual keyboard requests say, “Keymap must be set before issuing this
request.” The core enum describes a server event. Whether format 0 sets,
resets, or fails to set a virtual keyboard's keymap remains open. In
`01888`, the client supplies format 0 with a zero byte count, sends a key,
and finishes a roundtrip without a protocol error. That trace establishes
acceptance through the roundtrip. It has no focused core keyboard to
establish delivery. The checker reports `virtualKeyboard.noKeymapFormat`.
[Core enum](../../../protocols/wayland/wayland.xml#L2594) · [Ordering text](../../../protocols/wlroots/virtual-keyboard-unstable-v1.xml#L56) · [Program](../programs-all/01888.wlfz) · [Recording](../runs/pilot/programs-all/01888/repro.log)

## File content and errors

The format-1 case can load an XKB map or reach the limit of the FD evidence.
The protocol specifies a mappable descriptor and a byte count and leaves
the compositor response to an inaccessible or malformed file open. The
checker has an explicit branch for `virtualKeyboard.keymapContents` so an
unexplained later fatal error after an unverified load yields an inconclusive
verdict. The normalized record retains the observed format and known
operands. The recorder does not retain FD contents or the exact size
substituted for `$keymap_size`. In `00578`, three connections encounter
`wl_display.no_memory` after sending format-1 maps using a truncated
payload or an unsuitable FD. The archive establishes the reported errors
and their ordering, with no direct observation of allocation or decoding.
[Keymap XML](../../../protocols/wlroots/virtual-keyboard-unstable-v1.xml#L39) · [Program](../programs-all/00578.wlfz) · [Recording](../runs/pilot/programs-all/00578/repro.log)

## Key-state applicability and request overlap

Released and pressed are the two unambiguous states. The description
refers to `key_state` by name without an enum attribute. Core keyboard
version 10 added the repeated pseudo-state. The extension is version 1 and
specifies neither adoption of later states nor an error for out-of-domain
state values. The model reports `virtualKeyboard.keyState` when a map is
present and a key state falls outside pressed and released. On a child
without a map, the properties of a malformed key and the missing keymap
can both apply. `keyStateAndMissingMapOverlap` constructs the reachable
case with state 2. The checker requires an error and leaves its identity
open, because the XML gives no precedence. Clock identity and the key
state resulting from actual seat input are outside the recorded evidence.
[Key request](../../../protocols/wlroots/virtual-keyboard-unstable-v1.xml#L54) · [Core enum](../../../protocols/wayland/wayland.xml#L2659) · [Proofs](../model/Wayland/Proto/VirtualKeyboardInvariants.lean)

## Admission and lifetime

Authorization is a compositor choice. Valid construction arguments
take either the authorized or unauthorized path. The XML recommends
an error for untrusted clients where a keyboard can perform arbitrary
actions, and leaves the trust decision to the compositor. Client release
of the constructor's `wl_seat` proxy leaves the virtual keyboard's stored
seat key intact. The XML says the keyboard is “associated to a seat” and
gives no child transition when the underlying seat disappears.
[Manager constructor](../../../protocols/wlroots/virtual-keyboard-unstable-v1.xml#L97) · [Reachable seat proxy release](../model/Wayland/Proto/VirtualKeyboardInvariants.lean)

## Clause pairs

Dispatch separates bind, creation, keymap, key, modifiers and destruction.
Within creation the two admission choices are disjoint, and invalid typed
arguments exclude both. Within keymap, format 0, an out-of-domain format
and XKB are disjoint, and the two XKB file outcomes are disjoint.
`constructorDisjoint`, `invalidArgumentsExcludeCreation` and
`typeGuardExclusions` prove those exclusions. Within key and modifiers
acceptance is disjoint from each rejection or open case. The joint
key-state and missing-map case has the reachable witness above. The model
introduces no XML precedence edges. [Lean proofs](../model/Wayland/Proto/VirtualKeyboardInvariants.lean)
