# Idle inhibition divergence triage

Two specification gaps and zero confirmed idle-inhibition deviations or remaining model bugs. The gaps concern the visibility threshold and when an inhibitor created on a hidden surface counts as established. [Gap and overlap audit](../gaps/idle-inhibit.md) · [Machine-readable findings](idle-inhibit.json)

The native XDG/Seat baseline and the same slice with idle inhibition each replayed 319 matching corpus recordings and 189 recorded targeted controls. No targeted program directly requested idle inhibition. The suite separately reported two unrecorded and two abnormal controls. The idle-inhibition slice took 12.69 seconds and the baseline took 20.50 seconds with zero tool failures in both. Three of eight clauses had coverage. [Replay](../runs/phase3-idle-inhibit-worker/replay.tsv) · [Baseline](../runs/phase3-idle-inhibit-worker/baseline.tsv) · [Timing](../runs/phase3-idle-inhibit-worker/time.log)

| Verdict | XDG and Seat | With idle inhibition |
| --- | ---: | ---: |
| Consistent | 396 | 400 |
| Inconclusive | 1,101 | 1,096 |
| Divergence | 7 | 8 |

The four newly consistent `c0` prefixes are `00263`, `00411`, `00636`, and `01584` in `programs-all`. The eighth divergent verdict moved from an unsupported inhibitor constructor at op 30 to the existing XDG duplicate-toplevel error in `01737`. A previously constructed `xdg_surface` receives a second `get_toplevel` at op 79. The archived error is `xdg_wm_base:0` at op 91. The relevant XDG finding is `xdg-shell/duplicate-role-error`, whose stand-alone control is `targeted/double-role.wlfz`. [Program](../programs-all/01737.wlfz#L80) · [Recording](../runs/pilot/programs-all/01737/repro.log) · [XDG triage](xdg-shell.md#d2-already-constructed-surface-reports-a-role-mismatch)

All 18 exported proofs compiled with axiom sets consisting of `propext`, `Classical.choice`, and `Quot.sound`. The generated declarations match the archived XML. [Axiom audit](../runs/phase3-idle-inhibit-worker/build.log) · [Wire types](../model/Wayland/Wire/IdleInhibit.lean)

## Phase 4 lifecycle and idle notices

- A mapped layer surface has a live inhibitor when the 40 ms input-only
  notification idles at operation 27. Its sensitive counterpart idles
  after inhibitor destruction, at operation 31.
  [Visible-inhibition control](../generated/idle-inhibit/zwp_idle_inhibitor_v1.effect.honor_visible_surface.wlfz)
- Layer-shell and XDG null-buffer commits release the mapped buffer.
  Fresh 40 ms input-only timers idle after unmap. The corresponding
  sensitive timers idle after the inhibitor is destroyed. The
  half-width and full-width overlay batches and workspace-switch run
  similarly establish observed surface operations and timer behavior.
  [Layer unmap](../generated/idle-inhibit/zwp_idle_inhibitor_v1.effect.hidden_surface.wlfz) ·
  [XDG unmap](../generated/idle-inhibit/control-unmap-xdg.wlfz) ·
  [Opaque cover](../generated/idle-inhibit/gap-partial-and-full-occlusion.wlfz) ·
  [Workspace change](../generated/idle-inhibit/gap-visibility-workspace-transition.wlfz)
- The creation and visibility order changes which notifications arrive.
  When the layer surface is already mapped, the sensitive timer resumes
  at inhibitor creation and only the input-only timer idles after later
  activity. When creation precedes mapping, both notices stay idle
  through mapping and both idle again after a virtual-pointer motion.
  The unconfigured-surface case places creation after both idle notices
  and keeps the surface hidden, exercising the setup for overlapping
  suppressors.
  [Mapped at creation](../generated/idle-inhibit/control-preexisting-idle-visible.wlfz) ·
  [Mapped after creation](../generated/idle-inhibit/zwp_idle_inhibitor_v1.effect.preexisting_idle_cycle.wlfz) ·
  [Overlap control](../generated/idle-inhibit/overlap-hidden-preexisting-idle.wlfz)

The timers provide indirect observations. The XML defines a minimum
timeout and the model receives visibility and actual compositor idle
state as environment inputs. The nine whole traces are consistent.
The destroyed-surface request receives full clause evidence from its
confirmed sync. The three timer-based clauses remain open in coverage.
[Recording and replay audit](../generated/idle-inhibit/README.md) ·
[XML](../../../protocols/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml#L55)
