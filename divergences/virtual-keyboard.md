# Virtual keyboard replay triage

The archived registry advertises `zwp_virtual_keyboard_manager_v1` version
1. The native checker composing XDG shell, data device, seat, and virtual
keyboard replayed 964 matching corpus programs and all 13 matching targeted
programs in 32.46 seconds, with zero runner failures. It found 1,032
consistent, 2,828 inconclusive and 16 divergent connection prefixes across
those inputs. All 16 divergent prefixes were present before the keymap
projection change and end with existing XDG shell error findings. None is
attributable to the virtual keyboard protocol. Nineteen corpus prefixes
and six targeted prefixes moved from inconclusive to consistent after
the normalized request retained its exact format with an unknown size.
[Registry](../runs/phase3-registry.tsv) · [Replay](../runs/phase3-virtual-keyboard-worker/expanded-final.tsv) · [Counts](../runs/phase3-virtual-keyboard-worker/counts.txt) · [XDG shell triage](xdg-shell.md)

## Confirmed clauses

Nine of thirteen clauses have confirmed effect or terminal error evidence.
Counts below are evidence rows. A program can supply several rows.

| Clause | Evidence rows |
| --- | ---: |
| Manager bind | 85 |
| Create a seat-associated keyboard | 82 |
| Install XKB map | 42 |
| Accept a key with a map | 71 |
| Update modifiers with a map | 9 |
| Destroy a keyboard | 1 |
| Reject key before keymap with `no_keymap` | 3 |
| Reject modifiers before keymap with `no_keymap` | 3 |
| Reject an out-of-domain format with `invalid_keymap_format` | 7 |

The successful archive `01027` exercises installation, keys, modifier
updates and retirement. `01387` reports `zwp_virtual_keyboard_v1:0`
when a child sends a key before its keymap. `00537` reports the same code
for modifiers on a different connection after a valid constructor.
`00438` sends format 100 and reports `zwp_virtual_keyboard_v1:1`. These
match the map prerequisite and error enum. Unauthorized construction
has no confirmed error. The no-keymap format, unverified file and
unresolved key-state clauses have no confirmed effect or clause-error
evidence. The replay reports inconclusive prefixes at no-keymap format
and unverified file branches.
[Successful lifecycle](../runs/pilot/programs-all/01027/repro.log) · [Key before map](../runs/pilot/programs-all/01387/repro.log) · [Modifiers before map](../runs/pilot/programs-all/00537/repro.log) · [Invalid format](../runs/pilot/programs-all/00438/repro.log) · [XML](../../../protocols/wlroots/virtual-keyboard-unstable-v1.xml#L39)

## Findings

Zero virtual keyboard deviations and zero remaining model bugs were
found. The decoder's former opaque-request classification blocked
successful XKB loads using the runner's size operand. The format is
now projected with the same exactness and the payload fields remain
unknown. Two XML gaps have archived evidence. Format 0 can precede a
key with a completed roundtrip in `01888`, and malformed format-1
payloads precede `wl_display.no_memory` errors in `00578`. Applicability
of repeated key state, simultaneous invalid state and missing keymap,
and lifetime after removal of the underlying seat remain open in the
XML. [Format 0 recording](../runs/pilot/programs-all/01888/repro.log) · [Malformed file recording](../runs/pilot/programs-all/00578/repro.log) · [Gaps](../gaps/virtual-keyboard.md) · [Machine-readable findings](virtual-keyboard.json)

## Phase 4 replay

Four headless controls completed with `compositor ok`. Replay took 1.76 s.
The mapped XKB and transient-seat controls are consistent. The two format-0
controls are inconclusive. The short control stops on
`virtualKeyboard.noKeymapFormat` at op 4. The focused control carries an
earlier `virtualKeyboard.keymapContents` diagnostic from the reference XKB
load. Its raw recording shows the focused core keyboard receive format 0
and the matching key pair. Full coverage stays at nine of thirteen, with
no new divergent verdict. [Record summary](../runs/phase4/virtual-keyboard/record.tsv) · [Replay](../runs/phase4/virtual-keyboard/replay.tsv) · [Phase 4 observations](../gaps/virtual-keyboard.md#phase-4-controls)

## Phase 4 session 4 programs

- [Out-of-domain key state](../generated/virtual-keyboard/zwp_virtual_keyboard_v1.key.unresolved_state.wlfz)
  is a witness for `virtual-keyboard/key-state-version`. After the
  harness xkb keymap, `key(state=3)` at op 8 and the release that
  follows are accepted with no error. With the current model build
  (`model/.lake/build/bin/replay`, which resolves the harness keymap),
  the replay stops at the target with `virtualKeyboard.keyState`
  ([replay](../runs/phase4/virtual-keyboard/s4/replay-current-bin.tsv)).
  The session-4 snapshot binary stops earlier, at the keymap
  (`op=5: virtualKeyboard.keymapContents`,
  [replay](../runs/phase4/virtual-keyboard/s4/replay.tsv)).
- `zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.unauthorized`
  is not reachable. A client connected through a committed security
  context (`connect cN sec`) is not advertised
  `zwp_virtual_keyboard_manager_v1` at all (see the c1 registry in
  `runs/phase4/security-context/generated/security-context/control-deferred-validation-proxy-retirement/repro.log`).
  Ordinary clients are trusted, so no client can ask for a keyboard
  and get the `unauthorized` error.
