# Wayland protocol model framework

Run the commands from `jobs/lean-xdg/`. The workspace supplies Lean 4.36.0, the XML, and the headless program runner. Work in the existing repo and use the protocol XML as the source for rules. Use runner logs as evidence of what the local sway build did.

## Files for a protocol

| File | Purpose |
| --- | --- |
| `model/Wayland/Wire/<Name>.lean` | Generated request and event types, message metadata, enum values and versions |
| `model/Wayland/Proto/<Name>.lean` | Protocol state, typed actions, request decisions and server observations |
| `model/Wayland/Proto/<Name>Invariants.lean` | Proofs over the protocol's reachable states and their axiom audit |
| `model/Wayland/Proto/<Name>Replay.lean` | Adapter from normalized messages to protocol actions and observations |
| `gaps/<name>.md` | Underdetermined rules, with XML references and recorded examples |
| `divergences/<name>.md` | Replay triage and links to the inputs and traces |
| `targeted/<name>/*.wlfz` | Small headless conformance probes |

Use UpperCamelCase for Lean module filenames and kebab-case for report and probe paths. Workers edit their own files and report shared changes they need. The integrator owns the common modules, the Python decoder, and `model/Main.lean`.

## Generate wire declarations

Pass one or more XML files and an output path. Repeat `--interface` to select a subset when the XML contains interfaces owned by several workers.

```sh
/usr/bin/python3 -I gen/xml2lean.py ../../protocols/wayland/wayland.xml \
  --interface wl_data_device_manager --interface wl_data_device \
  --interface wl_data_source --interface wl_data_offer \
  -o model/Wayland/Wire/DataDevice.lean
```

Without arguments the generator refreshes shared core and XDG Shell. The generated modules import `Wayland.Wire.Types`. They preserve argument nullability, target interfaces and enum references, request and event opcodes, destructor flags, and version metadata. Enum arguments keep their numeric wire types so the rules can represent masks and invalid values. Select a single version of any reused interface name per generated module and avoid importing incompatible declarations together.

## Write the transition rules and proofs

Define local `Data`, actions `Op`, and a `Rules Data Op` function. Match the live receiver and typed action. Quote the XML sentence, enum entry or version attribute near each rule. Leave compositor choices and unspecified dispositions explicit. In the reports give the XML path and line number as well as the quote.

The shared `Wayland.step rules` checks the receiver incarnation and interface before calling the rules. A rule that does not own a core action returns `none`, allowing the next registered protocol or the core to handle it. A decision can accept with a new world and required events, reject with a reporting object, interface and code, or name a gap. Use `requiresError := true` when the XML mandates an error and leaves its identity open. Choose a stable name for each gap and use it in the report. Record the effect of any multi-fault precedence the XML leaves to the server.

Protocol payloads live in `World.data`. Keep object metadata and lifetime in the shared table, using `get`, `fresh`, `put` and `kill` for incarnation IDs. Insert or retire local payloads in the same transition as their shared metadata. A constructor can store `Object.foreign iface` in the table and keep its typed payload in local data. Use the observed negotiated version for versioned requests. For an unsupported request that could change modeled state, stop coverage explicitly before making further predictions.

Define reachability from your initial data, successful requests and supported server observations. Prove the invariants against that relation. Include `#print axioms` for each exported theorem. Only Lean's standard axioms are allowed. If a plausible reading admits a counterexample, include the trace and identify the rule condition your proof depends on.

## Shared hooks

