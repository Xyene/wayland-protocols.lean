import Wayland.Proto.SinglePixelBufferReplay

namespace Wayland.SinglePixelBuffer

theorem rules_unowned {id : Id} (outside : obj.iface ≠ managerInterface) :
    rules s id obj action = none := by
  simp [rules, outside]

theorem privateRulesFrame {id : Id} (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

theorem create_requires_fresh
    (accepted : rules s manager (.foreign managerInterface) (.protocol (.create buffer pixel)) =
      some (.accept next events role tags)) : s.world.fresh buffer = true := by
  by_cases fresh : s.world.fresh buffer = true
  · exact fresh
  · simp [rules, createBuffer, Clause.test, Guard.ofBool, fresh, badObject, err] at accepted

theorem createdPixel_exact (c : Construction) :
    ∃ next, createBuffer.effect c = .accept next ∧
      next.get c.buffer = some (.foreign bufferInterface) ∧
      next.bufferExtent c.buffer = some (1, 1) ∧
      next.bufferFormat c.buffer = some .singlePixelRgba ∧ next.data.pixels c.buffer = some c.pixel ∧
      ∀ other, other ≠ c.buffer → next.data.pixels other = c.world.data.pixels other := by
  refine ⟨_, rfl, ?_, ?_, ?_, ?_, ?_⟩
  · simp [World.withData, World.setBufferExtent, World.setBufferFormat, World.get, World.put]
  · exact bufferExtent_recorded _ _ _
  · exact bufferFormat_recorded _ _ _
  · simp [World.withData]
  · intro other different
    simp [World.withData, different]

def WellSized (w : BufferWorld) : Prop :=
  ∀ id, (w.data.pixels id).isSome = true → w.bufferExtent id = some (1, 1)

private theorem lookup_withoutOther {buffer removed : Id} (other : buffer ≠ removed)
    (entries : List (Id × α)) :
    (entries.filter fun entry => entry.1 != removed).lookup buffer = entries.lookup buffer := by
  induction entries with
  | nil => rfl
  | cons entry rest ih =>
    obtain ⟨key, value⟩ := entry
    by_cases h : key = removed
    · subst key
      have different : (buffer == removed) = false := beq_eq_false_iff_ne.mpr other
      simpa [List.filter_cons, List.lookup_cons, different] using ih
    · have different : (key == removed) = false := beq_eq_false_iff_ne.mpr h
      rw [List.filter_cons]
      simp only [bne, different, Bool.not_false, ite_true, List.lookup_cons]
      cases buffer == key
      · exact ih
      · rfl

theorem rules_preservePixelExtent (s : BufferState) (id : Id) (obj : Object) (action : Action Op)
    (wellSized : WellSized s.world)
    (accepted : rules s id obj action = some (.accept next events role tags)) : WellSized next := by
  by_cases owned : obj.iface = managerInterface
  · cases action with
    | core op =>
      cases op <;> simp [rules, owned, badMethod, err] at accepted
      · split at accepted
        · obtain ⟨rfl, _, _, _⟩ := accepted
          exact wellSized
        · contradiction
      · obtain ⟨rfl, _, _, _⟩ := accepted
        exact wellSized
    | protocol op =>
      cases op with
      | create buffer pixel =>
        by_cases fresh : s.world.fresh buffer = true
        · simp [rules, owned, createBuffer, Clause.test, Guard.ofBool, fresh,
            Decision.ofClause, Decision.withClauses] at accepted
          obtain ⟨rfl, _, _, _⟩ := accepted
          intro child described
          by_cases self : child = buffer
          · subst child
            exact bufferExtent_recorded _ _ _
          · have different : (child == buffer) = false := beq_eq_false_iff_ne.mpr self
            simpa [World.bufferExtent, World.withData, World.put, World.setBufferExtent, World.setBufferFormat,
              List.lookup_cons, different, lookup_withoutOther self] using
              wellSized child (by simpa [World.withData, self] using described)
        · simp [rules, owned, createBuffer, Clause.test, Guard.ofBool, fresh, badObject, err] at accepted
  · simp [rules, owned] at accepted

theorem factoryClauses_haveDistinctPhases : bindManager.phase ≠ createBuffer.phase ∧
    bindManager.phase ≠ destroyManager.phase ∧ createBuffer.phase ≠ destroyManager.phase := by
  decide

theorem managerDestroy_preservesChild (w : BufferWorld) (manager buffer : Id) (other : buffer ≠ manager) :
    ∃ next, destroyManager.effect (w, manager) = .accept next ∧
      next.get buffer = w.get buffer ∧ next.bufferExtent buffer = w.bufferExtent buffer ∧
      next.data.pixels buffer = w.data.pixels buffer := by
  refine ⟨_, rfl, ?_, rfl, rfl⟩
  exact lookup_withoutOther other w.live

theorem childRetirement_keepsDescription (w : BufferWorld) (buffer : Id) :
    (w.kill buffer).bufferExtent buffer = w.bufferExtent buffer ∧
      (w.kill buffer).data.pixels buffer = w.data.pixels buffer :=
  ⟨bufferExtent_survivesRetirement w buffer, rfl⟩

inductive Reachable : BufferState → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → step s request = .ok next events → Reachable next

private def perform (s : BufferState) (request : Request Op) : BufferState :=
  match step s request with
  | .ok next _ => next
  | _ => s

private def manager := 3
private def child := 4
private def sample : Pixel := ⟨4294967295, 0, 17, 2147483648⟩
private def bindRequest : Request Op :=
  ⟨manager, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩
private def createRequest : Request Op :=
  ⟨manager, managerInterface, .protocol (.create child sample)⟩
private def destroyFactory : Request Op := ⟨manager, managerInterface, .core .destroy⟩
private def destroyBuffer : Request Op := ⟨child, bufferInterface, .core .destroy⟩
private def bound := perform (Wayland.initial {}) bindRequest
private def created := perform bound createRequest
private def factoryRetired := perform created destroyFactory
private def bufferRetired := perform factoryRetired destroyBuffer

theorem child_remainsReachableAfterFactoryDestroy :
    Reachable factoryRetired ∧ factoryRetired.world.dead.contains manager = true ∧
      factoryRetired.world.get child = some (.foreign bufferInterface) ∧
      factoryRetired.world.bufferExtent child = some (1, 1) ∧
      factoryRetired.world.data.pixels child = some sample :=
  by
    have managerBound : Reachable bound := .request .initial (request := bindRequest) rfl
    have bufferCreated : Reachable created := .request managerBound (request := createRequest) rfl
    exact ⟨.request bufferCreated (request := destroyFactory) rfl, rfl, rfl, rfl, rfl⟩

theorem coreCanRetireChildAfterFactory :
    Reachable bufferRetired ∧ bufferRetired.world.get child = none ∧
      bufferRetired.world.dead.contains child = true ∧
      bufferRetired.world.bufferExtent child = some (1, 1) :=
  ⟨.request child_remainsReachableAfterFactoryDestroy.1 (request := destroyBuffer) rfl,
    rfl, rfl, rfl⟩

theorem liveChildCannotBeRecreated :
    step created createRequest = .protocolError ⟨1, "wl_display", 0⟩ := rfl

#print axioms rules_unowned
#print axioms privateRulesFrame
#print axioms create_requires_fresh
#print axioms createdPixel_exact
#print axioms rules_preservePixelExtent
#print axioms factoryClauses_haveDistinctPhases
#print axioms managerDestroy_preservesChild
#print axioms childRetirement_keepsDescription
#print axioms child_remainsReachableAfterFactoryDestroy
#print axioms coreCanRetireChildAfterFactory
#print axioms liveChildCannotBeRecreated

end Wayland.SinglePixelBuffer
