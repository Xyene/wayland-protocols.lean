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
| `divergences/<name>.{md,json}` | Replay triage, stable finding keys and links to evidence |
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

Register wire modules and explicit choices among reused interface names in `gen/wire-sources.json`. With no arguments the generator refreshes the registered Lean modules and the manifest that the decoder reads. `python3 -I gen/xml2lean.py --check` checks generated files for drift and identifies changed XML elements. The generated modules preserve argument nullability, target interfaces and enum references, request and event opcodes, destructor flags, and version metadata. Numeric enum fields can represent masks and invalid values.

## Write the transition rules and proofs

Define local `Data`, actions `Op`, and a `Rules Data Op` function. Match the live receiver and typed action, then evaluate the relevant clauses at that semantic phase. Every new clause has a stable ID such as `xdg_surface.get_popup.invalid_positioner`, an `XmlAnchor` with a path relative to `protocols/`, the interface, the element path and the exact XML quote, and a guard with `Clause.test_reflects`. Use `Guard.ofDecidable` for a decidable proposition and `Guard.ofBool` for an executable predicate that models absence or a computed condition. An effect can update state, require an output, reject with a fully attributed error, or record a named gap. Leave compositor choices and unspecified dispositions explicit.

The shared `Wayland.step rules` checks the receiver incarnation and interface before calling the rules. Validate arguments needed to construct typed clause contexts. Collect independently enabled clauses in a phase with `Clause.active` or `Clause.effects`. Declare a precedence edge only with the XML that establishes it, and check the edges for cycles. `resolveFaults` keeps a single error identity and reports a mandatory-error gap for multiple distinct identities. When effects must both occur, provide their joint update and show it preserves both effects and the required output ordering. Use `requiresError := true` when the XML mandates an error but its identity remains open.

Audit each relevant pair of clauses in the same phase. Prove compatible effects or mutual exclusion under reachability, or prove a witness reachable and identify the enabled clauses. Record any unspecified precedence or ambiguity in `gaps/`. Record an unfinished proof or bounded search with no witness separately from a proved unreachable overlap. The XDG constructor audit illustrates reachable overlaps with distinct mandatory errors and matched single-fault controls.

Protocol payloads live in `World.data`. Keep object metadata and lifetime in the shared table, using `get`, `fresh`, `put` and `kill` for incarnation IDs. Insert or retire local payloads in the same transition as their shared metadata. A constructor can store `Object.foreign iface` in the table and keep its typed payload in local data. Use the observed negotiated version for versioned requests. For an unsupported request that could change modeled state, stop coverage explicitly before making further predictions.

Define reachability from your initial data, successful requests and supported server observations. Prove the invariants against that relation. Include `#print axioms` for each exported theorem. Only Lean's standard axioms are allowed. If a plausible reading admits a counterexample, include the trace and identify the rule condition your proof depends on.

## Shared hooks

- `State.roles` stores permanent role names by surface incarnation. `State.roleConflicts` checks a proposed role. A successful decision grants a role with `give := some (surface, role)`. Preserve protocol-specific role error recipients and codes.
- `grantedRole_compatible` checks accepted role claims against the previous permanent role. `finishRequest_core_history` preserves role and serial history across replay hooks.
- Use `World.select` to replace or clear a selection owned by this connection. Core groups clipboard and primary selections by seat. `select_owns`, `select_frames` and `kill_clears_selection` establish reassignment, the frame for other slots, and source retirement.
- `stepRequiresLiveRecipients` ensures that required event messages have a live receiver of the declared interface after the request transition. An event dispatched after retirement needs a delivery-order explanation.
- `World.setRoleReservation` limits role assignment for a surface while an extension base exists. The core checks every successful role claim against the reservation. The extension removes its reservation when the base is destroyed.
- `World.roleOf` and `World.setRoleObject` track the live role resource. Clear the resource on teardown and preserve the permanent role. The core surface destructor enforces the live role-resource precondition. Coordinate any incompatible assignments or shared lifecycle details with the integrator.
- `World.surface` exposes pending and current buffer state. `Surface.commit` applies the pending attachment. Protocol rules can intercept a shared surface request and check their own preconditions before updating the shared buffer state. `attachError` implements the core offset check.
- `Surface.setPendingProperty` replaces the pending value for one property. Ordinary commits apply those values with the buffer. The subsurface queue captures the properties at the child commit and applies them alongside the buffer. `propertiesApplyWithParent` checks that a later pending edit stays pending when the parent applies an earlier one.
- Buffer producers record known dimensions and formats with `World.setBufferExtent` and `World.setBufferFormat`. Both forms of evidence survive proxy retirement for consumers that retain the incarnation. `commitSizeFault` requires known dimensions and a live pending buffer attachment to check divisibility by the effective scale. The shared constraint resolver combines it with role-specific commit faults.
- A recorded output bind associates its incarnation with the registry name. `observeCoreEvent` marks the corresponding bindings when the registry delivers `global_remove`, and `observedOutputRemoval_marks` relates that observation to `World.outputRemoved`. The observation locates the delivered notification, which can follow the compositor's actual removal.
- The connection record carries known display and initial registry incarnations. `wl_display.get_registry` creates subsequent registry objects. A recorded bind identifies its originating registry, so replay can check that it has not been retired.
- `World.seatKey` resolves a seat resource to its observed seat key, which can be shared by several binds on the same connection. `InputState.focused` and `touchSurface` project pointer and keyboard focus and active touch contacts from logs. `presses` records the kind, seat, serial and any known surface or contact. `sawPress` tests for an observed press. `InputState.pointerGrab` returns the first visible button press of an observed sequence, through the last button release or pointer leave. The evidence is connection-local and its absence can reflect an incomplete trace. Protocol-specific freshness, pairing, consumption and drag eligibility belong in the protocol rules.
- `Replay.roleProducer` projects a few unmodeled role constructors to shared state for XDG replay. A registered decoder takes precedence over that projection. Cross-protocol effects such as supplying a layer-shell parent to a popup need a shared hook or an explicit coverage boundary.

