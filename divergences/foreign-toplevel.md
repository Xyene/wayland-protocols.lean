# Foreign toplevel replay and triage

The Wlr manager and ext list models share handle staging and use separate XML clauses for each protocol's lifetime. The proof build completed all 59 jobs. Its 22 theorem audits use `propext`, `Classical.choice` and `Quot.sound` where needed. The standard-axiom output is in [the build log](../runs/phase3-foreign-toplevel-worker/final-build.log).

The XDG, foreign-toplevel and image-copy capture slice used 21 pilot and 1,205 extended recordings in 42.12 s, with zero tool failures. The targeted tree contained no matching programs. The checker reported 1,324 consistent, 12 divergent and 4,385 inconclusive connection prefixes. XDG-only replay independently reproduced all 12 divergences, all tied to prior XDG requests and errors. The assigned archive slice reached 33 of 38 foreign-toplevel clause IDs and provided 62 toplevel capture-source creation matches in 42 programs. [Replay](../runs/phase3-foreign-toplevel-worker/replay-final.tsv), [divergence comparison](../runs/phase3-foreign-toplevel-worker/triage.txt)

## Confirmed deviation

**An initial Wlr handle batch omits state.** At confirmed roundtrip op 55 in the single-client, 97-operation [04219](../programs-all/04219.wlfz), two bindings at versions 2 and 3 each announce a handle for the second mapped window. Each handle receives `title`, `app_id` and `done`. Neither receives `state` at that roundtrip or later. An initial batch in the same recording provides a positive control. The XML says, “This event is emitted immediately after the zlw_foreign_toplevel_handle_v1 is created and each time the toplevel state changes, either because of a compositor action or because of a request in this protocol.” Even a toplevel with no state flags can send an empty array. [Recording](../runs/pilot/programs-all/04219/repro.log), [Wlr XML](../../../protocols/wlroots/wlr-foreign-toplevel-management-unstable-v1.xml)

The full XDG-plus-capture slice hits a width bound in this recording. A wider replay reaches the unsupported XDG parent-setting request before op 55. For the passive foreign-toplevel observation projection, the frontier and reference checkers both explain the prefix through op 54 and both diverge through op 55. This projection retains the manager binds, foreign-toplevel requests and events, and confirmed syncs for the client. It uses the archived `new_id`, state-array and `done` deliveries without changing their order or inferring the underlying mapped state. [Projection](../runs/phase3-foreign-toplevel-worker/04219-observer-through-55.jsonl), [native and reference verdicts](../runs/phase3-foreign-toplevel-worker/observer-check.txt)

## Protocol gaps

The [gap audit](../gaps/foreign-toplevel.md) records five gaps and their scopes. The archive shows error 0 for negative rectangle dimensions, absent ext initial title or app ID, repeated `finished` replies to repeated `stop`, and use of an ext handle after its list was destroyed. The interaction between a closed ext handle and the separate image capture source factory has no recorded invocation after observed close.

The clause IDs with no confirmed evidence are both repeat-stop clauses, Wlr output leave, rectangle removal and the ambiguous rectangle branch. The last branch is reached as an inconclusive stop by [01003](../programs-all/01003.wlfz). The [XML inventory and findings](foreign-toplevel.json) preserve the recorded rectangle ambiguity as a gap.

## Phase 4 session 4 programs

[Record](../runs/phase4/foreign-toplevel/s4/record.tsv) · [Replay](../runs/phase4/foreign-toplevel/s4/replay.tsv)

- [ext repeated stop](../generated/foreign-toplevel/ext_foreign_toplevel_list_v1.stop.repeated.wlfz):
  two back-to-back stops get two `finished` events
  (`foreign-toplevel/ext-repeat-stop`). The replay stops at op 4 with
  `foreignToplevel.stopRepeated`.
- **Gap.** [wlr repeated stop](../generated/foreign-toplevel/zwlr_foreign_toplevel_manager_v1.stop.repeated.wlfz)
  (`foreign-toplevel/wlr-repeat-stop`): two back-to-back stops end the
  connection with `wl_display.invalid_object` on object 3, the manager.
  The client dispatches no `finished`. Presumably the compositor
  destroyed the manager after the first stop, as the `finished`
  description says it will; the recording doesn't show it. The XML
  says, “The client must not send any more requests after this one.” It
  names no error. The replay stops at op 4 with `foreignToplevel.stopRepeated`.
- [Zero-width rectangle](../generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.set_rectangle.unspecified_dimensions.wlfz):
  `set_rectangle(0, 0, 0, 24)` on a live handle at op 37 is accepted with
  no error (`foreign-toplevel/rectangle-validity`; the archive shows
  `invalid_rectangle` for negative sizes). The replay stops at op 37 with
  `foreignToplevel.invalidRectangleDefinition`.
