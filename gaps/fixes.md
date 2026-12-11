# Wayland fixes

The archived registry offers `wl_fixes` version 1. The local XML also defines
version 2 and `ack_global_remove`. The model checks both versions. A bind records
its negotiated version. Destroying one `wl_fixes` proxy retires only that proxy.
A registry destructor validates and retires the argument incarnation. When the
wire ID is known, the decision requires `wl_display.delete_id` with that ID on
the live connection display. The initial registry comes from the recorder's
connection setup. Explicit `wl_display.get_registry` creates a distinct tracked
incarnation. [Protocol XML](../../../protocols/wayland/wayland.xml#L3382)

## Clause overlaps

| Pair | Classification |
| --- | --- |
| Valid and unsupported bind version | Disjoint for a common version limit. When the offered version is narrower than the XML interface version, advertised version validation precedes creation. The `global` field describes the version that this global implements. |
| Wrong registry argument and registry destruction | Disjoint on the same argument. A valid argument is a live `wl_registry`. |
| Unsupported acknowledgment version and invalid registry argument | Reachable together after retiring the registry on a v1 object. The method is absent at v1, so receiver version validation precedes decoding its v2-only argument. `versionAndRetiredArgumentReachable` checks the version error even though a retired argument alone would produce a different display error. |
| Invalid acknowledgment, early acknowledgment and accepted acknowledgment | Mutually exclusive and exhaustive in the supported state phase. `ackStateClausesPartition` checks the three-way case split. |
| Fixes and registry destruction | Distinct receivers and state effects. `destructionFramesOtherRegistry` checks that destroying one registry keeps another registry and the `wl_fixes` proxy live. |

The archive sends `bind!` for v255 despite the registry's v1 offer. It responds
with `wl_registry:0` in `01092` and `01880`. The core version advertisement
states what the global implements. The bind description supplies no named error
or reporting object for a version above that advertisement. The model uses a
mandatory-error gap with an open identity. [Registry XML](../../../protocols/wayland/wayland.xml#L140) · [01092 recording](../runs/pilot/programs-all/01092/repro.log)

## Registry resources and retirement evidence

The `get_registry` description says that its server-side resources can only be
released when the client disconnects and distinguishes client-side proxy
destruction. `destroy_registry` adds a protocol request that destroys the server
registry object and emits a deletion acknowledgment. The two descriptions do
not identify any separate per-client resources that may still remain until
disconnect. The model records resource incarnation retirement and the notice as
separate behavior. It has no effect for server memory consumption.
[Core constructor](../../../protocols/wayland/wayland.xml#L55) · [Fixes destructor](../../../protocols/wayland/wayland.xml#L3400)

In `01014`, `c3` creates, destroys and completes a roundtrip on the same
connection at operations 19–21. In `01765`, `c1` destroys the explicit registry,
the initial registry and then the fixes object at operations 18–20 before its
roundtrip. These barriers establish request processing. The archive exposes no
`wl_display.delete_id` delivery, so it cannot independently confirm that notice's
wire ID or the reclamation time. A registry event dispatched after a destroy
request could have been sent before retirement. Cross-client state remains
outside the recorded projection. [01014 recording](../runs/pilot/programs-all/01014/repro.log) · [01765 recording](../runs/pilot/programs-all/01765/repro.log)

The focused reuse control receives the explicit registry's advertisements on
wire ID 4, retires that registry at operation 4, and completes a roundtrip at
operation 5. A `wl_output` bind at operation 7 succeeds under the same wire ID.
In a separate control, the client retires its initial registry and completes a
roundtrip before disabling the headless output. It dispatches `global_remove`
on the surviving registry. These traces corroborate reuse and continued
notification delivery on the retained registry. The exact delivery of
`delete_id` and residual server allocations remain unobserved.
[Reuse control](../generated/fixes/control-registry-id-reuse.wlfz) ·
[Removal control](../generated/fixes/control-removal-after-registry-retirement.wlfz)

## Global removal acknowledgments

Global removal can happen before a client's notification is delivered. Global
resource destruction also depends on acknowledgments by other clients. For a
version-2 request, whether the name still denotes a removed global is an
explicit server/environment fact. A name unavailable for acknowledgment causes
`invalid_ack_remove`. A name available before observed delivery reaches an
inconclusive ordering case. An available name with observed removal records the
acknowledgment. A subsequent request can be valid while the object still exists
or invalid after reclamation. The XML supplies no extra duplicate-ack response
or inter-client deadline. The archive does not identify a global's reuse epoch
across all registry instances, so an acknowledgment does not by itself rule out
a future `bind` of a reused numeric name. [Acknowledgment XML](../../../protocols/wayland/wayland.xml#L3416)

All four textual acknowledgment inputs were skipped by the recorder. For
example `02323` records `skip:since` for the v2 request against a v1 binding.
The preceding wrong-interface destroy is also skipped. Neither is a compositor
observation. [02323 recording](../runs/pilot/programs-all/02323/repro.log)