## Register with replay

Export a `Replay.Protocol Data Op` in the adapter. Its `interfaces` are checked for error attribution and opt in to decoding their logged requests and events. List observation-only dependencies in `traceInterfaces`. An adapter that needs ordered registry advertisements lists their advertised interfaces in `registryGlobals` and adds `wl_registry` to `traceInterfaces`. `Replay.Message` carries object incarnations, normalized arguments and, where known, the negotiated version and seat key. Return an action only for a supported request. An observer can update protocol and common world data on server events. `validateEvent` can stop with an `EVENT_VIOLATION` and `coverage` can give a reason for stopping on an unhandled request.

A required event sequence has ordered `MessagePattern` records with object, interface, message name and any required indexed argument values. Server-selected values come from the trace. Supply a coalescing key only where the XML permits a later request to replace a pending response. Use `cancelOn` for protocol-defined cancellation by a server event. Use `decodeChoices` for alternatives selected by the compositor, retaining each choice until the observations distinguish them.

`refuteEvent` discards a scheduling explanation when an observation violates a modeled rule and the guard has complete evidence. `validateEvent` marks an inconclusive boundary when an event history, input or normative disposition remains open.

Use `gapErrorInterfaces` when a mandatory error has an open identity but the reporting interfaces are still constrained. A known error on another protocol's resource cannot match that transition. An incomplete interface observation remains partial evidence.

Register the adapter in `Wayland/Combined.lean`. `Protocol.scoped` admits rules for the adapter's declared interfaces and any explicitly registered `wl_surface` predicate over the shared core. `uniqueInterfaces` checks that each private interface has one owner. `Protocol.product` constructs a typed product, routes private operations by their sum tag and detects multiple primary decisions for a common operation. Simultaneous constraints with distinct error identities produce a named overlap pending XML analysis.

`Composition.leftRule_frame` and `rightRule_frame` establish preservation of the peer's private data for primary rules. `resolveLeft_project` and `resolveRight_project` check projection of the resulting state and retain previously granted roles on the relying projection. Use `liftInvariant` with the local steps, rely steps and stutters that the combined transitions can actually take. Prove invariants that read shared fields against the corresponding rely effects. Treat successful request hooks and server observations as their own local transitions when they update private data. The observer product runs from left to right and each observer receives the preceding shared core and its own private data.

| Protocol | Additional shared fields and actions |
| --- | --- |
| XDG shell | `wl_surface` attach, commit and destroy on an XDG reservation, the associated role and popup-parent link, and seat/press evidence for grab |
| Data device | Seat identity, input serial and grab evidence, and drag-icon role |
| Tablet | Seat identity, tablet-cursor role, buffer state and mapped state on that cursor's attach and commit |
| Subsurface | Role link, parent commits and destruction, and recursively applied buffer and mapped state on subsurface children |
| Seat | Shared seat identity and focus/serial evidence, pointer cursor role, and accepted surface offset, destroy and commit requests |
| Layer shell | Role-owned surface attach/commit, output and mapped state, and external popup-parent assignment in `World.popups` |
| Text input | Seat identity, accepted surface commits, and input-method popup role and lifetime |
| Session lock | Lock-owned surface commit, output identity/removal, and known buffer geometry |
| Decoration | Accepted XDG construction, acknowledgement and teardown, surface commits, and XDG configure observations |

