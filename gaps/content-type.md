# Content type v1 gaps and clause audit

## Unlisted content type

The `type` enum lists `none`, `photo`, `video` and `game`.
`set_content_type` takes the enum as a wire `uint` and describes the value as
a hint. The XML leaves the disposition of an unlisted value open. The
model stops with `contentType.unlistedType` for a live surface and treats
an inert object's setter as a no-op. `unlistedTypeReachable` proves that a
live object can receive an unlisted value through normal request dispatch.
[Enum and setter](../../../protocols/wayland-protocols/staging/content-type/content-type-v1.xml#L81)

Connection `c0` of `03787` binds the manager, creates a plain surface and
constructs its content object. It sends value 9 at operation 5, commits at
operation 6 and completes the roundtrip at operation 7 without a `c0`
protocol error. The raw log retains these operations. The normalized
trace marks the start of `c0` incomplete, so the scoped checker stops
before the request. The roundtrip establishes processing through the
request and says nothing about the resulting content hint.
[Program](../programs-all/03787.wlfz) · [Recording](../runs/pilot/programs-all/03787/repro.log)

## Underspecified bind error attribution

The registry announces the implemented version. The model rejects a
known positive request for a higher version with an open error identity.
A version-zero bind remains a separate inconclusive case. In `04125`,
the client asks for manager v6 at operation 15 after a v1 advertisement
and receives `wl_registry:0` at operation 86. The `global` event and `bind`
descriptions leave the reporting object and error code open.
[Registry XML](../../../protocols/wayland/wayland.xml#L140) ·
[Program](../programs-all/04125.wlfz) · [Recording](../runs/pilot/programs-all/04125/repro.log)

## Clause overlap and shared state

| Phase | Clauses compared | Checked result |
| --- | --- | --- |
| Receiver | Bind at advertised version and unsupported-version bind | `bindingPartition` proves the two guards are complements. |
| State | Fresh association and second association on a surface | `constructorPartition` proves the guards are complements after receiver and argument validation. `duplicateAcrossManagers` reaches the rejecting case using a different manager binding. |
| Effect | Valid setter, unknown setter, live destroy, inert setter and inert destroy | `exactlyOneChildClause` proves that one of the five clauses is active for every validated child request. Guards partition the surface-liveness and request cases. |
| Effect | Manager destructor and child effects | The receivers have different interfaces. `managerDestroyFramesChildren` proves manager retirement preserves all child associations. |

`uniqueAssociations` proves the association table has distinct child and
surface incarnations. `surfaceRetirementMakesChildInert` reaches an inert
child and verifies that it still accepts destruction. The protocol owns
no `wl_surface` primary rules and grants no role.

The child destructor queues `none` and clears the association immediately.
`destructionStagesResetThroughReplacement` proves that a replacement
child leaves the staged reset in place and that a commit applies it.
`synchronizedCommitSnapshotsContentType` checks the same shared property
path through a child and parent commit. A later, uncommitted child setter
stays pending when the parent applies the earlier cached value.
The hint's rendering or hardware use is compositor policy.
[Lean proofs](../model/Wayland/Proto/ContentTypeInvariants.lean) ·
[Content object XML](../../../protocols/wayland-protocols/staging/content-type/content-type-v1.xml#L60)
