import Wayland.Proto.FixesReplay

namespace Wayland.Fixes

open Replay

theorem privateRulesFrame {id : Id} (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Protocol.scopedRules_frame protocol outside

theorem bindRecordsVersion (c : Binding) :
    ∃ w, bindFixes.effect c = .accept w ∧ w.get c.object = some (.foreign interface) ∧
      w.data.versions.lookup c.object = some c.version := by
  exact ⟨_, rfl, by simp [World.withData, World.get, World.put],
    by simp [World.withData]⟩

theorem registryRetires (c : RegistryDestruction) :
    ∃ w events, destroyRegistry.effect c = .accept w events ∧
      w.dead.contains c.registry = true ∧ w.data = c.world.data := by
  exact ⟨_, _, rfl, by simp [World.kill], rfl⟩

theorem registryDeletionNotice (w : FWorld) (registry display wireId : Nat) :
    destroyRegistry.effect ⟨w, registry, some (display, wireId)⟩ =
      .accept (w.kill registry) [deleteNotice display wireId] := rfl

theorem deleteNoticeHasLiveRecipient
    (accepted : step s req = .ok next [deleteNotice display wireId]) :
    next.world.liveRecipient ⟨display, displayInterface, "delete_id", [(0, Lean.toJson wireId)]⟩ = true := by
  apply stepRequiresLiveRecipients accepted (deleteNotice display wireId) (by simp)
  simp [deleteNotice]

theorem ackStateClausesPartition (c : Acknowledgment) :
    Clause.active [invalidAck, earlyAck, acceptAck] .state [] c =
      if !c.availableForAck then [invalidAck]
      else if c.world.data.removals.contains c.name then [acceptAck]
      else [earlyAck] := by
  cases available : c.availableForAck <;>
    cases notice : c.world.data.removals.contains c.name <;>
      simp only [Clause.active, List.filter_cons, List.filter_nil, List.any_nil, Bool.not_false,
        ite_true, Clause.test, invalidAck, earlyAck, acceptAck, Guard.ofBool, available, notice] <;> rfl

theorem removalRecordsName (w : FWorld) (name : Nat) :
    (removal.effect (w, name)).data.removals.contains name = true := by
  simp [removal, World.withData]

theorem acceptedAckRecordsName (c : Acknowledgment) :
    ∃ w, acceptAck.effect c = .accept w ∧ w.data.acknowledged.contains c.name = true := by
  exact ⟨_, rfl, by simp [World.withData]⟩

private def display := 31
private def initialRegistry := 32
private def firstFixes := 33
private def secondRegistry := 34
private def globalName := 55

private def init : FState :=
  let state := Wayland.initial ({} : Data)
  let world := state.world.put display (.foreign displayInterface)
  {state with world := world.put initialRegistry (.foreign registryInterface)}

inductive Reachable : FState → Prop where
  | initial : Reachable init
  | request : Reachable s → step s r = .ok t events → Reachable t
  | removal (name : Nat) : Reachable s → Reachable {s with world := removal.effect (s.world, name)}

private def advance (s : FState) (r : Request Op) : FState :=
  match step s r with
  | .ok next _ => next
  | _ => s

private def bind (version : Nat) : Request Op :=
  ⟨firstFixes, interface, .core (.bind (.foreign interface) version)⟩

private def create (id : Id) : Request Op := ⟨display, displayInterface, .core (.getRegistry id)⟩
private def retire (registry : Id) : Request Op :=
  ⟨firstFixes, interface, .protocol (.destroyRegistry (some registry) (some (display, 2)))⟩
private def ack (registry : Id) (available : Bool) : Request Op :=
  ⟨firstFixes, interface, .protocol (.acknowledge (some registry) globalName available)⟩

private def twoRegistries : FState := advance (advance init (bind 1)) (create secondRegistry)
private theorem twoRegistriesReachable : Reachable twoRegistries :=
  .request (.request .initial (r := bind 1) rfl) (r := create secondRegistry) rfl

private def retired : FState := advance twoRegistries (retire initialRegistry)
private theorem retiredReachable : Reachable retired :=
  .request twoRegistriesReachable (r := retire initialRegistry) rfl

theorem destructionFramesOtherRegistry :
    ∃ s, Reachable s ∧ s.world.dead.contains initialRegistry = true ∧
      s.world.get secondRegistry = some (.foreign registryInterface) ∧
      s.world.get firstFixes = some (.foreign interface) :=
  ⟨retired, retiredReachable, rfl, rfl, rfl⟩

theorem retirementPreventsSameIncarnationReuse :
    ∃ s, Reachable s ∧ step s (create initialRegistry) = .protocolError ⟨1, displayInterface, 0⟩ ∧
      step s (retire initialRegistry) = .protocolError ⟨display, displayInterface, 0⟩ ∧
      ∃ t events, step s (create 35) = .ok t events ∧ t.world.get 35 = some (.foreign registryInterface) :=
  ⟨retired, retiredReachable, rfl, rfl, _, _, rfl, rfl⟩

theorem versionAndRetiredArgumentReachable :
    ∃ s, Reachable s ∧
      ackBeforeVersion.Enabled ⟨s.world, firstFixes, some initialRegistry, globalName, false⟩ ∧
      invalidRegistry.Enabled ⟨s.world, some initialRegistry⟩ ∧
      step s (ack initialRegistry false) = .protocolError ⟨display, displayInterface, 1⟩ :=
  ⟨retired, retiredReachable, rfl, rfl, rfl⟩

private def versionTwo : FState := advance init (bind 2)
private theorem versionTwoReachable : Reachable versionTwo := .request .initial (r := bind 2) rfl

theorem acknowledgmentChoicesReach :
    ∃ s, Reachable s ∧ step s (ack initialRegistry false) = .protocolError ⟨firstFixes, interface, 0⟩ ∧
      step s (ack initialRegistry true) = .unspecified {name := "fixes.ackBeforeObservedRemoval"} ∧
      ∃ heard t events, Reachable heard ∧ step heard (ack initialRegistry true) = .ok t events ∧
        t.world.data.acknowledged.contains globalName = true :=
  ⟨versionTwo, versionTwoReachable, rfl, rfl, _, _, _, .removal globalName versionTwoReachable, rfl, rfl⟩

#print axioms privateRulesFrame
#print axioms bindRecordsVersion
#print axioms registryRetires
#print axioms registryDeletionNotice
#print axioms deleteNoticeHasLiveRecipient
#print axioms ackStateClausesPartition
#print axioms removalRecordsName
#print axioms acceptedAckRecordsName
#print axioms destructionFramesOtherRegistry
#print axioms retirementPreventsSameIncarnationReuse
#print axioms versionAndRetiredArgumentReachable
#print axioms acknowledgmentChoicesReach

end Wayland.Fixes
