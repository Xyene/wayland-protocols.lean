# Pilot verdict

Extend the approach to layer-shell next, starting with the parent it supplies
for an XDG popup, then to `wl_subcompositor`, where role lifetime and graph
invariants can be reused. The XDG pilot found changes worth taking to both
wayland-protocols and sway/wlroots. The largest payoff came from short
recorded conformance probes backed by the model. The proofs exposed exactly
where a popup forest and per-seat grab chain depend on rules the XML needs
to state more clearly.

## Results

| Measure | Result |
| --- | ---: |
| Model request rules | 26 |
| Checked invariant theorems | 4 |
| Protocol gaps | 17 distinct, 40 replay occurrences |
| Sway deviations | 10 distinct findings, 24 replay occurrences |
| Model bugs triaged | 1 corrected, 0 outstanding |
| Corpus | 84 original + 57 targeted |
| Replayed | 138 |
| Abnormal runs excluded | 3 |
| Accepted modeled requests | 2,490 |
| Required event sequences matched | 166 |
| Error predictions matched | 23, including 2 code-only destructor matches |
| Clean `lake build` | 14.10 s |
| Full replay after recording | 21.39 s |

The rule count includes 25 concrete request/object dispatch clauses and
registry binding. The model also has two server-event transitions. The
24 deviation records comprise 11 wrong errors, 10 missing errors, and
3 missing event sequences. Four records also encounter a gap in the
required error's code. There were 188 coverage notices across 67 programs,
including 18 programs with zero accepted modeled requests. Log prefixes
are sometimes trimmed and the model stops checking a connection when it
no longer has enough information to make a claim. The 138 replays are
coverage of the available prefixes, with a complete per-program
diagnostic stream in `runs/pilot-final-replay.tsv`.
[Divergence details](divergences/xdg-shell.md) · [Skipped inputs](skipped.txt)

## Findings

- The build lets a buffer attach before configure and reports
  `unconfigured_buffer` when the buffer is committed. It also creates
  a new XDG base on a permanently roled surface after role and base
  teardown. The role-switch probe then receives a popup configure.
  [Early attach](divergences/xdg-shell.md#d3-attach-before-the-first-configure) · [Role permanence](divergences/xdg-shell.md#d6-recreate-the-base-of-a-permanently-roled-surface)
- Invalid configure acknowledgements report code 4 on `xdg_wm_base`,
  where that number means `invalid_surface_state`. The XML's
  `invalid_serial` is code 4 on the `xdg_surface`.
  [Seven occurrences](divergences/xdg-shell.md#d1-invalid-configure-serial-on-the-wrong-interface)
- A self-parent constructor survives a roundtrip on the tested build.
  A two-node descendant cycle is expressible if the first constructor
  accepts a roleless parent. The tested build instead rejects that
  first request. The XML can close both cases by defining parent
  validity at construction time.
  [Parent gap and counterexamples](gaps/xdg-shell.md#cyclicparent)
- Two pre-map grabs using the same key serial complete without an error
  or `popup_done`. A nested grab under a nongrabbing popup also
  completes, though the XML requires an error. The text should name
  the error and define how a new pre-map grab interacts with the seat's
  current grabbing popup.
  [Repeat grab](gaps/xdg-shell.md#grabagain) · [Nested grab](divergences/xdg-shell.md#d4-child-grab-without-a-parent-grab)

## Proof audit

`popupForest` proves acyclicity both for role nodes and for parent edges
between live object IDs. It follows immutable parent incarnations to a
toplevel or parentless root. `seatGrabChain` proves that the active stack
for a seat contains distinct nodes related by parent edges and its head
has no child within the stack. These two theorems encode the intended
structure of determinate transitions. [Cyclic construction](gaps/xdg-shell.md#cyclicparent)
and [sibling grabs](gaps/xdg-shell.md#grabnottop) give the counterexample traces under
more permissive readings and propose wording that would rule them out.

`rolePermanent` carries a stored role through any sequence of successful
requests and observations. `destroyedNeverOK` proves the receiver guard
for a destroyed object incarnation. Reusing a wire number allocates a
different incarnation. All four theorems quantify over reachable
states. [Proof source](model/Wayland/Proto/XdgShellInvariants.lean)

```text
'Wayland.XdgShell.popupForest' depends on axioms: [propext, Classical.choice, Quot.sound]
'Wayland.XdgShell.seatGrabChain' depends on axioms: [propext, Classical.choice, Quot.sound]
'Wayland.XdgShell.rolePermanent' depends on axioms: [propext, Classical.choice, Quot.sound]
'Wayland.XdgShell.destroyedNeverOK' depends on axioms: [propext, Classical.choice, Quot.sound]
```

## Reproduction

Run from the job directory. `record` uses the supplied headless runner
and stores each accepted recording under `runs/pilot/`. `replay` uses
the previously recorded traces.

```sh
/usr/bin/python3 -I gen/xml2lean.py
../../tools/lean.sh jobs/lean-xdg/model lake build
/usr/bin/python3 -I replay-work/suite.py record
/usr/bin/python3 -I replay-work/suite.py replay
../../tools/lean.sh jobs/lean-xdg/model lake exe replay \
  ../targeted/mapped-reposition.wlfz ../runs/pilot/targeted/mapped-reposition
```

The clean build used Lean 4.36.0 with core and Std. Regeneration produced
byte-identical Lean source. The public `lake exe replay` entry point matched
both initial configure sequences and the final reposition response
(token 12) while allowing token 11 to be coalesced. Separate checker tests
mutated normalized copies to exercise a missing reposition response,
an unexpected error, a configure on a retired object, and a fulfilled
`popup_done` obligation. Those inputs were used only to validate the
checker. The corpus counts come from the actual headless runs.
