# Layer-shell protocol gaps

The model uses independent constructor and commit fault clauses. Each definite
fault requires a terminal error even when the reporting identity is open.
It links each successful popup assignment through the shared core popup table.
Surface geometry and focus arbitration remain compositor-selected. The
recordings use a headless sway archive. Operation indices in the triage are
zero-based. [XML](../../../protocols/wlroots/wlr-layer-shell-unstable-v1.xml) ·
[Triage](../divergences/layer-shell.md)

## Construction, attachment and lifecycle

- The constructor raises an error when “another role is already assigned.”
  Core permits giving the current role again unless the interface forbids it.
  The duplicate-live probe receives the manager's `role` error. The
  same-role constructor succeeds after the old resource is destroyed.
  The layer interface needs a rule for a second resource with the same
  permanent role. [Live control](../targeted/layer-shell/same-role-live.wlfz) ·
  [Retired control](../targeted/layer-shell/same-role-retired.wlfz) ·
  [Core role XML](../../../protocols/wayland/wayland.xml#L1478)
- The client “must acknowledge it and is then allowed to attach a buffer to
  map the surface.” The pre-configure attach-only probe establishes a
  missing mandatory error under the preceding sentence. The separate
  post-configure probe leaves the attachment pending and completes its
  roundtrips before any acknowledgement. The buffered-commit control
  receives surface code 2 with the message that the surface was never
  configured, but code 2 is `invalid_anchor`. Clarify if the post-configure
  prohibition applies immediately to pending attachments or to attachment
  used to map, and name the error identity. Whether other buffer-affecting
  core requests qualify as manipulation also remains open. [Attach-only control](../targeted/layer-shell/early-attach.wlfz) ·
  [Buffered-commit control](../targeted/layer-shell/before-ack-commit.wlfz)
- The closed event says “Further changes to the surface will be ignored.”
  The output-disable probe receives `closed`, then the explicit malformed
  anchor bitfield gets `invalid_anchor`. The XML could require ignoring
  state updates while still validating request arguments. The model admits
  an inconclusive gap for the malformed-anchor case and ignores ordinary
  changes after closure. The probe depends on a recorded output-control
  environment step. [Program](../targeted/layer-shell/output-close.wlfz) ·
  [Recording](../runs/layer-shell/targeted/layer-shell/output-close/repro.log)

## Settings and configure serials

- `ack_configure` permits multiple acknowledgements before one commit and
  says the last names the configure to which the client responds.
  The unknown-serial and same-serial-repeat probes each get
  `invalid_surface_state`. The text gives no consumption rule or
  error disposition for these cases. The model retains the issued serials
  for the current map cycle and marks its immediate duplicate and unknown
  branches open. [Unknown](../targeted/layer-shell/unknown-ack.wlfz) ·
  [Repeat](../targeted/layer-shell/duplicate-ack.wlfz)
- `set_layer` uses the manager layer enum. The invalid surface update
  reports surface code 1, which means `invalid_size`; a malformed
  constructor reports manager code 1, `invalid_layer`. The XML gives the
  update no matching error identity. [Update](../targeted/layer-shell/invalid-layer.wlfz) ·
  [Constructor](../targeted/layer-shell/invalid-construct-layer.wlfz)
- The `on_demand` enum value is marked `since="4"`. Sending it through a
  version-3 layer resource completes the recording without error. The
  version-5 request with an undefined mode triggers
  `invalid_keyboard_interactivity`. The outcome of a defined value
  outside the bound version is open. [Old version](../targeted/layer-shell/old-interactivity.wlfz) ·
  [Undefined mode](../targeted/layer-shell/invalid-interactivity.wlfz)
- `set_exclusive_edge` says, “The edge must be one the surface is anchored
  to, otherwise the invalid_exclusive_edge protocol error will be raised.”
  Zero and multiple bits survive commit and receive configure. A single
  unanchored edge reports code 4. Setting an edge and then fixing the
  anchor before commit succeeds. The model validates a single edge against
  the final pending anchor. The XML leaves zero as a possible automatic
  reset, multiple bits, and exact application timing open. [Zero](../targeted/layer-shell/exclusive-edge-zero.wlfz) ·
  [Multiple bits](../targeted/layer-shell/exclusive-edge-many.wlfz) ·
  [Invalid edge](../targeted/layer-shell/exclusive-edge-invalid.wlfz) ·
  [Edge then anchor](../targeted/layer-shell/exclusive-edge-order.wlfz)

## Popup parent

`get_popup` specifies a null-parent XDG construction and requires the
layer assignment before the popup's first commit. A single assignment
gets both initial configures. The delayed attempt reports an XDG error at
the preceding parentless commit. A repeated assignment reports an
undefined code on the live layer. Whether to reject repeat assignment
is open independently of the positive error-code deviation. [Single](../targeted/layer-shell/popup-parent.wlfz) ·
[Late](../targeted/layer-shell/popup-parent-late.wlfz) ·
[Repeat](../targeted/layer-shell/popup-parent-twice.wlfz)

The popup buffered commit survives while the layer parent has never attached
a buffer. That trace establishes processing and configure, with popup
visibility unobserved. In a separate probe, destroying a mapped layer
parent produces `xdg_popup.popup_done`. The text does not specify the
parent's mapping or retirement effects on the popup. The model carries the
parent's surface incarnation across protocol projections and observes
dismissals. It checks inherited keyboard mode for a directly layer-parented
popup. The lifetime of a parent link after layer-resource retirement,
nested inheritance and focus selection among overlapping layers remain open.
[Unmapped parent](../targeted/layer-shell/popup-parent-unmapped.wlfz) ·
[Retired parent](../targeted/layer-shell/popup-parent-destroyed.wlfz)

## Clause overlaps

The Lean witnesses execute only accepted setup requests and model
observations. They record a reachable conflict in the model. Archived
single-fault controls supply implementation evidence where listed.
No precedence edges are asserted for these pairs. [Proofs](../model/Wayland/Proto/LayerShellInvariants.lean)

| Phase | Simultaneously enabled clauses | Lean result |
| --- | --- | --- |
| Constructor | Conflicting role and attached buffer | `roleAndBufferOverlap` |
| Constructor | Conflicting role and invalid initial layer | `roleAndLayerOverlap` |
| Constructor | Attached buffer and invalid initial layer | `bufferAndLayerOverlap` |
| Constructor | Same live role and invalid initial layer | `duplicateAndLayerOverlap` |
| Constructor | Same live role and attached buffer | `duplicateAndBufferOverlap` |
| Constructor | Conflicting role and same live role | Disjoint by `incompatibleRoleExcludesDuplicate`. |
| Commit | Invalid zero dimensions and unanchored exclusive edge | `sizeAndEdgeOverlap` |
| Core attach | Invalid core offset and pre-configure buffer attach | `offsetAndEarlyAttachOverlap` |
| Core attach | Invalid core offset and post-configure unacknowledged buffer attach | `offsetAndUnackedAttachOverlap` |
| Core attach | Pre-configure and post-configure timing faults | Disjoint by `attachTimingFaultsDisjoint`. |
| Request arguments | Undefined keyboard mode and defined mode unavailable at this version | Disjoint by `interactivityFaultsDisjoint`. |
| Request arguments | Unknown and duplicate configure serials | Disjoint by `serialFaultsDisjoint`. |
| Request arguments | Automatic exclusive edge and unsupported nonzero bitfield | Disjoint by `edgeArgumentFaultsDisjoint`. |

A buffered commit before acknowledgement can be built in a raw context with
invalid dimensions, an unanchored edge, or both. The modeled initial
attach already requires a terminal error, so the archived unacknowledged
commit probe cannot isolate the commit clause. Reachability of those pairs
in the combined rely model remains unproved. A definite settings fault still requires an error if the raw state reaches the resolver with a handshake ambiguity. Malformed requests
sent after `closed` raise a separate open validation-order question.

The constructor overlap witnesses that use a different role rely on the
core's local projection of a subsurface role grant. The same-role and
commit witnesses use LayerShell and ordinary core operations directly.
`assignedParentPreservesPrivateData` checks that parent assignment changes
the selected link while preserving LayerShell private data and object
lifetime tables. `mapRequiresAcknowledgedConfigure` and
`unmapRestoresInitialState` check the map phase and reset effect.

## Phase 4 gap controls

Ten generated programs exercise named gaps that had no isolated or combined
program. Buffer scale and buffer damage before the first configure are
accepted. That leaves open whether buffer requests other than attach count as
manipulation. Each reachable pair in the overlap table now has a
combined recording, and the checker reports each one as consistent with its
named precedence gap. The compositor chose these errors:

| Pair | Reported error |
| --- | --- |
| Zero size and unanchored edge | `invalid_size` |
| Live duplicate and invalid layer | manager `invalid_layer` |
| Committed buffer and invalid layer | manager `invalid_layer` |
| Mapped live duplicate (buffer) | manager `role` |
| Subsurface role and invalid layer | manager `invalid_layer` |
| Subsurface role and committed buffer | manager `role` |
| Nonzero offset before configure | `wl_surface.invalid_offset` |
| Nonzero offset after configure, before ack | `wl_surface.invalid_offset` |

After `closed`, the compositor ignores keyboard mode 3 but rejects
anchor 16. The model leaves only the anchor case open and silently
accepts other malformed requests after closure.
[Programs and outcomes](../generated/layer-shell/README.md)
