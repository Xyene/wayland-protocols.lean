import Wayland.Proto.LayerShell

namespace Wayland.LayerShell

inductive Reachable : State Data → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | observe : Reachable s → Reachable {s with world := observeWorld s.world event}

theorem permanentRole (h : Wayland.step rules s r = .ok next events)
    (old : s.roles surface = some role) : next.roles surface = some role :=
  stepKeepsRole h old

theorem retiredRoleRejectsRequests (_ : Reachable s)
    (dead : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead dead

theorem unmapRestoresInitialState (l : LayerSurface) (mapped : l.phase = .mapped) :
    let next := l.commit false
    next.phase = .fresh ∧ next.configures = [] ∧ next.respondingTo = none ∧
      next.current = {layer := l.initialLayer} ∧ next.pending = next.current := by
  simp [LayerSurface.commit, LayerSurface.reset, mapped]

theorem mapRequiresAcknowledgedConfigure (l : LayerSurface) (mapped : l.phase ≠ .mapped)
    (buffer : Bool) (transition : (l.commit buffer).phase = .mapped) :
    l.phase = .configured ∧ buffer = true := by
  cases phase : l.phase <;> cases buffer <;>
    simp_all [LayerSurface.commit]

theorem closedRequestLeavesWorld (w : World Data) (id : Id) (l : LayerSurface) (op : Op)
    (closed : l.phase = .closed)
    (ordinary : closedInvalidAnchor.test (⟨w, id, l⟩, op) = false)
    (wellFormed : closedMalformedChange.test (⟨w, id, l⟩, op) = false) :
    layerRequest w id l op = .accept w [] none [ignoreClosed.id] := by
  change closedInvalidAnchor.guard.test (⟨w, id, l⟩, op) = false at ordinary
  change closedMalformedChange.guard.test (⟨w, id, l⟩, op) = false at wellFormed
  simp [layerRequest, whenEnabled, ordinary, wellFormed, ignoreClosed, Guard.ofDecidable,
    Clause.test, Decision.ofClause, Decision.withClauses, closed]

theorem incompatibleRoleExcludesDuplicate (c : Construction)
    (role : incompatibleRole.Enabled c) : ¬ duplicateLayer.Enabled c := by
  change c.state.roleConflicts c.surface surfaceIface = true at role
  change ¬ (c.wl.roleObject.isSome && !c.state.roleConflicts c.surface surfaceIface) = true
  simp [role]

theorem interactivityFaultsDisjoint (c : RequestContext × Nat)
    (mode : invalidInteractivity.Enabled c) : ¬ unavailableInteractivity.Enabled c := by
  change 3 ≤ c.2 at mode
  change ¬ (c.2 = 2 ∧ c.1.layer.version < 4)
  omega

theorem serialFaultsDisjoint (c : RequestContext × Serial)
    (missing : unknownSerial.Enabled c) : ¬ duplicateSerial.Enabled c := by
  change (!c.1.layer.configures.contains c.2) = true at missing
  change ¬ (c.1.layer.configures.contains c.2 && c.1.layer.respondingTo == some c.2) = true
  intro duplicate
  rw [(Bool.and_eq_true_iff.mp duplicate).1] at missing
  cases missing

theorem edgeArgumentFaultsDisjoint (edge : Nat)
    (automatic : automaticEdge.Enabled edge) : ¬ edgeBitfield.Enabled edge := by
  change edge = 0 at automatic
  subst edge
  change ¬ (false && _) = true
  decide

theorem attachTimingFaultsDisjoint (c : RequestContext × Bool)
    (preConfigure : attachBeforeConfigure.Enabled c) : ¬ attachBeforeAck.Enabled c := by
  change (c.2 && (c.1.layer.phase == .fresh ||
     (c.1.layer.phase == .configuring && c.1.layer.configures.isEmpty))) = true at preConfigure
  change ¬ (c.2 && c.1.layer.phase == .configuring && !c.1.layer.configures.isEmpty) = true
  intro postConfigure
  obtain ⟨withPhase, nonempty⟩ := Bool.and_eq_true_iff.mp postConfigure
  have phase := eq_of_beq (Bool.and_eq_true_iff.mp withPhase).2
  have observed := (Bool.and_eq_true_iff.mp preConfigure).2
  rw [phase] at observed
  change c.1.layer.configures.isEmpty = true at observed
  rw [observed] at nonempty
  cases nonempty

theorem assignedParentPreservesPrivateData (c : Parenting) :
    ∃ (w : World Data), assignPopupParent.effect c = .accept w ∧
      w.data = c.context.world.data ∧ w.live = c.context.world.live ∧
      w.dead = c.context.world.dead ∧
      w.popup c.popup = some {c.link with externalParent := some c.context.layer.surface} := by
  refine ⟨_, rfl, rfl, rfl, rfl, ?_⟩
  simp [World.popup, World.putPopup]

private def core (object : Id) (interface : String) (op : CoreOp) : Request Op :=
  ⟨object, interface, .core op⟩

private def request (object : Id) (interface : String) (op : Op) : Request Op :=
  ⟨object, interface, .protocol op⟩

private def runPrefix (s : State Data) : List (Request Op) → Option (State Data)
  | [] => some s
  | r :: rs =>
    match Wayland.step rules s r with
    | .ok next _ => runPrefix next rs
    | _ => none

private theorem runPrefix_reachable (base : Reachable s) (run : runPrefix s requests = some next) :
    Reachable next := by
  induction requests generalizing s next with
  | nil =>
    have same : s = next := Option.some.inj run
    simpa [← same] using base
  | cons r rs ih =>
    simp only [runPrefix] at run
    split at run
    · rename_i reached events accepted
      exact ih (.request base accepted) run
    all_goals contradiction

private def emptySurfaceRequests : List (Request Op) :=
  [core 3 "wl_compositor" (.bind (.compositor 6) 6),
   core 4 managerIface (.bind (.foreign managerIface) 5),
   core 3 "wl_compositor" (.createSurface 5)]

-- A local rely projection gives the real subsurface role through Core.
private def addSubsurface : List (Request Op) :=
  [core 7 "wl_subcompositor" (.bind (.foreign "wl_subcompositor") 1),
   core 7 "wl_subcompositor" (.foreignRole 5 (some 8) "wl_subsurface")]

private def pendingBuffer : List (Request Op) :=
  [core 5 "wl_surface" (.attach true 0 0)]

private def owningLayer : List (Request Op) :=
  [request 4 managerIface (.getLayerSurface 6 5 none 2 "panel" 5)]

private def ready (requests : List (Request Op)) : State Data :=
  (runPrefix (Wayland.initial {}) (emptySurfaceRequests ++ requests)).getD (Wayland.initial {})

private def construction (s : State Data) (layer : Nat) : Construction :=
  ⟨s, 4, 9, 5, (s.world.surface 5).getD {version := 6}, none, layer, "panel", 5⟩

private def finalConstructor (layer : Nat) : Request Op :=
  request 4 managerIface (.getLayerSurface 9 5 none layer "panel" 5)

private def constructorOverlap : GapReason :=
  {name := "layerShell.constructorPrecedence", requiresError := true}

theorem roleAndBufferOverlap :
    ∃ s, Reachable s ∧ incompatibleRole.Enabled (construction s 2) ∧
      bufferedSurface.Enabled (construction s 2) ∧
      Wayland.step rules s (finalConstructor 2) = .unspecified constructorOverlap := by
  refine ⟨ready (addSubsurface ++ pendingBuffer), ?_, rfl, rfl, rfl⟩
  exact runPrefix_reachable .initial
    (requests := emptySurfaceRequests ++ (addSubsurface ++ pendingBuffer)) rfl

theorem roleAndLayerOverlap :
    ∃ s, Reachable s ∧ incompatibleRole.Enabled (construction s 4) ∧
      invalidInitialLayer.Enabled (construction s 4) ∧
      Wayland.step rules s (finalConstructor 4) = .unspecified constructorOverlap := by
  refine ⟨ready addSubsurface, ?_, rfl, by change (4 : Nat) > 3; decide, rfl⟩
  exact runPrefix_reachable .initial (requests := emptySurfaceRequests ++ addSubsurface) rfl

theorem bufferAndLayerOverlap :
    ∃ s, Reachable s ∧ bufferedSurface.Enabled (construction s 4) ∧
      invalidInitialLayer.Enabled (construction s 4) ∧
      Wayland.step rules s (finalConstructor 4) = .unspecified constructorOverlap := by
  refine ⟨ready pendingBuffer, ?_, rfl, by change (4 : Nat) > 3; decide, rfl⟩
  exact runPrefix_reachable .initial (requests := emptySurfaceRequests ++ pendingBuffer) rfl

theorem duplicateAndLayerOverlap :
    ∃ s, Reachable s ∧ duplicateLayer.Enabled (construction s 4) ∧
      invalidInitialLayer.Enabled (construction s 4) ∧
      Wayland.step rules s (finalConstructor 4) = .unspecified constructorOverlap := by
  refine ⟨ready owningLayer, ?_, rfl, by change (4 : Nat) > 3; decide, rfl⟩
  exact runPrefix_reachable .initial (requests := emptySurfaceRequests ++ owningLayer) rfl

private def configuredLayer : State Data :=
  ready (owningLayer ++ [request 6 surfaceIface (.setSize 8 8), core 5 "wl_surface" .commit])

private def withConfigure : State Data :=
  {configuredLayer with world := observeWorld configuredLayer.world (.configure 6 42)}

private theorem withConfigure_reachable : Reachable withConfigure := by
  apply Reachable.observe
  exact runPrefix_reachable .initial (requests :=
    emptySurfaceRequests ++ (owningLayer ++
      [request 6 surfaceIface (.setSize 8 8), core 5 "wl_surface" .commit])) rfl

theorem duplicateAndBufferOverlap :
    ∃ s, Reachable s ∧ duplicateLayer.Enabled (construction s 2) ∧
      bufferedSurface.Enabled (construction s 2) ∧
      Wayland.step rules s (finalConstructor 2) = .unspecified constructorOverlap := by
  let requests := request 6 surfaceIface (.ackConfigure 42) :: pendingBuffer
  refine ⟨(runPrefix withConfigure requests).getD withConfigure, ?_, rfl, rfl, rfl⟩
  exact runPrefix_reachable withConfigure_reachable (requests := requests) rfl

private def pendingInvalidSettings : List (Request Op) :=
  owningLayer ++ [request 6 surfaceIface (.setExclusiveEdge 1)]

private def commitContext (s : State Data) : CommitContext :=
  let fallback : LayerSurface := {
    surface := 5, version := 5, output := none, namespaceName := "panel", initialLayer := 2
    pending := {layer := 2}, current := {layer := 2}}
  ⟨⟨s.world, 6, (findLayer s.world 6).getD fallback⟩, ((s.world.surface 5).getD {version := 6}).commit⟩

theorem sizeAndEdgeOverlap :
    ∃ s, Reachable s ∧ commitInvalidSize.Enabled (commitContext s) ∧
      commitInvalidEdge.Enabled (commitContext s) ∧
      Wayland.step rules s (core 5 "wl_surface" .commit) =
        .unspecified {name := "layerShell.commitPrecedence", requiresError := true} := by
  refine ⟨ready pendingInvalidSettings, ?_, rfl, rfl, rfl⟩
  exact runPrefix_reachable .initial (requests := emptySurfaceRequests ++ pendingInvalidSettings) rfl

theorem offsetAndEarlyAttachOverlap :
    ∃ s, Reachable s ∧ Wayland.step rules s (core 5 "wl_surface" (.attach true 1 0)) =
      .unspecified {name := "layerShell.attachPrecedence", requiresError := true} := by
  refine ⟨ready owningLayer, ?_, rfl⟩
  exact runPrefix_reachable .initial (requests := emptySurfaceRequests ++ owningLayer) rfl

theorem offsetAndUnackedAttachOverlap :
    ∃ s, Reachable s ∧ Wayland.step rules s (core 5 "wl_surface" (.attach true 1 0)) =
      .unspecified {name := "layerShell.attachPrecedence", requiresError := true} :=
  ⟨withConfigure, withConfigure_reachable, rfl⟩

#print axioms permanentRole
#print axioms retiredRoleRejectsRequests
#print axioms unmapRestoresInitialState
#print axioms mapRequiresAcknowledgedConfigure
#print axioms closedRequestLeavesWorld

#print axioms incompatibleRoleExcludesDuplicate
#print axioms interactivityFaultsDisjoint
#print axioms serialFaultsDisjoint
#print axioms edgeArgumentFaultsDisjoint
#print axioms attachTimingFaultsDisjoint
#print axioms assignedParentPreservesPrivateData
#print axioms roleAndBufferOverlap
#print axioms roleAndLayerOverlap
#print axioms bufferAndLayerOverlap
#print axioms duplicateAndLayerOverlap
#print axioms duplicateAndBufferOverlap
#print axioms sizeAndEdgeOverlap
#print axioms offsetAndEarlyAttachOverlap
#print axioms offsetAndUnackedAttachOverlap

end Wayland.LayerShell
