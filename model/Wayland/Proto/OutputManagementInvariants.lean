import Wayland.Proto.OutputManagementReplay

namespace Wayland.OutputManagement

open Replay

variable {id : Id}

private instance : LawfulBEq Response where
  eq_of_beq := by intro a b h; cases a <;> cases b <;> first | rfl | cases h
  rfl := by intro a; cases a <;> rfl

private instance : LawfulBEq Submission where
  eq_of_beq := by intro a b h; cases a <;> cases b <;> first | rfl | cases h
  rfl := by intro a; cases a <;> rfl

theorem scopedFrame (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    (protocol.scoped).rules s id obj action = none := Protocol.scopedRules_frame _ outside

theorem headStagePreservesPublished (w : OWorld) (id : Id) (head : Head)
    (name : String) (args : List Lean.Json) :
    (stageHead.effect (w, id, head, name, args)).data.managers = w.data.managers := rfl

theorem modeStagePreservesPublished (w : OWorld) (id : Id) (mode : Mode)
    (name : String) (args : List Lean.Json) :
    (stageMode.effect (w, id, mode, name, args)).data.managers = w.data.managers := rfl

theorem publishedEpochMatchesSnapshot (w : OWorld) (id : Id) (manager : Manager) (serial : Serial) :
    (publishEpoch.effect (w, id, manager, serial)).data.managers.lookup id =
      some {manager with epoch := some (snapshot w id serial)} := by
  simp [publishEpoch, putManager, store, World.withData]

theorem headConstructionCreatesLiveObject (w : OWorld) (manager id : Id) (m : Manager) :
    (announceHead.effect (w, manager, id, m)).get id = some (.foreign headIface) := by
  simp [announceHead, putHead, World.get, World.put, World.withData]

theorem modeConstructionCreatesLiveObject (w : OWorld) (head id : Id) (h : Head) :
    (announceMode.effect (w, head, id, h)).get id = some (.foreign modeIface) := by
  simp [announceMode, putMode, World.get, World.put, World.withData]

theorem consumptionRecordsSingleResult (s : Submit)
    (accepted : consume s = .accept next events role tags) :
    next.data.configurations.lookup s.id =
      some {s.config with submitted := some (s.method, s.response)} ∧
      events = [responseEvent s.id s.response] ∧
      next.data.managers = s.world.data.managers ∧ next.data.heads = s.world.data.heads := by
  cases accepted
  simp [putConfig, store, World.withData]

theorem submittedCannotBeUsed (id : Id) (c : Configuration) (sent : c.submitted.isSome = true) :
    usedConfig.Enabled (id, c) :=
  (usedConfig.test_reflects (id, c)).mp sent

theorem responseAlternativesDisjoint (r : Reply) (succeeded : replySucceeded.Enabled r) :
    ¬ replyFailed.Enabled r ∧ ¬ replyCancelled.Enabled r := by
  cases h : r.response <;>
    simp_all [Clause.Enabled, replySucceeded, replyFailed, replyCancelled, replyClause, Guard.ofBool]

theorem observedResponsePreventsSecond (r : Reply) (response : Response) :
    !responseMatches {r with config := {r.config with replied := true}, response} = true := rfl

theorem submissionClausesDisjoint (s : Submit) :
    (applyConfig.Enabled s → ¬ testConfig.Enabled s ∧ ¬ cancelConfig.Enabled s) ∧
    (testConfig.Enabled s → ¬ cancelConfig.Enabled s) := by
  cases h : s.method <;> cases r : s.response <;>
    simp [Clause.Enabled, applyConfig, testConfig, cancelConfig, Guard.ofBool, h, r]

theorem invalidSetterKindsDisjoint (c : SetProperty) :
    ([modeFault.test c, customModeFault.test c, transformFault.test c, scaleFault.test c,
      adaptiveSyncFault.test c].filter (fun enabled => enabled)).length ≤ 1 := by
  cases h : c.setting <;>
    simp [Clause.test, modeFault, customModeFault, transformFault, scaleFault,
      adaptiveSyncFault, Guard.ofBool, h, List.filter_cons] <;> split <;> simp

inductive Input where
  | request (request : Request Op)
  | event (observation : Seen)

def advance (s : OState) : Input → Option OState
  | .request request =>
    match Wayland.step rules s request with
    | .ok next _ => some next
    | _ => none
  | .event observation =>
    (observe s.world observation).toOption.map (fun (world, _) => {s with world})

inductive Reachable : OState → Prop where
  | initial : Reachable (Wayland.initial {})
  | advance : Reachable s → OutputManagement.advance s input = some next → Reachable next

def run (s : OState) : List Input → Option OState
  | [] => some s
  | input :: rest => (advance s input).bind (fun next => run next rest)

theorem runReachable (hs : Reachable s) (found : run s inputs = some next) : Reachable next := by
  induction inputs generalizing s with
  | nil =>
    have same : s = next := Option.some.inj found
    simpa [← same] using hs
  | cons input remaining ih =>
    cases h : advance s input with
    | none => simp [run, h] at found
    | some after =>
      exact ih (.advance hs h) (by simpa [run, h] using found)

private def r (id : Id) (iface : String) (op : Op) : Input :=
  .request ⟨id, iface, .protocol op⟩

private def core (id : Id) (iface : String) (op : CoreOp) : Input :=
  .request ⟨id, iface, .core op⟩

private def init : OState := Wayland.initial {}

private def beforeDone : List Input :=
  [core 3 managerIface (.bind (.foreign managerIface) 4),
   .event (.head 3 4),
   .event (.mode 4 5),
   .event (.head 3 6),
   .event (.mode 6 7)]

private def advertised : List Input := beforeDone ++ [.event (.done 3 8)]

private def freshConfiguration : List Input := advertised ++ [r 3 managerIface (.createConfiguration 8 8)]

private def completeConfiguration : List Input := freshConfiguration ++
  [r 8 configurationIface (.enableHead 9 4), r 8 configurationIface (.disableHead 6)]

private def reachableBy (inputs : List Input) : OState := (run init inputs).getD init

private theorem reachablePrefix (inputs : List Input) (h : (run init inputs).isSome = true) :
    Reachable (reachableBy inputs) := by
  cases trace : run init inputs with
  | none => simp [trace] at h
  | some state =>
    simpa [reachableBy, trace] using runReachable .initial trace

theorem donePublishesAtomically :
    ∃ staged published : OState, Reachable staged ∧ Reachable published ∧
      (staged.world.data.managers.lookup 3).bind (·.epoch) = none ∧
      ((published.world.data.managers.lookup 3).bind (·.epoch)).map (·.serial) = some 8 ∧
      (((published.world.data.managers.lookup 3).bind (·.epoch)).map (·.heads.length)) = some 2 := by
  exact ⟨reachableBy beforeDone, reachableBy advertised,
    runReachable .initial (inputs := beforeDone) rfl,
    runReachable .initial (inputs := advertised) rfl, rfl, rfl, rfl⟩

theorem changedPropertyWaitsForDone :
    let changed := advertised ++ [.event (.headProperty 4 "enabled" [.num 1])]
    let first := reachableBy changed
    let second := reachableBy (changed ++ [.event (.done 3 9)])
    let published := fun (s : OState) => do
      let manager ← s.world.data.managers.lookup 3
      let epoch ← manager.epoch
      let head ← epoch.heads.lookup 4
      return head.properties
    published first = some [] ∧ published second = some [("enabled", [.num 1])] :=
  ⟨rfl, rfl⟩

theorem missingHeadRejected :
    Wayland.step rules (reachableBy freshConfiguration) ⟨8, configurationIface, .protocol (.submit .test .failed)⟩ =
      .protocolError ⟨8, configurationIface, 2⟩ := rfl

private def releaseSecondHead : Input := core 6 headIface .destroy

private def testConfiguration : Request Op :=
  ⟨8, configurationIface, .protocol (.submit .test .failed)⟩

theorem releasePreservesPublishedCompleteness :
    let inputs := freshConfiguration ++ [releaseSecondHead, r 8 configurationIface (.enableHead 9 4)]
    Reachable (reachableBy inputs) ∧
      Wayland.step rules (reachableBy inputs) testConfiguration = .protocolError ⟨8, configurationIface, 2⟩ :=
  ⟨reachablePrefix _ (by rfl), rfl⟩

private def epochAfterRelease : List Input :=
  advertised ++ [releaseSecondHead, .event (.done 3 9), r 3 managerIface (.createConfiguration 8 9)]

theorem releasedHeadCanHaveUnobservedPresence :
    let inputs := epochAfterRelease ++ [r 8 configurationIface (.enableHead 9 4)]
    Reachable (reachableBy inputs) ∧
      Wayland.step rules (reachableBy inputs) testConfiguration =
        .unspecified ⟨"outputManagement.releasedHeadPresence", false⟩ :=
  ⟨reachablePrefix _ (by rfl), rfl⟩

theorem omittedLiveHeadStillRejected :
    Reachable (reachableBy epochAfterRelease) ∧
      Wayland.step rules (reachableBy epochAfterRelease) testConfiguration = .protocolError ⟨8, configurationIface, 2⟩ :=
  ⟨reachablePrefix _ (by rfl), rfl⟩

theorem duplicateHeadRejected :
    Wayland.step rules (reachableBy completeConfiguration) ⟨8, configurationIface, .protocol (.disableHead 4)⟩ =
      .protocolError ⟨8, configurationIface, 1⟩ := rfl

theorem configurationCannotTestThenApply :
    ∃ s : OState, Reachable s ∧
      Wayland.step rules s ⟨8, configurationIface, .protocol (.submit .apply .succeeded)⟩ =
        .protocolError ⟨8, configurationIface, 3⟩ := by
  let trace := completeConfiguration ++ [r 8 configurationIface (.submit .test .succeeded)]
  exact ⟨reachableBy trace, runReachable .initial (inputs := trace) rfl, rfl⟩

theorem cancelledOnChangedEpoch :
    let changed := completeConfiguration ++ [.event (.done 3 9)]
    let input := r 8 configurationIface (.submit .test .cancelled)
    let next := reachableBy (changed ++ [input])
    Reachable next ∧ ((next.world.data.configurations.lookup 8).bind (·.submitted)) = some (.test, .cancelled) :=
  ⟨reachablePrefix _ (by rfl), rfl⟩

theorem destroyRetiresChild :
    let s := reachableBy (completeConfiguration ++ [core 8 configurationIface .destroy])
    s.world.get 9 = none ∧ s.world.data.configHeads.lookup 9 = none ∧
      s.world.dead.contains 9 = true ∧ s.world.get 4 = some (.foreign headIface) :=
  ⟨rfl, rfl, rfl, rfl⟩

theorem stoppedManagerCanReceiveFinalChanges :
    let stopped := advertised ++ [r 3 managerIface .stop, .event (.head 3 10)]
    let s := reachableBy stopped
    let final := reachableBy (stopped ++ [.event (.managerFinished 3)])
    Reachable s ∧ Reachable final ∧ s.world.get 10 = some (.foreign headIface) ∧
      final.world.get 3 = none :=
  ⟨reachablePrefix _ (by rfl), reachablePrefix _ (by rfl), rfl, rfl⟩

private def setterOverlap (first second : Setting) : Prop :=
  ∃ s : OState, Reachable s ∧
    Wayland.step rules s ⟨9, configHeadIface, .protocol (.set second)⟩ =
      .unspecified ⟨"outputManagement.setterErrorOrder", true⟩ ∧
    run init (completeConfiguration ++ [r 9 configHeadIface (.set first)]) = some s

private theorem setterOverlapFor (first second : Setting)
    (found : (run init (completeConfiguration ++ [r 9 configHeadIface (.set first)])).isSome = true)
    (rejected : Wayland.step rules (reachableBy (completeConfiguration ++ [r 9 configHeadIface (.set first)]))
      ⟨9, configHeadIface, .protocol (.set second)⟩ =
        .unspecified ⟨"outputManagement.setterErrorOrder", true⟩) :
    setterOverlap first second := by
  let traceInputs := completeConfiguration ++ [r 9 configHeadIface (.set first)]
  refine ⟨reachableBy traceInputs, reachablePrefix traceInputs found, rejected, ?_⟩
  change run init traceInputs = some (reachableBy traceInputs)
  cases trace : run init traceInputs with
  | none =>
    change (run init traceInputs).isSome = true at found
    simp [trace] at found
  | some state => simp [reachableBy, trace]

theorem reachableSetterOverlaps :
    setterOverlap (.mode 5) (.mode 7) ∧
    setterOverlap (.mode 5) (.customMode 0 1 0) ∧
    setterOverlap (.transform 1) (.transform 8) ∧
    setterOverlap (.scale 256) (.scale 0) ∧
    setterOverlap (.adaptiveSync 1) (.adaptiveSync 2) := by
  exact ⟨setterOverlapFor _ _ (by rfl) (by rfl),
    setterOverlapFor _ _ (by rfl) (by rfl), setterOverlapFor _ _ (by rfl) (by rfl),
    setterOverlapFor _ _ (by rfl) (by rfl), setterOverlapFor _ _ (by rfl) (by rfl)⟩

#print axioms scopedFrame
#print axioms headStagePreservesPublished
#print axioms modeStagePreservesPublished
#print axioms publishedEpochMatchesSnapshot
#print axioms headConstructionCreatesLiveObject
#print axioms modeConstructionCreatesLiveObject
#print axioms consumptionRecordsSingleResult
#print axioms submittedCannotBeUsed
#print axioms responseAlternativesDisjoint
#print axioms observedResponsePreventsSecond
#print axioms submissionClausesDisjoint
#print axioms invalidSetterKindsDisjoint
#print axioms runReachable
#print axioms donePublishesAtomically
#print axioms changedPropertyWaitsForDone
#print axioms missingHeadRejected
#print axioms releasePreservesPublishedCompleteness
#print axioms releasedHeadCanHaveUnobservedPresence
#print axioms omittedLiveHeadStillRejected
#print axioms duplicateHeadRejected
#print axioms configurationCannotTestThenApply
#print axioms cancelledOnChangedEpoch
#print axioms destroyRetiresChild
#print axioms stoppedManagerCanReceiveFinalChanges
#print axioms reachableSetterOverlaps

end Wayland.OutputManagement
