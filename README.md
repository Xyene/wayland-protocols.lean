# wayland-protocols.lean

A Lean 4 model of Wayland protocols, built from the protocol XML, plus a checker that replays recorded client sessions against it.

- `gen/xml2lean.py` turns protocol XML (`protocols/`) into Lean types for requests, events and enums (`model/Wayland/Wire/`).
- `model/Wayland/Core.lean` holds the shared semantics: objects, lifetimes, surface roles, seats and serials.
- `model/Wayland/Proto/<Name>.lean` holds the per-protocol `step` rules. Each rule quotes the XML sentence it implements. When the text doesn't determine the outcome, the rule returns a named gap.
- `model/Wayland/Proto/<Name>Invariants.lean` holds the proofs over all reachable states. They contain no `sorry` and use only the standard axioms.
- `gaps/<name>.md` lists where the protocol text leaves behaviour open, each with a minimal request sequence.
- `divergences/<name>.md` triages each mismatch between a recorded compositor session and the model: model bug, protocol gap, or implementation deviation.

The recorded sessions in `runs/` come from sway master `9912109a` with wlroots `42c5c04d`, running headless. Test-client programs are in `programs/` and `targeted/`, and `program-format.md` describes their format.

## Build and replay

Requires Lean 4.36.0 (core and `Std` only).

```sh
python3 gen/xml2lean.py              # regenerate model/Wayland/Wire/
(cd model && lake build)
python3 replay-work/suite.py replay  # replay every recorded session
(cd model && lake exe replay ../targeted/mapped-reposition.wlfz ../runs/pilot/targeted/mapped-reposition)
```

`FRAMEWORK.md` explains how to add a protocol. `answer.md` summarises the xdg-shell results.

The XML under `protocols/` is copied from wayland, wayland-protocols and wlroots, under their own licenses.