- `State.roles` stores permanent role names by surface incarnation. `State.roleConflicts` checks a proposed role. A successful decision grants a role with `give := some (surface, role)`. Preserve protocol-specific role error recipients and codes.
- `World.setRoleReservation` limits role assignment for a surface while an extension base exists. The core checks every successful role claim against the reservation. The extension removes its reservation when the base is destroyed.
- `World.roleOf` and `World.setRoleObject` track the live role resource. Clear the resource on teardown and preserve the permanent role. The core surface destructor enforces the live role-resource precondition. Coordinate any incompatible assignments or shared lifecycle details with the integrator.
- `World.surface` exposes pending and current buffer state. `Surface.commit` applies the pending attachment. Protocol rules can intercept a shared surface request and check their own preconditions before updating the shared buffer state. `attachError` implements the core offset check.
- `World.seatKey` resolves a seat resource to its observed seat key, which can be shared by several binds on the same connection. `InputState.focused` and `touchSurface` project pointer and keyboard focus and active touch contacts from logs. `presses` records the kind, seat, serial and any known surface or contact. `sawPress` tests for an observed press. `InputState.pointerGrab` returns the first visible button press of an observed sequence, through the last button release or pointer leave. The evidence is connection-local and its absence can reflect an incomplete trace. Protocol-specific freshness, pairing, consumption and drag eligibility belong in the protocol rules.
- `Replay.roleProducer` projects a few unmodeled role constructors to shared state for XDG replay. A registered decoder takes precedence over that projection. Cross-protocol effects such as supplying a layer-shell parent to a popup need a shared hook or an explicit coverage boundary.

## Register with replay

Export a `Replay.Protocol Data Op` in the adapter. Its `interfaces` are checked for error attribution and opt in to decoding their logged requests and events. List observation-only dependencies in `traceInterfaces`. `Replay.Message` carries object incarnations, normalized arguments and, where known, the negotiated version and seat key. Return an action only for a supported request. An observer can update protocol and common world data on server events. `validateEvent` can stop with an `EVENT_VIOLATION` and `coverage` can give a reason for stopping on an unhandled request.

A required event sequence has ordered `MessagePattern` records with object, interface, message name and any required indexed argument values. Server-selected values come from the trace. Supply a coalescing key only where the XML permits a later request to replace a pending response. Use `cancelOn` for protocol-defined cancellation by a server event. The driver can check missing events after two confirmed roundtrips and records those fences as an observation bound.

Run a worker's adapter from a scratch Lean entry point inside the job with `Replay.run`. The integrator adds an import and registers it in `model/Main.lean` with `Replay.Protocol.product`. Product composition preserves independently typed state and dispatches typed requests to their owner. For shared actions the first rule that supplies a decision wins. If two protocols must act on the same request, document both effects and let the integrator implement the coordination in a shared hook before registering them together.

Give the scratch file a `main` that calls `Replay.run` with the worker's adapter. After `lake build`, run it with `lake env lean --root=.. --run ../runs/<name>/Replay.lean` followed by the same program and recording arguments used by `lake exe replay`. Paths are relative to `model/` when using `tools/lean.sh`.

## Record, replay and triage

Use the [program format](program-format.md) and local `tools/run-program.sh`. Confirm each input's registry global is advertised in the headless trace before treating it as covered. To find candidate corpus programs, use `rg -l` with the protocol's interface names. The suite's `--match` applies the same search to corpus text and always includes the designated targeted directory.

```sh
../../tools/lean.sh jobs/lean-xdg/model lake build
../../tools/run-program.sh targeted/mapped-reposition.wlfz runs/example
../../tools/lean.sh jobs/lean-xdg/model lake exe replay \
  ../targeted/mapped-reposition.wlfz ../runs/example
/usr/bin/python3 -I replay-work/suite.py record --corpus programs-all --no-targeted \
  --runs runs/all --skipped runs/all/skipped.txt
/usr/bin/python3 -I replay-work/suite.py replay --corpus programs-all --no-targeted \
  --runs runs/all --skipped runs/all/skipped.txt
```

For a protocol-specific sweep, add `--match 'iface_one|iface_two'`, use `--targeted targeted/<name>` in place of `--no-targeted`, and name separate run and skip paths. Use the same options for recording and replay. The suite can replay a native adapter executable passed with `--replay-bin`. It shares parsed XML across inputs, using the adapter's `--interfaces` list and piping decoded messages to `--normalized -`. Save recorded summaries and skip runs whose compositor summary differs from `compositor ok`. Label any truncated connection or unresolved object as coverage, and report how many inputs did useful checking.

Triage discrepancies with an input, operation index, log path, and the relevant XML file and line. Fix model bugs and rerun their controls. For protocol gaps show the smallest sequence that demonstrates the open choice. For sway or wlroots deviations give the exact violated sentence and observed response, with the completed roundtrips where the conclusion rests on silence. Count distinct findings separately from replay occurrences. After shared changes the integrator rebuilds, checks the affected protocols, and replays the full recorded corpus.
