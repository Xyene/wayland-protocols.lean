# Security context protocol gaps

The model owns `wp_security_context_manager_v1` and
`wp_security_context_v1`. It retains opaque metadata by field, a proxy's
commit phase, and a separate registration snapshot. The receiver ID is a
shared incarnation. Socket readiness, the creator's origin, descriptor
hangup and external metadata validation are abstract inputs. The replay
adapter explores readiness and origin as explicit alternatives and updates
the known origin after successful creation. The archives have no descriptor
state, accepted-socket provenance, or external metadata observations.
[Protocol XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml) ·
[Model and clauses](../model/Wayland/Proto/SecurityContext.lean)

## Repetition after commit

Each metadata setter states, “It is a protocol error to call this request
twice. The already_set error is sent in this case.” The commit description
requires `already_used` for any subsequent request except destroy. A
single second setter can satisfy both rules. In archived `00988`, c0 sets
the sandbox-engine field at operation 10, commits at 15, completes sync at
17 and repeats that setter at 18. The compositor sends `already_used`
at 19. The model permits either exact code for that overlap. A different
wire error still fails attribution. `metadataFaultOverlap` reaches the
combined case and checks the single-condition repeated-set and repeated-
commit controls. [Setter XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L115) ·
[Commit XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L165) ·
[Recording](../runs/pilot/programs-all/00988/repro.log)

The three per-field duplicate rules are exclusive by method. The
`setterGuardsDisjoint` and `commitGuardDisjoint` lemmas separate successful
effects from their fatal guards. The phase distinction keeps destructor
effects legal for committed children, as the explicit XML exception
requires.

## Constructor error identity under nesting

A constructor sent by a nested client with an invalid listening
descriptor can satisfy both `nested` and `invalid_listen_fd`. The XML
also permits hiding the manager global entirely and gives no priority
between the two codes for an exposed manager. The model exposes a replay
choice for each exact fault with no generic error fallback.
`constructorFaultOverlap` proves the typed overlap from an initial
manager bind and both independent controls. The corpus covers
`invalid_listen_fd` but contains no observed nested-client constructor or
error. [XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L25) ·
[Overlap proofs](../model/Wayland/Proto/SecurityContextInvariants.lean)

Successful construction is disjoint from both guards by
`constructorGuardsDisjoint`. Object freshness is checked before processing
the extension request. The child-destruction state is separate from
manager retirement.

## Deferred validation

The commit text allows an `invalid_metadata` error to be sent eventually
when metadata conflicts with out-of-band information. It supplies no
delivery bound and leaves attribution open if the client destroys the
committed proxy while the compositor is checking. The model records the
atomic commit, permits a hidden fault on a live committed proxy with
explicit mismatch evidence, and treats the external validation and any
fault after proxy retirement as outside the archived replay slice.
`deferredValidationControls` has both simulated negative cases and the
live committed mismatch. No archived recording contains this error.
[Commit XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L165) ·
[Proofs](../model/Wayland/Proto/SecurityContextInvariants.lean)

The XML's application and instance identity clauses quantify across
connections and use sandbox-specific identifiers. The corpus cannot
test those global identity properties from independent wire streams.

## Closing descriptor and retained registration

The XML says `close_fd` will signal hangup but does not enumerate acceptable
descriptor types or an error for a descriptor that cannot signal it. The
first child in `00654` is created with a `devnull` close descriptor in
the command source. The wire log demonstrates that the child existed
because its repeated setter received `already_set`. It does not
establish a descriptor hangup or an accepted connection.
`hangupDisablesAccepting` checks a typed hangup on a live registration.
`creatorDisconnectKeepsRegistration` frames the registration at
creator disconnection. The replay models neither signal delivery nor
continued acceptance over a new connection. [Constructor XML](../../../protocols/wayland-protocols/staging/security-context/security-context-v1.xml#L62) ·
[Recording](../runs/pilot/programs-all/00654/repro.log)