Run a worker's adapter from a scratch entry point inside the job with `Replay.runWith adapter (fun trace => Wayland.ConformanceReplay.replay adapter trace)` while its combined registration is pending.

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

Use `python3 -I replay-work/suite.py replay --all-recorded` for the milestone sweep. It reads both corpora from `runs/pilot` and visits `targeted/` recursively. For targeted inputs it tries the pilot archive first, then other cached directories in path order, and identifies missing, abnormal and stale traces in the output. Archived traces must agree with the program's logged operation headers. Matching headers provide only a partial check of input identity.

`--batch-size 16` with `--coverage` amortizes native process startup. Each
normalized file gets a fresh checker and connection map, in program order.
The suite retries each file separately on failure or a framing mismatch.
Coverage divergences include `first-unexplained=OP:TAG`: the observation
that eliminated the last explanation, **not necessarily the offending
request**. An unsent harness skip without a client incarnation stays in the
normalized log but does not create a connection verdict.

### Recorded evidence

The normalized trace identifies connection and proxy incarnations and carries wire IDs for diagnostics. `sent` and `skipped` distinguish executed and omitted commands. `argument_sources` links event-derived arguments to captured rows. `source_line` and `trace_row` locate positive evidence. If event history is incomplete or a reference or incarnation cannot be resolved, the decoder emits an opaque record. A known null argument remains distinct from an unresolved argument. Object IDs may be recycled after the relevant `delete_id` processing. The decoder estimates allocation from explicit roundtrips only while history supports that estimate and abandons contradicted estimates. It sees dispatched events and client-side retirement, so an event dispatched after a destroy may have been sent earlier. A confirmed `sync` bounds preceding request processing on that connection. It does not fix a deadline for deferred outputs such as the initial XDG configure.

### Conformance verdicts

`ConformanceReplay` queues requests when observed sent and searches over the hidden processing that may precede each observed output. It keeps both a pending and a superseded response where the XDG rules allow coalescing, and tries each matching response obligation. A known fatal error conflicts with a later confirmed roundtrip. Partial error identities are matched on known fields. Deferred responses can remain pending at the prefix boundary. The observation projection suppresses a small set of deliveries and the accepted effects of ordinary graphics-buffer and title setup outside the modeled state. It marks unmodeled state updates, contradicted allocation evidence, and search loss inconclusive when no covered explanation survives.

`Schedule.Run` is the relation of hidden processing steps and `Schedule.scan_sound` and `scan_complete` connect it to bounded enumeration. `Conformance.ExplainsPrefix` quantifies over a semantic run and a related observed prefix. `witness_sound` proves the positive verdict and `divergence_sound` proves impossibility in this projection. These theorems depend on the versioned protocol transitions and the recorder contract. Triage each proposed compositor deviation against the applicable XML and recorded evidence. `--reference` invokes the slower complete-path enumeration for small fixtures. It shares the local hidden scheduling bounds. The fixture commands are in `replay-work/checker-fixtures/README.md`.

Triage discrepancies with an input, operation index, log path, and the relevant XML file and line. Fix model bugs and rerun their controls. For protocol gaps show the smallest sequence that demonstrates the open choice. For sway or wlroots deviations give the exact violated sentence and observed response, with the completed roundtrips where the conclusion rests on silence. Count distinct findings separately from replay occurrences. After shared changes the integrator rebuilds, checks the affected protocols, and replays the full recorded corpus.

For positive results, use `witness_supported` and `coverage_supported`.
`SupportedRun` relates the actual segments and observations in lockstep.
It cannot appeal to an opaque step, a hidden `Schedule.Run.unknown` step,
or an arbitrary output allowed by an expansion problem. It bounds the
hidden requests in each segment by 64 even when pruning elsewhere lost
paths. `SupportedStep.barrier` requires a confirmed sync, drained queue
and no terminal fault; `SupportedStep.error` checks all three fields of
a fully attributed concrete fault. An open identity is *not* a concrete
fault. For negative results `divergence_sound` still rules out the more
permissive relation: a missing implementation is not grounds for rejection.

## Measure recorded coverage

