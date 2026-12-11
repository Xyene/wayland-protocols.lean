import Wayland.Proto.SecurityContextReplay

namespace Wayland.SecurityContext

open Replay

theorem privateRulesFrame {id : Id}
    (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Protocol.scopedRules_frame protocol outside

theorem writeMetadata_readsNew (metadata : Metadata) (field : Field) (value : String) :
    (metadata.write field value).read field = some value := by
  cases field <;> rfl

theorem writeMetadata_framesOther (metadata : Metadata) (value : String) {other field : Field}
    (different : other ≠ field) :
    (metadata.write field value).read other = metadata.read other := by
  cases field <;> cases other <;> simp_all [Metadata.read, Metadata.write]

theorem constructorGuardsDisjoint (c : Creation) (enabled : createContext.Enabled c) :
    ¬ invalidListen.Enabled c ∧ ¬ nestedContext.Enabled c := by
  rcases c with ⟨world, receiver, newId, sandboxed, listenReady⟩
  cases sandboxed <;> cases listenReady <;> simp_all [Clause.Enabled, createContext,
    invalidListen, nestedContext, Guard.ofBool]

theorem setterGuardsDisjoint (r : Receiver) (field : Field) (name : String)
    (enabled : (setMetadataClause field).Enabled (r, name)) :
    ¬ alreadyUsed.Enabled r ∧ ¬ (alreadySet field).Enabled r := by
  have guard := (setMetadataClause field).test_reflects (r, name) |>.mpr enabled
  change (!r.current.committed && (r.current.metadata.read field).isNone) = true at guard
  cases committed : r.current.committed <;> cases previous : r.current.metadata.read field <;>
    simp_all [Clause.Enabled, alreadyUsed, alreadySet, Guard.ofBool]

theorem commitGuardDisjoint (r : Receiver) (enabled : commitContext.Enabled r) :
    ¬ alreadyUsed.Enabled r := by
  change (!r.current.committed) = true at enabled
  change ¬r.current.committed = true
  cases h : r.current.committed <;> simp_all

theorem creationInstallsLiveContext (c : Creation) :
    ∃ next, createContext.effect c = .accept next ∧
      next.get c.newId = some (.foreign contextInterface) ∧
      context next c.newId = some {} ∧ registration next c.newId = registration c.world c.newId := by
  refine ⟨_, rfl, ?_, ?_, rfl⟩
  · simp [putContext, World.withData, World.put, World.get]
  · simp [context, putContext, World.withData]

theorem setterFramesRegistration (r : Receiver) (field : Field) (name : String) :
    ∃ next, (setMetadataClause field).effect (r, name) = .accept next ∧
      next.data.registrations = r.world.data.registrations := ⟨_, rfl, rfl⟩

theorem commitSnapshotsBoth (r : Receiver) :
    ∃ next, commitContext.effect r = .accept next ∧
      context next r.id = some {r.current with committed := true} ∧
      registration next r.id = some ⟨r.current.metadata, true⟩ := by
  refine ⟨_, rfl, ?_, ?_⟩
  · simp [context, putContext, World.withData]
  · simp [registration, putContext, World.withData]

theorem managerDestroyKeepsChildren (w : ContextWorld) (id : Id) :
    ∃ next, destroyManager.effect (w, id) = .accept next ∧
      next.data.contexts = w.data.contexts ∧ next.data.registrations = w.data.registrations :=
  ⟨_, rfl, rfl, rfl⟩

theorem proxyDestroyKeepsRegistration (r : Receiver) :
    ∃ next, destroyContext.effect r = .accept next ∧
      next.data.registrations = r.world.data.registrations := ⟨_, rfl, rfl⟩

theorem creatorDisconnectKeepsRegistration (w : ContextWorld) (id : Id) :
    registration (disconnectedCreator.effect w) id = registration w id := rfl

theorem hangupDisablesAccepting {w : ContextWorld} {id : Id} (reg : Registration)
    (h : registration w id = some reg) (accepting : reg.accepting = true) :
    ∃ next, signalHangup w id = some next ∧
      registration next id = some {reg with accepting := false} := by
  refine ⟨closeRegistration.effect (w, id, reg), ?_, ?_⟩
  · simp [signalHangup, h, closeRegistration, Clause.test, Guard.ofBool, accepting]
  · simp [closeRegistration, registration, World.withData]

inductive Reachable : ContextState → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → step s req = .ok next events → Reachable next

private def perform (s : ContextState) (r : Request Op) : ContextState :=
  match step s r with
  | .ok next _ => next
  | _ => s

private theorem perform_reachable (h : Reachable s) : Reachable (perform s req) := by
  unfold perform
  split
  · exact .request h (by assumption)
  all_goals exact h

private def binding : Request Op := ⟨3, manager, .core (.bind (.foreign manager) 1)⟩
private def bound : ContextState := perform (Wayland.initial {}) binding
private def constructor (sandboxed ready last : Bool) : Request Op :=
  ⟨3, manager, .protocol (.create 4 sandboxed ready last)⟩
private def created : ContextState := perform bound (constructor false true false)
private def setApp (last : Bool) : Request Op :=
  ⟨4, contextInterface, .protocol (.setMetadata .appId "app" last)⟩
private def staged : ContextState := perform created (setApp false)
private def commit : Request Op := ⟨4, contextInterface, .protocol .commit⟩
private def committed : ContextState := perform staged commit

theorem constructorFaultOverlap :
    Reachable bound ∧
      step bound (constructor true false false) = .protocolError ⟨3, manager, 1⟩ ∧
      step bound (constructor true false true) = .protocolError ⟨3, manager, 2⟩ ∧
      step bound (constructor false false false) = .protocolError ⟨3, manager, 1⟩ ∧
      step bound (constructor true true false) = .protocolError ⟨3, manager, 2⟩ :=
  ⟨perform_reachable .initial, rfl, rfl, rfl, rfl⟩

theorem metadataFaultOverlap :
    Reachable committed ∧
      step staged (setApp false) = .protocolError ⟨4, contextInterface, 2⟩ ∧
      step committed commit = .protocolError ⟨4, contextInterface, 1⟩ ∧
      step committed (setApp false) = .protocolError ⟨4, contextInterface, 1⟩ ∧
      step committed (setApp true) = .protocolError ⟨4, contextInterface, 2⟩ :=
  ⟨perform_reachable (perform_reachable (perform_reachable (perform_reachable .initial))),
    rfl, rfl, rfl, rfl⟩

private def retiredManager : ContextState := perform created ⟨3, manager, .core .destroy⟩
private def destroyedContext : ContextState := perform committed ⟨4, contextInterface, .core .destroy⟩

theorem childSurvivesManagerDestroy :
    retiredManager.world.get 3 = none ∧
      retiredManager.world.get 4 = some (.foreign contextInterface) ∧
      ∃ next events, step retiredManager commit = .ok next events :=
  ⟨rfl, rfl, _, _, rfl⟩

theorem committedContextCanBeDestroyed :
    destroyedContext.world.get 4 = none ∧
      context destroyedContext.world 4 = none ∧
      registration destroyedContext.world 4 = some ⟨{appId := some "app"}, true⟩ :=
  ⟨rfl, rfl, rfl⟩

theorem deferredValidationControls :
    lateFault staged.world 4 true = none ∧
      lateFault committed.world 4 false = none ∧
      lateFault committed.world 4 true = some ⟨4, contextInterface, 3⟩ :=
  ⟨rfl, rfl, rfl⟩

#print axioms privateRulesFrame
#print axioms writeMetadata_readsNew
#print axioms writeMetadata_framesOther
#print axioms constructorGuardsDisjoint
#print axioms setterGuardsDisjoint
#print axioms commitGuardDisjoint
#print axioms creationInstallsLiveContext
#print axioms setterFramesRegistration
#print axioms commitSnapshotsBoth
#print axioms managerDestroyKeepsChildren
#print axioms proxyDestroyKeepsRegistration
#print axioms creatorDisconnectKeepsRegistration
#print axioms hangupDisablesAccepting
#print axioms constructorFaultOverlap
#print axioms metadataFaultOverlap
#print axioms childSurvivesManagerDestroy
#print axioms committedContextCanBeDestroyed
#print axioms deferredValidationControls

end Wayland.SecurityContext
