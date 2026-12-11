# Idle inhibition gaps and coverage

## Visual relevance and idle cycles

The inhibitor description uses “becomes occluded” and “not visually relevant for the user” as conditions for suppression. It leaves the visibility threshold open, including partial occlusion and a surface spanning several outputs. The model takes a compositor-supplied visibility decision for each surface and output. The inhibitor wire interface has no event for that decision. [Idle inhibit XML](../../../protocols/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml#L60)

The same description exempts an inhibitor if the system was already idle when the inhibitor “was established.” The protocol has a create request and describes changes in visibility, with no definition of the establishment instant when a surface starts hidden. The model supplies the idle state at creation and whether the system has since de-idled as explicit environment facts. `preexistingIdleDefers` and `deidleRestoresEligibleInhibition` prove the effect under those facts. The recordings cannot resolve the establishment instant from resource creation alone. [Idle inhibit XML](../../../protocols/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml#L67) · [Proofs](../model/Wayland/Proto/IdleInhibitInvariants.lean)

In `01584.wlfz`, requests 31 and 32 create separate inhibitor incarnations on the same XDG surface. Sync 35 corroborates both creations. Request 44 retires the second incarnation and sync 47 completes. The recording establishes these resource lifetimes and leaves their inhibition effects unobserved. `inhibitorsOutliveManagerAndEachOther` checks the model's independent lifetimes and the remaining resource's effect with supplied visibility. [Program](../programs-all/01584.wlfz#L32) · [Recording](../runs/pilot/programs-all/01584/repro.log)

The idle-notify protocol gives an indirect observation where an active inhibitor prevents a transition to idle. Input-only notices ignore inhibitors. The inhibition-sensitive condition can depend on surfaces on any connection, and the archived replay has no complete visibility or activity timeline. The idle inhibitor adapter therefore checks resource lifetimes independently and leaves the environment conditions for idle-sensitive notifications open. [Idle notify XML](../../../protocols/wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml#L85)

## Clauses and overlap audit

| Phase | Clause | Witness rows |
| --- | --- | ---: |
| Receiver | `zwp_idle_inhibit_manager_v1.bind.manager` | 35 |
| Arguments | `zwp_idle_inhibit_manager_v1.create_inhibitor.associate` | 95 |
| Effect | `zwp_idle_inhibit_manager_v1.destroy.retire_manager` | 0 |
| Effect | `zwp_idle_inhibitor_v1.destroy.remove_effect` | 11 |
| State | `zwp_idle_inhibitor_v1.effect.destroyed_surface` | 0 |
| State | `zwp_idle_inhibitor_v1.effect.hidden_surface` | 0 |
| State | `zwp_idle_inhibitor_v1.effect.preexisting_idle_cycle` | 0 |
| State | `zwp_idle_inhibitor_v1.effect.honor_visible_surface` | 0 |

The four request clauses are separated by their actions and receivers. Both destructor effects occupy the effect phase and dispatch on different receiver interfaces. The constructor's fresh ID and live surface guard selects creation. The complementary branch uses the common object error. `duplicateIncarnationRejected` and `managerIsNotASurface` give reachable examples of each failing precondition. No recorded typed request reached either branch as a covered error. A malformed bind in `00455.wlfz` requested v6 from a v1 global. The version guard left core registry error attribution inconclusive, and the recording reports a `wl_registry` error. [Program](../programs-all/00455.wlfz#L18) · [Recording](../runs/pilot/programs-all/00455/repro.log)

The four inhibition clauses apply together at the state phase. The destroyed-surface clause requires absent surface metadata, and each other clause requires a live surface. Hidden visibility and waiting for de-idle can both hold and each suppresses inhibition. `overlappingSuppressors_reachable` constructs that case. The honor clause requires visibility and completion of any wait for de-idle, making it exclusive with either suppressor. `effectOverlap_compatible` proves all enabled pairs agree. The XML supplies no precedence edges for the group. [Model](../model/Wayland/Proto/IdleInhibit.lean) · [Proofs](../model/Wayland/Proto/IdleInhibitInvariants.lean)

The surface-destroy observation can mark the loss of eligibility when the shared core retires a surface that still has a live inhibitor. No scoped witness did so. The reachability proofs check manager destruction, independent inhibitor destruction, suppression on later surface destruction, and final destruction of the now-inactive inhibitor. The hidden, preexisting-idle, and honored clauses need visibility or activity evidence absent from the recorded prefixes. [Replay adapter](../model/Wayland/Proto/IdleInhibitReplay.lean) · [Coverage replay](../runs/phase3-idle-inhibit-worker/replay.tsv)
