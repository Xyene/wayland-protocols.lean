import Wayland.Proto.GammaControlReplay

namespace Wayland.GammaControl

theorem ownerUnique (d : Data) (output first second : Id)
    (a : d.owners output = some first) (b : d.owners output = some second) :
    first = second :=
  Option.some.inj (a.symm.trans b)

theorem onlyOwnerCanSet (first second : Use) (sameWorld : first.world = second.world)
    (sameOutput : first.control.output = second.control.output)
    (allowedFirst : first.canSet) (allowedSecond : second.canSet) : first.id = second.id := by
  apply ownerUnique first.world.data first.control.output _ _ allowedFirst.2
  simpa only [sameWorld, sameOutput] using allowedSecond.2

theorem acquireChecksVacancy (c : Create) (h : acquire.Enabled c) :
    c.world.data.owners (outputIdentity c.world c.output) = none ∧
      c.world.outputRemoved c.output = false := by
  have enabled := (acquire.test_reflects c).mpr h
  have available := (Bool.and_eq_true_iff.mp enabled).2
  have evidence : c.world.outputRemoved c.output = false ∧
      c.world.data.owners (outputIdentity c.world c.output) = none := by
    simpa [grantAvailable, Bool.and_eq_true, Option.isNone_iff_eq_none] using available
  exact evidence.symm

theorem acquiringInstallsControl (c : Create) :
    let next := createControl c .granted
    next.data.owners (outputIdentity c.world c.output) = some c.id ∧
      next.data.controls c.id = some ⟨outputIdentity c.world c.output, .granted, none⟩ ∧
      next.get c.id = some (.foreign controlIface) := by
  simp [createControl, Data.setOwner, Data.putControl, World.withData, World.put, World.get]

theorem acquireFramesOtherOutput (c : Create) (other : Id)
    (h : other ≠ outputIdentity c.world c.output) :
    (createControl c .granted).data.owners other = c.world.data.owners other := by
  simp [createControl, Data.setOwner, Data.putControl, World.withData, h]

theorem declinePreservesOwners (c : Create) :
    (createControl c .declined).data.owners = c.world.data.owners := rfl

theorem acquireDeclineExclusive (c : Create) (h : acquire.Enabled c) :
    ¬ decline.Enabled c := by
  have hgrant := (Bool.and_eq_true_iff.mp ((acquire.test_reflects c).mpr h)).1
  simp [decline, Clause.Enabled, Guard.ofBool, hgrant]

theorem useClausePartition (c : Use) (shape : c.outcome = .submit → c.lengthMatches ≠ some false) :
    (Clause.active settingClauses .state [] c).length = 1 := by
  have phaseSame : (Phase.state == Phase.state) = true := rfl
  by_cases applicable : c.canSet <;> cases h : c.outcome <;> try have lengthOK := shape h
  all_goals simp_all [Clause.active, settingClauses, submit, invalidGamma, settingFailed,
    setAfterFailure, Clause.test, Guard.ofDecidable, List.filter]

theorem knownSubmissionLength (c : Use) (h : submit.Enabled c)
    (size : c.control.size = some rampSize) (elements : c.elements = some elementCount) :
    elementCount = 3 * rampSize := by
  have length : c.lengthMatches ≠ some false := h.2.2
  simpa [Use.lengthMatches, size, elements] using length

theorem retirementClausePartition (c : Use) :
    (Clause.active [restoreOnDestroy, destroyInactive] .state [] c).length = 1 := by
  have phaseSame : (Phase.state == Phase.state) = true := rfl
  by_cases applicable : c.canSet <;>
    simp [Clause.active, restoreOnDestroy, destroyInactive, Clause.test,
      Guard.ofDecidable, applicable, List.filter, phaseSame]

theorem gammaEventsExclusive (c : Delivery) (h : gammaSize.Enabled c) : ¬ failed.Enabled c := by
  cases he : c.event <;>
    simp_all [gammaSize, failed, Clause.Enabled, Guard.ofBool]

theorem revocationReleasesOwnership (w : GammaWorld) (id : Id) (c : Control)
    (h : w.data.owners c.output = some id) :
    (revoke w id c .failed).data.owners c.output = none := by
  simp [revoke, Data.relinquish, Data.setOwner, Data.setTable, Data.putControl, World.withData, h]

theorem lateFailurePreservesReplacement (w : GammaWorld) (id : Id) (c : Control)
    (h : w.data.owners c.output ≠ some id) :
    (revoke w id c .failed).data.owners = w.data.owners ∧
      (revoke w id c .failed).data.tables = w.data.tables := by
  simp [revoke, Data.relinquish, Data.putControl, World.withData, h]

theorem validDestroyRestores (w : GammaWorld) (id : Id) (c : Control)
    (h : w.data.owners c.output = some id) :
    let next := retire w id c true
    next.data.owners c.output = none ∧ next.data.controls id = none ∧
      next.data.tables c.output = .restored id ∧ next.dead.contains id = true := by
  simp [retire, Data.relinquish, Data.setOwner, Data.setTable, Data.putControl,
    World.withData, World.kill, h]

