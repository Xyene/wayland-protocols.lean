import Wayland.Proto.ShmBufferReplay

namespace Wayland.ShmBuffer

theorem privateRulesFrame {id : Id}
    (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

theorem allocateBuffer_guard (c : CreateBuffer) (enabled : allocateBuffer.Enabled c) :
    c.layout.positive = true ∧ c.layout.minimumExtent ≤ c.pool.size := by
  simp [Clause.Enabled, allocateBuffer, Guard.ofBool, Clause.test, invalidBufferBounds,
    Layout.boundsBad] at enabled
  exact enabled.1.1.1

theorem poolAllocation_excludesFaults (c : CreatePool) (enabled : allocatePool.Enabled c) :
    ¬ invalidPoolSize.Enabled c ∧ ¬ failedPoolMap.Enabled c := by
  simpa [Clause.Enabled, allocatePool, Guard.ofBool, invalidPoolSize, failedPoolMap,
    Guard.ofDecidable, Clause.test] using enabled

theorem bufferAllocation_excludesAlternatives (c : CreateBuffer) (enabled : allocateBuffer.Enabled c) :
    ¬ invalidBufferBounds.Enabled c ∧ ¬ invalidBufferFormat.Enabled c ∧
    ¬ overlappingStride.Enabled c ∧ ¬ uncertainBufferExtent.Enabled c := by
  change (!invalidBufferBounds.test c && !invalidBufferFormat.test c &&
    !overlappingStride.test c && !uncertainBufferExtent.test c) = true at enabled
  simp only [Bool.and_eq_true, Bool.not_eq_true'] at enabled
  obtain ⟨⟨⟨noBounds, noFormat⟩, noRows⟩, noExtent⟩ := enabled
  exact ⟨fun h => Bool.false_ne_true (noBounds.symm.trans ((invalidBufferBounds.test_reflects c).mpr h)),
    fun h => Bool.false_ne_true (noFormat.symm.trans ((invalidBufferFormat.test_reflects c).mpr h)),
    fun h => Bool.false_ne_true (noRows.symm.trans ((overlappingStride.test_reflects c).mpr h)),
    fun h => Bool.false_ne_true (noExtent.symm.trans ((uncertainBufferExtent.test_reflects c).mpr h))⟩

theorem unresolvedExtent_excludesAlternatives (c : CreateBuffer)
    (enabled : uncertainBufferExtent.Enabled c) :
    ¬ invalidBufferBounds.Enabled c ∧ ¬ invalidBufferFormat.Enabled c ∧
    ¬ overlappingStride.Enabled c := by
  change (!invalidBufferBounds.test c && !invalidBufferFormat.test c && !overlappingStride.test c &&
    !c.layoutFits && c.layout.extentUnresolved c.pool) = true at enabled
  simp only [Bool.and_eq_true, Bool.not_eq_true'] at enabled
  obtain ⟨⟨⟨⟨noBounds, noFormat⟩, noRows⟩, _⟩, _⟩ := enabled
  exact ⟨fun h => Bool.false_ne_true (noBounds.symm.trans ((invalidBufferBounds.test_reflects c).mpr h)),
    fun h => Bool.false_ne_true (noFormat.symm.trans ((invalidBufferFormat.test_reflects c).mpr h)),
    fun h => Bool.false_ne_true (noRows.symm.trans ((overlappingStride.test_reflects c).mpr h))⟩

theorem overlappingRows_excludesFaults (c : CreateBuffer) (enabled : overlappingStride.Enabled c) :
    ¬ invalidBufferBounds.Enabled c ∧ ¬ invalidBufferFormat.Enabled c := by
  change (!invalidBufferBounds.test c && !invalidBufferFormat.test c && c.layout.overlappingRows) =
    true at enabled
  simp only [Bool.and_eq_true, Bool.not_eq_true'] at enabled
  obtain ⟨⟨noBounds, noFormat⟩, _⟩ := enabled
  exact ⟨fun h => Bool.false_ne_true (noBounds.symm.trans ((invalidBufferBounds.test_reflects c).mpr h)),
    fun h => Bool.false_ne_true (noFormat.symm.trans ((invalidBufferFormat.test_reflects c).mpr h))⟩

theorem allocatedBuffer_recordsExtent (c : CreateBuffer)
    (accepted : allocateBuffer.effect c = .accept w events give clauses) :
    w.bufferExtent c.newId = some (c.layout.width.toNat, c.layout.height.toNat) := by
  cases accepted
  exact bufferExtent_recorded _ _ _

theorem growPool_guard (c : Resize) (enabled : growPool.Enabled c) :
    (c.pool.size : Int) < c.size := by
  simp [Clause.Enabled, growPool, Guard.ofBool, Clause.test, nonGrowingResize,
    Guard.ofDecidable] at enabled
  exact enabled.1

theorem growth_excludesFailures (c : Resize) (enabled : growPool.Enabled c) :
    ¬ nonGrowingResize.Enabled c ∧ ¬ failedResize.Enabled c := by
  simpa [Clause.Enabled, growPool, Guard.ofBool, nonGrowingResize, failedResize,
    Guard.ofDecidable, Clause.test] using enabled

theorem destroyPool_preservesBacking (w : ShmWorld) (id : Id) :
    match destroyPool.effect (w, id) with
    | .accept next _ _ _ => next.data.pools = w.data.pools ∧ next.data.buffers = w.data.buffers
    | _ => False := ⟨rfl, rfl⟩

theorem releaseManager_preservesChildren (w : ShmWorld) (id : Id) (version : Nat) :
    match releaseManager.effect (w, id, version) with
    | .accept next _ _ _ => next.data.pools = w.data.pools ∧ next.data.buffers = w.data.buffers
    | _ => False := ⟨rfl, rfl⟩

theorem destroyBuffer_preservesExtent (w : ShmWorld) (id : Id) :
    match destroyBuffer.effect (w, id) with
    | .accept next _ _ _ => next.bufferExtent id = w.bufferExtent id
    | _ => False := rfl

theorem releaseSingle_clearsUse (c : Release) :
    ((releaseSingle.effect c).data.buffers.lookup c.bufferId).map Buffer.usedOn = some [] := by
  simp [releaseSingle, putBuffer, World.withData, store]

theorem releaseScopes_disjoint (c : Release) :
    ¬ (releaseSingle.Enabled c ∧ releaseMultiple.Enabled c) := by
  simp [Clause.Enabled, releaseSingle, releaseMultiple, Guard.ofDecidable]
  omega

private def screencopyMessage (name : String) (args : Array Lean.Json := #[]) : Replay.Message :=
  ⟨"", 0, 7, Screencopy.frameInterface, name, args, none, some 3, .null, none⟩

private def bufferRelease (buffer : Id) : Replay.Message :=
  ⟨"event", 0, buffer, bufferInterface, "release", #[], none, some 1, .null, none⟩

private def captureWorld : ShmWorld :=
  let buffer : Buffer := {pool := 4, layout := ⟨0, 1, 1, 4, 1⟩}
  let world : ShmWorld := {live := [(5, .foreign bufferInterface), (6, .foreign bufferInterface)], data := {}}
  putBuffer (putBuffer world 5 buffer) 6 buffer

private def capturing : ShmWorld :=
  protocol.observeRequest captureWorld (screencopyMessage "copy_with_damage" #[Lean.toJson (5 : Nat)])

private def completedCapture : ShmWorld :=
  protocol.observe capturing (screencopyMessage "ready")

theorem screencopyRelease_identifiesBuffer :
    protocol.validateEvent ⟨capturing, default, {}⟩ (bufferRelease 5) =
      some "shm.releaseUseEvidence" ∧
    protocol.validateEvent ⟨completedCapture, default, {}⟩ (bufferRelease 5) = none ∧
    protocol.validateEvent ⟨completedCapture, default, {}⟩ (bufferRelease 6) =
      some "shm.releaseUseEvidence" ∧
    protocol.observeClauses completedCapture (bufferRelease 5) = [] ∧
    protocol.validateEvent ⟨protocol.observe completedCapture (bufferRelease 5), default, {}⟩
      (bufferRelease 5) = some "shm.releaseUseEvidence" :=
  ⟨rfl, rfl, rfl, rfl, rfl⟩

theorem screencopyRelease_requiresReady :
    (protocol.observe capturing (screencopyMessage "failed")).data.screencopyBuffers = [] ∧
    protocol.validateEvent
      ⟨protocol.observe capturing (screencopyMessage "failed"), default, {}⟩
      (bufferRelease 5) = some "shm.releaseUseEvidence" ∧
    (protocol.observeRequest capturing (screencopyMessage "destroy")).data.screencopyBuffers = [] ∧
    protocol.validateEvent
      ⟨protocol.observeRequest completedCapture (screencopyMessage "destroy"), default, {}⟩
      (bufferRelease 5) = none :=
  ⟨rfl, rfl, rfl, rfl⟩

def initial : ShmState := Wayland.initial {}

inductive Reachable : ShmState → Prop where
  | initial : Reachable initial
  | request (previous : Reachable s) (accepted : step rules s r = .ok next events) :
      Reachable next

private def bindReq : Request Op := ⟨3, managerInterface, .core (.bind (.foreign managerInterface) 3)⟩
private def poolReq : Request Op := ⟨3, managerInterface, .protocol (.createPool 4 4096 true)⟩

private def nextOrInitial (s : ShmState) (r : Request Op) : ShmState :=
  match step rules s r with
  | .ok next _ => next
  | _ => initial

def bound : ShmState := nextOrInitial initial bindReq
def ready : ShmState := nextOrInitial bound poolReq

theorem bound_reachable : Reachable bound :=
  .request (s := initial) (r := bindReq) (events := []) .initial rfl

theorem ready_reachable : Reachable ready :=
  .request (s := bound) (r := poolReq) (events := []) bound_reachable rfl

theorem reachablePoolFaultOverlap :
    Reachable bound ∧
    step rules bound ⟨3, managerInterface, .protocol (.createPool 5 0 true)⟩ =
      .protocolError ⟨3, managerInterface, 1⟩ ∧
    step rules bound ⟨3, managerInterface, .protocol (.createPool 5 4096 false)⟩ =
      .protocolError ⟨3, managerInterface, 2⟩ ∧
    step rules bound ⟨3, managerInterface, .protocol (.createPool 5 0 false)⟩ =
      .unspecified ⟨"shm.poolFaultPrecedence", true⟩ :=
  ⟨bound_reachable, rfl, rfl, rfl⟩

theorem reachableBufferFaultOverlap :
    Reachable ready ∧
    step rules ready ⟨4, poolInterface, .protocol (.createBuffer 5 ⟨-1, 1, 1, 4, 0⟩ true)⟩ =
      .protocolError ⟨4, poolInterface, 1⟩ ∧
    step rules ready ⟨4, poolInterface, .protocol (.createBuffer 5 ⟨0, 1, 1, 4, 0⟩ false)⟩ =
      .protocolError ⟨4, poolInterface, 0⟩ ∧
    step rules ready ⟨4, poolInterface, .protocol (.createBuffer 5 ⟨-1, 1, 1, 4, 0⟩ false)⟩ =
      .unspecified ⟨"shm.bufferFaultPrecedence", true⟩ :=
  ⟨ready_reachable, rfl, rfl, rfl⟩

theorem reachableResizeFaultOverlap :
    Reachable ready ∧
    step rules ready ⟨4, poolInterface, .protocol (.resize 4096 true)⟩ =
      .unspecified ⟨"shm.nonGrowingResize", false⟩ ∧
    step rules ready ⟨4, poolInterface, .protocol (.resize 8192 false)⟩ =
      .unspecified ⟨"shm.resizeExtentUnknown", true⟩ ∧
    step rules ready ⟨4, poolInterface, .protocol (.resize 4096 false)⟩ =
      .unspecified ⟨"shm.resizeFaultPrecedence", false⟩ :=
  ⟨ready_reachable, rfl, rfl, rfl⟩

#print axioms privateRulesFrame
#print axioms allocateBuffer_guard
#print axioms poolAllocation_excludesFaults
#print axioms bufferAllocation_excludesAlternatives
#print axioms unresolvedExtent_excludesAlternatives
#print axioms overlappingRows_excludesFaults
#print axioms allocatedBuffer_recordsExtent
#print axioms growPool_guard
#print axioms growth_excludesFailures
#print axioms destroyPool_preservesBacking
#print axioms releaseManager_preservesChildren
#print axioms destroyBuffer_preservesExtent
#print axioms releaseSingle_clearsUse
#print axioms releaseScopes_disjoint
#print axioms screencopyRelease_identifiesBuffer
#print axioms screencopyRelease_requiresReady
#print axioms reachablePoolFaultOverlap
#print axioms reachableBufferFaultOverlap
#print axioms reachableResizeFaultOverlap

end Wayland.ShmBuffer
