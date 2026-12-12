# Gamma-control conformance controls

Three headless recordings completed every operation with `compositor ok`
and replayed as consistent. The new lifetime controls independently close
`zwlr_gamma_control_manager_v1.destroy.preserve_controls` and
`zwlr_gamma_control_v1.destroy.restore`, raising the archived full
coverage from 8 of 11 to 10 of 11. The composed generator emits shorter
controls for both IDs.
[Combined replay](../../runs/phase4/gamma-control/replay.tsv)

| Program | Recorded behavior | Client time |
| --- | --- | ---: |
| [Manager retirement and ownership](control-manager-retirement-retains-ownership.wlfz) | The granted control announces size 512 at op 7. After its manager retires, a request through an alias of the same output receives only `failed` at op 11. Retiring the denied control and then the owner lets a replacement obtain size 512 at op 16. [Recording](../../runs/phase4/gamma-control/control-manager-retirement-retains-ownership/repro.log) | 3 ms |
| [Output removal and regrant](control-output-revocation-and-regrant.wlfz) | Disabling the output reports `global_remove(55)` at op 7 with no `failed` through the next confirmed barrier. The old control and proxy can be destroyed. Enabling announces output global 56 at op 12, and a control of that binding then announces size 512. [Recording](../../runs/phase4/gamma-control/control-output-revocation-and-regrant/repro.log) | 9 ms |
| [Ramp-sized descriptor](control-ramp-sized-descriptor.wlfz) | A grant announces 512 elements per ramp. The program supplies a 3,072-byte SHM descriptor for three 16-bit ramps at op 6 and receives `failed` at op 7 without a fatal error. The control accepts its destructor. [Recording](../../runs/phase4/gamma-control/control-ramp-sized-descriptor/repro.log) | 43 ms |

The denial comparison reproduces the absence of `gamma_size` on the
refused control through the completed barrier. The XML says the size is
sent “immediately” on creation and lists existing exclusivity as a reason
for failure. Whether a refused control must announce a size remains open.
The output-removal control observes registry notification and regrant
without establishing physical revocation time. The destructor has a
symbolic restoration effect in the model. The output's actual gamma table
is outside the recorder's evidence.
[Gamma XML](../../../../protocols/wlroots/wlr-gamma-control-unstable-v1.xml#L80)
· [Gap audit](../../gaps/gamma-control.md)
· [Model proofs](../../model/Wayland/Proto/GammaControlInvariants.lean)

The 3,072-byte descriptor comparison records an implementation outcome
for a particular file recipe. The XML's length units remain ambiguous.
The replay models the file descriptor as opaque, leaving submission
followed by revocation and direct setting failure as explanations. The
remaining zero-full row, `zwlr_gamma_control_v1.set_gamma.inactive`,
retains the open post-failure disposition in the archived controls.
The fresh programs destroy failed controls as directed by the XML.
[Existing triage](../../divergences/gamma-control.md)

Each program ran through `tools/run-program.sh` and the combined
`replay --coverage` executable. There were zero new divergences, abnormal
summaries, skipped operations or failed control commands.

## Named gaps without programs

- `unresolvedClause`: attribution fallback: the constructor and setter clause lists partition once the observed outcome agrees with the model (grant with output available, submit with matching length); it fires only when the recorded outcome contradicts that (e.g. a grant on an owned output), i.e. on a compositor deviation.