theorem inactiveDestroyFramesTables (w : GammaWorld) (id : Id) (c : Control) :
    (retire w id c false).data.tables = w.data.tables := by
  unfold retire Data.relinquish
  split <;> rfl

theorem managerDestroyKeepsControls (w : GammaWorld) (id : Id) :
    destroyManager.effect (w, id) = .accept (w.kill id) ∧
      (w.kill id).data.controls = w.data.controls ∧ (w.kill id).data.owners = w.data.owners :=
  ⟨rfl, rfl, rfl⟩

theorem rulesOutsideInterface (s : GammaState) (id : Id) (object : Object) (action : Action Op)
    (h : protocol.owns (fun _ _ _ => false) s id object = false) :
    protocol.scoped.rules s id object action = none :=
  Replay.Protocol.scopedRules_frame _ h

inductive Reachable : GammaState → Prop where
  | initial : Reachable (Wayland.initial ({} : Data))
  | request : Reachable s → Wayland.step rules s request = .ok next events → Reachable next
  | notice {controlId : Id} {event : Seen} : Reachable s →
      observation s.world controlId event = some (world, tags) →
      Reachable {s with world}

private def bind (id : Id) (iface : String) : Request Op :=
  ⟨id, iface, .core (.bind (.foreign iface) 1)⟩

private def create (id : Id) (grant : Bool) : Request Op :=
  ⟨3, managerIface, .protocol (.getControl id 4 grant)⟩

private def after (s : GammaState) (req : Request Op) : GammaState :=
  match Wayland.step rules s req with
  | .ok next _ => next
  | _ => s

private def init : GammaState := Wayland.initial {}
private def boundManager := after init (bind 3 managerIface)
private def boundOutput := after boundManager (bind 4 "wl_output")
private def owned := after boundOutput (create 5 true)
private def conflict := after owned (create 6 false)
private def deniedDelivered : GammaState :=
  {conflict with world := ((observation conflict.world 6 .failed).map Prod.fst).getD conflict.world}
private def sizeDelivered : GammaState :=
  let next := (observation deniedDelivered.world 5 (.size 512)).map Prod.fst
  {deniedDelivered with world := next.getD deniedDelivered.world}
private def released : GammaState :=
  let next := (observation sizeDelivered.world 5 .failed).map Prod.fst
  {sizeDelivered with world := next.getD sizeDelivered.world}
private def reowned := after released (create 7 true)

private theorem boundReachable : Reachable boundOutput :=
  .request (.request .initial (request := bind 3 managerIface) rfl) (request := bind 4 "wl_output") rfl

private theorem conflictReachable : Reachable conflict :=
  .request (.request boundReachable (request := create 5 true) rfl) (request := create 6 false) rfl

theorem freeOutputChoiceReachable :
    ∃ s first second, Reachable s ∧
      Wayland.step rules s (create 5 true) = .ok first [{messages := [⟨5, controlIface, "gamma_size", []⟩]}] ∧
      Wayland.step rules s (create 5 false) = .ok second [{messages := [⟨5, controlIface, "failed", []⟩]}] :=
  ⟨boundOutput, _, _, boundReachable, rfl, rfl⟩

theorem contentionAndRegrantReachable :
    Reachable conflict ∧ conflict.world.data.owners 4 = some 5 ∧
      conflict.world.data.controls 6 = some ⟨4, .declined, none⟩ ∧
      Reachable reowned ∧ reowned.world.data.owners 4 = some 7 := by
  have denial : Reachable deniedDelivered :=
    .notice conflictReachable (controlId := 6) (event := .failed) rfl
  have size : Reachable sizeDelivered :=
    .notice denial (controlId := 5) (event := .size 512) rfl
  have release : Reachable released :=
    .notice size (controlId := 5) (event := .failed) rfl
  exact ⟨conflictReachable, rfl, rfl, .request release (request := create 7 true) rfl, rfl⟩

theorem registryAliasesAndNewEpoch :
    let bound : GammaWorld := ((Wayland.initial ({} : Data)).world.associateOutput 4 55).associateOutput 8 55
    let afterRemoval := (bound.removeOutputGlobal 55).associateOutput 9 55
    outputIdentity bound 4 = outputIdentity bound 8 ∧ outputIdentity afterRemoval 9 = 9 ∧
      afterRemoval.outputRemoved 4 = true ∧ afterRemoval.outputRemoved 8 = true := by
  decide

#print axioms ownerUnique
#print axioms onlyOwnerCanSet
#print axioms acquireChecksVacancy
#print axioms acquiringInstallsControl
#print axioms acquireFramesOtherOutput
#print axioms declinePreservesOwners
#print axioms acquireDeclineExclusive
#print axioms useClausePartition
#print axioms knownSubmissionLength
#print axioms retirementClausePartition
#print axioms gammaEventsExclusive
#print axioms revocationReleasesOwnership
#print axioms lateFailurePreservesReplacement
#print axioms validDestroyRestores
#print axioms inactiveDestroyFramesTables
#print axioms managerDestroyKeepsControls
#print axioms rulesOutsideInterface
#print axioms freeOutputChoiceReachable
#print axioms contentionAndRegrantReachable
#print axioms registryAliasesAndNewEpoch

end Wayland.GammaControl