Use `Decision.ofClause` for a selected decision clause or
`resolveClauseFaults` for independent error requirements at one phase.
These helpers retain the clause IDs in the decision and in any replay
witness. Report the effect selected by shared constraint resolution.
Event observers expose their selected clause IDs through
`Protocol.observeClauses` using the same guards as the observer.

Run the archived suite with `--coverage` and retain the TSV under `runs/`.
The checker emits `COVERED` records with the client, connection,
outcome category, source ID or error identity, request operation and
corroborating operation. It searches all retained explanations of the
longest explained prefix. A confirmed sync corroborates accepted
effects. An observed error counts fully when its interface, code and
object incarnation are all known. Partial error matches and named
interpretation gaps have separate rows. A matching error with an open
identity covers its mandatory clause with a weaker evidence label.
`lastExplained_verdict` establishes verdict parity with ordinary replay.
`lastExplained_run` proves that **each** retained path, even from an
inconclusive trace, explains the prefix of its own length. On divergence,
`firstUnexplained_sound` proves that adding just the observation at that
index makes the prefix impossible. These statements concern normalized
observations, not the decoder, printed row attribution or XML interpretation.

```sh
python3 -I replay-work/suite.py replay --all-recorded --coverage > runs/coverage.tsv
python3 -I replay-work/coverage-report.py runs/coverage.tsv > coverage.md
```

The checked-in 5,021-program snapshot uses the **same archive** as the
5,008-program phase-4 rollup plus 13 `targeted/xdg-size/` recordings.
For that archive, pass `--runs runs/phase4/s6/rec-all` to `--all-recorded`;
the pilot tree alone does not reproduce the rollup. Separately run
`--targeted-only --targeted generated --runs runs/phase4/s6/rec-gen`.
Both passes use `--coverage --batch-size 16` at width 128. For generated
inputs with frontier loss retry at width 8192, except for the two
`generated/data-device/` programs `wl_data_offer.finish.untimely` and
`wl_data_offer.set_actions.ask_outside_source_mask` (width 32768).
Also retry `generated/primary-selection/zwp_primary_selection_source_v1.cancelled.retire_contents`
at 8192 to recover alternative coverage. Use `phase4-rollup.py`'s
`update_rows` on the generated blocks to add evidence and replace only
inconclusive verdicts. Append those blocks to the archived ones **once**;
do not count the retries or the second XDG recordings as more inputs.

The clause inventory reads the registered protocol models. When a rule
constructs IDs from a finite family of interfaces or requests, include
that family in `coverage-report.py` so unobserved variants appear in the
report. Keep explicit gap inventories in the protocol reports and record
the search and observation limits alongside covered clauses.

## Generate conformance sessions

`lake build` includes the `generate` executable. From the job root,
run the finite-domain generator against the coverage snapshot that defines
the target set.

```sh
python3 -I replay-work/generate.py --coverage runs/phase4/baseline-coverage.md \
  --audit runs/phase4/generator.tsv
python3 -I replay-work/suite.py record --targeted-only --targeted generated \
  --runs runs/phase4/generated --skipped skipped.txt
python3 -I replay-work/suite.py replay --targeted-only --targeted generated \
  --runs runs/phase4/generated --skipped skipped.txt --coverage
```

The Python driver derives constructors, available bind versions, typed
arguments and destructors from the wire manifest and observed registry.
Individual templates supply stimulus for stateful clauses. Each query
contains a connection, a finite ordered setup, the target, and candidate
destructors. Every command carries its proposed normalized observations.
The Lean search visits setup subsequences breadth first and requires the
target's operations to carry the requested clause. An explicit
environment operation can require a corresponding observation. Live
resources with a supplied destructor must retire on a successful path.
For an expected protocol error the connection ends at the matched error.
The generated wire program includes completed roundtrip attempts and a
client disconnect.

`frontier_sound` proves that each retained path follows the same relation
as replay. `verifiedTarget_sound` applies it to the positive witness that
both reaches the named clause and completes the teardown checks. The
default per-query search limit is 4,096 expanded states, with frontier
width 128 for witness verification. Minimality concerns the setup's finite
subsequences, measured in commands. Unavailable events, XML-open outcomes
and additional argument domains can require protocol-specific tests.
The `--legacy` Lean entry point preserves the small typed Core and XDG
domains for the existing gap and overlap controls.

A synthetic expected observation tests model reachability. The recorded
suite compares the actual client session, including skips, returned
errors and delivered events. Only recorded accepted evidence contributes
to `coverage.md`. A synthetic fixture, a direct cross-connection check or
an abnormal recorder result belongs with its protocol evidence.
