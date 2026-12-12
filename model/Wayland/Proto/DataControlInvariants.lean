import Wayland.Proto.DataControlReplay

namespace Wayland.DataControl

theorem foreignReceiverFrame {id : Id} (outside : protocol.owns shared s id obj = false) :
    (protocol.scoped shared).rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

theorem constructorRecordsSeat (c : NewDevice) (accepted : (newDeviceClause family).effect c =
    .accept next events role clauses) :
    next.data.devices c.newId = some {seat := c.seat, version := c.version} ∧
      next.get c.newId = some (.foreign (family.iface .device)) := by
  cases accepted
  simp [putDevice, replace, World.withData, World.put, World.get]

theorem managerRetirementKeepsChildren (c : Retirement)
    (accepted : (retireManagerClause family).effect c = .accept next events role clauses) :
    next.data.devices = c.world.data.devices ∧ next.data.sources = c.world.data.sources ∧
      next.data.offers = c.world.data.offers := by
  cases accepted
  exact ⟨rfl, rfl, rfl⟩

theorem sourceRetirementClearsOwnership (c : Retirement)
    (accepted : (retireSourceClause family).effect c = .accept next events role clauses) :
    next.data.sources c.id = none ∧
      ∀ seat kind, next.selection seat kind ≠ some c.id := by
  cases accepted
  constructor
  · simp [putSource, replace, World.withData, World.kill]
  · intro seat kind h
    change (c.world.selection seat kind).filter (· != c.id) = some c.id at h
    cases prev : c.world.selection seat kind with
    | none => simp [prev] at h
    | some old =>
      by_cases same : old = c.id
      · simp [prev, same] at h
      · simp [prev, same] at h

theorem selectionSetsOwner (c : Selection) :
    c.apply.1.selection c.device.seat c.kind = c.sourceId := by
  unfold Selection.apply
  exact select_owns _ _ _ _

theorem selectionFramesOtherSlots (c : Selection)
    (other : (seat, kind) ≠ (c.device.seat, c.kind)) :
    c.apply.1.selection seat kind = c.world.selection seat kind := by
  unfold Selection.apply
  rw [select_frames _ _ other]
  cases primary : c.kind <;> cases src : c.source <;> rfl

theorem selectionConsumesSource {id : Id} (c : Selection) (entry : c.source = some (id, source)) :
    c.apply.1.data.sources id = some {source with used := some c.kind} := by
  simp [Selection.apply, entry, putSource, withPrimary, World.select, World.withData, replace]

theorem selectionCancelsReplacedSource (c : Selection)
    (previous : c.world.selection c.device.seat c.kind = some old)
    (changed : c.sourceId ≠ some old)
    (live : c.world.get old = some object) :
    c.apply.2 = [selectionCancelled old object.iface] := by
  have unequal : ¬ some old = c.sourceId := Ne.symm changed
  have selectEvents (w : DWorld)
      (selected : w.selection c.device.seat c.kind = some old)
      (recipient : w.get old = some object) :
      (w.select c.device.seat c.kind c.sourceId).2 = [selectionCancelled old object.iface] := by
    simp [World.select, selected, recipient, unequal]
  unfold Selection.apply
  split <;> split <;> exact selectEvents _ previous live

theorem cancelledClearsOnlyItsOwnership (w : DWorld) (id : Id) (source : Source) :
    (cancelSource w id source).data.sources id = some {source with cancelled := true} ∧
      (cancelSource w id source).selection seat kind = (w.selection seat kind).filter (· != id) := by
  simp [cancelSource, putSource, replace, World.selection, World.withData]

theorem activeSourceNeverFresh {id : Id} (c : Selection) (prior : c.source = some (id, source))
    (used : source.used = some previous) :
    ¬ (useSourceClause family kind).Enabled c := by
  cases kind <;>
    (intro publish
     have source := (Bool.and_eq_true_iff.mp publish).2
     simp [prior, used] at source)

theorem clearAndPublishExclusive (c : Selection) :
    ¬ ((clearSelectionClause family kind).Enabled c ∧ (useSourceClause family kind).Enabled c) := by
  cases kind <;>
    (intro ⟨clear, publish⟩
     have empty := (Bool.and_eq_true_iff.mp clear).2
     have source := (Bool.and_eq_true_iff.mp publish).2
     simp [Selection.source, Option.isNone_iff_eq_none.mp empty] at source)

theorem unsupportedExcludesAppliedSelection (c : Selection)
    (ignore : (unsupportedPrimaryClause family).Enabled c) :
    c.applies family = false := by
  have unsupported := (Bool.and_eq_true_iff.mp ignore).2
  have primary := (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp ignore).1).2
  have h := of_decide_eq_true primary
  cases supported : c.primarySupported
  · simp [Selection.applies, h, supported]
  · simp [supported] at unsupported

theorem inactiveExcludesAppliedSelection (c : Selection)
    (inactive : (deadDeviceClause family).Enabled c) :
    c.applies family = false := by
  have notOperational := (Bool.and_eq_true_iff.mp inactive).2
  cases active : c.operational
  · simp [Selection.applies, active]
  · simp [active] at notOperational

theorem unavailableExcludesInactive (c : Selection) :
    ¬ ((primaryVersionClause family).Enabled c ∧ (deadDeviceClause family).Enabled c) := by
  intro ⟨unavailable, inactive⟩
  have available := (Bool.and_eq_true_iff.mp inactive).1
  change !c.available family = true at unavailable
  simp [available] at unavailable

theorem freshAndUsedDisjoint (c : Selection)
    (fresh : c.source.any (fun (id, source) =>
      liveAs c.world family .source id && source.used.isNone && !source.cancelled) = true)
    (used : c.source.any (fun (_, source) => source.used.isSome) = true) : False := by
  cases source : c.source with
  | none => simp [source] at used
  | some entry =>
    obtain ⟨id, s⟩ := entry
    simp [source] at fresh used
    simp [fresh.1.2] at used

theorem nullAndUsedDisjoint (c : Selection) (empty : c.sourceId.isNone = true) :
    c.source.any (fun (_, source) => source.used.isSome) = false := by
  simp [Selection.source, Option.isNone_iff_eq_none.mp empty]

theorem unavailableExcludesUnsupported (c : Selection) :
    ¬ ((primaryVersionClause family).Enabled c ∧ (unsupportedPrimaryClause family).Enabled c) := by
  intro ⟨unavailable, ignore⟩
  have available := (Bool.and_eq_true_iff.mp
    (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp ignore).1).1).1
  change !c.available family = true at unavailable
  simp [available] at unavailable

theorem reuseFaultsExclusive (c : Selection) :
    ¬ ((usedSourceClause family kind).Enabled c ∧ (earlyUsedSourceClause family).Enabled c) := by
  cases kind <;>
    (intro ⟨known, early⟩
     have after := of_decide_eq_true (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp known).1).2
     have before := of_decide_eq_true (Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp early).1).2
     omega)

theorem advertisementsExclusive (c : Advertise) :
    ¬ ((advertiseClause family).Enabled c ∧ (invalidOfferClause family).Enabled c) ∧
    ¬ ((advertiseClause family).Enabled c ∧ (latePrimaryOfferClause family).Enabled c) ∧
    ¬ ((invalidOfferClause family).Enabled c ∧ (latePrimaryOfferClause family).Enabled c) := by
  simp only [Clause.Enabled, advertiseClause, invalidOfferClause, latePrimaryOfferClause,
    Guard.ofDecidable]
  cases c.source.used with
  | none => simp
  | some kind => cases kind <;> simp

theorem introductionCreatesOffer (c : NewOffer) :
    ((introduceOfferClause family).effect c).get c.offerId = some (.foreign (family.iface .offer)) ∧
      ((introduceOfferClause family).effect c).data.offers c.offerId = some {device := c.id} := by
  simp [introduceOfferClause, putDevice, putOffer, replace, World.withData, World.put, World.get]

theorem selectionEventFramesOtherKind (c : SelectionEvent) (different : kind ≠ c.kind) :
    (c.replace.data.devices c.id).map (·.current kind) = some (c.device.current kind) := by
  cases h : c.kind <;> cases kind <;>
    simp_all [SelectionEvent.replace, SelectionEvent.announcesPrimary, withPrimary,
      putDevice, replace, Device.assign, Device.current, World.withData]

theorem clearingExpiresPreviousOffer {id : Id} (c : SelectionEvent) (empty : c.offerId = none)
    (old : c.device.current c.kind = some id) (known : c.world.data.offers id = some offer) :
    c.replace.data.offers id = some {offer with phase := .expired} := by
  simp [SelectionEvent.replace, empty, old, editOffer, known, putDevice, putOffer,
    World.withData, withPrimary]
  split <;> simp [replace]

theorem receivingKeepsOffer (c : Receive) : (receiveClause family).effect c = .accept c.world := rfl

theorem receiveBranchesExclusive (c : Receive) :
    ¬ ((receiveClause family).Enabled c ∧ (receiveBoundaryClause family).Enabled c) := by
  intro ⟨receive, boundary⟩
  have active := (Bool.and_eq_true_iff.mp receive).1
  change !c.active = true at boundary
  simp [active] at boundary

theorem receiveMimeBranchesExclusive (c : Receive) :
    ¬ ((receiveClause family).Enabled c ∧ (receiveUnlistedMimeClause family).Enabled c) := by
  intro ⟨receive, alternative⟩
  have listed := (Bool.and_eq_true_iff.mp receive).2
  have unlisted := (Bool.and_eq_true_iff.mp alternative).2
  rw [listed] at unlisted
  contradiction

theorem unlistedMimeExcludesInactive (c : Receive) :
    ¬ ((receiveUnlistedMimeClause family).Enabled c ∧ (receiveBoundaryClause family).Enabled c) := by
  intro ⟨receive, boundary⟩
  have active := (Bool.and_eq_true_iff.mp receive).1
  change !c.active = true at boundary
  simp [active] at boundary

theorem acceptedOutputsHaveLiveRecipients (accepted : step s r = .ok next events) :
    ∀ e ∈ events, ∀ m ∈ e.messages, next.world.liveRecipient m = true :=
  Wayland.stepRequiresLiveRecipients accepted

/-- `cancelled` is sent only for a source "replaced by another data source", so
every cancelled source has been used. Each writer of `sources` keeps this. -/
def CancelledSourcesUsed (w : DWorld) : Prop :=
  ∀ id source, w.data.sources id = some source → source.cancelled = true → source.used.isSome = true

theorem putSourceKeepsCancelledUsed {w : DWorld} {value : Option Source}
    (inv : CancelledSourcesUsed w)
    (fits : ∀ s, value = some s → s.cancelled = true → s.used.isSome = true) :
    CancelledSourcesUsed (putSource w key value) := by
  intro id source found cancelled
  simp only [putSource, World.withData, replace] at found
  split at found
  · exact fits source found cancelled
  · exact inv id source found cancelled

theorem newSourceKeepsCancelledUsed (inv : CancelledSourcesUsed w) :
    CancelledSourcesUsed (putSource (w.put newId object) newId (some {})) :=
  putSourceKeepsCancelledUsed (w := w.put newId object) inv (by
    intro s found cancelled
    cases found
    simp at cancelled)

theorem advertiseKeepsCancelledUsed (c : Advertise) (enabled : (advertiseClause family).Enabled c)
    (inv : CancelledSourcesUsed c.world) :
    CancelledSourcesUsed (putSource c.world c.id (some {c.source with mimes := c.mime :: c.source.mimes})) := by
  simp only [Clause.Enabled, advertiseClause, Guard.ofDecidable] at enabled
  exact putSourceKeepsCancelledUsed inv (by
    intro s found cancelled
    cases found
    simp [enabled.2] at cancelled)

private theorem applySources (c : Selection) :
    c.apply.1.data.sources = match c.source with
      | none => c.world.data.sources
      | some (key, source) => replace c.world.data.sources key (some {source with used := some c.kind}) := by
  unfold Selection.apply
  rcases hs : c.source with _ | ⟨key, source⟩ <;>
    by_cases h : c.kind = .primary <;>
    simp [h, putSource, withPrimary, World.select, World.withData]

theorem selectionKeepsCancelledUsed (c : Selection) (inv : CancelledSourcesUsed c.world) :
    CancelledSourcesUsed c.apply.1 := by
  intro key source found cancelled
  rw [applySources] at found
  rcases hs : c.source with _ | ⟨old, prior⟩ <;> simp only [hs] at found
  · exact inv key source found cancelled
  · simp only [replace] at found
    split at found
    · cases found
      rfl
    · exact inv key source found cancelled

theorem cancelKeepsCancelledUsed (used : src.used.isSome = true) (inv : CancelledSourcesUsed w) :
    CancelledSourcesUsed (cancelSource w key src) := by
  intro other s found cancelled
  have kept := putSourceKeepsCancelledUsed (w := w) (key := key)
    (value := some {src with cancelled := true}) inv (by
      intro s same _
      cases same
      exact used)
  exact kept other s (by simpa [cancelSource] using found) cancelled

/-- Under the invariant, `dataControl.offerOnInvalidSource` is unreachable:
one of the three offer clauses applies to every recorded source. -/
theorem advertisementsTotal (c : Advertise) (inv : CancelledSourcesUsed c.world)
    (recorded : c.world.data.sources c.id = some c.source) :
    (advertiseClause family).Enabled c ∨ (invalidOfferClause family).Enabled c ∨
      (latePrimaryOfferClause family).Enabled c := by
  simp only [Clause.Enabled, advertiseClause, invalidOfferClause, latePrimaryOfferClause,
    Guard.ofDecidable, decide_eq_true_eq]
  cases used : c.source.used with
  | none =>
    have fresh : c.source.cancelled = false := by
      cases h : c.source.cancelled
      · rfl
      · simpa [used] using inv c.id c.source recorded h
    exact Or.inl ⟨rfl, fresh⟩
  | some kind => cases kind <;> simp

/-- Under the invariant, the unused-but-cancelled source that
`dataControl.selectionSourceUnproven` needs cannot occur. -/
theorem unusedSourceNotCancelled (c : Selection) (inv : CancelledSourcesUsed c.world)
    (entry : c.source = some (key, src)) (unused : src.used = none) :
    src.cancelled = false := by
  cases h : src.cancelled
  · rfl
  · have found : c.world.data.sources key = some src := by
      unfold Selection.source at entry
      cases sid : c.sourceId with
      | none => simp [sid] at entry
      | some sid' =>
        cases look : c.world.data.sources sid' with
        | none => simp [sid, look] at entry
        | some s' =>
          simp [sid, look] at entry
          obtain ⟨rfl, rfl⟩ := entry
          exact look
    simpa [unused] using inv key src found h

#print axioms foreignReceiverFrame
#print axioms putSourceKeepsCancelledUsed
#print axioms newSourceKeepsCancelledUsed
#print axioms advertiseKeepsCancelledUsed
#print axioms selectionKeepsCancelledUsed
#print axioms cancelKeepsCancelledUsed
#print axioms advertisementsTotal
#print axioms unusedSourceNotCancelled
#print axioms constructorRecordsSeat
#print axioms managerRetirementKeepsChildren
#print axioms sourceRetirementClearsOwnership
#print axioms selectionSetsOwner
#print axioms selectionFramesOtherSlots
#print axioms selectionConsumesSource
#print axioms selectionCancelsReplacedSource
#print axioms cancelledClearsOnlyItsOwnership
#print axioms activeSourceNeverFresh
#print axioms clearAndPublishExclusive
#print axioms unsupportedExcludesAppliedSelection
#print axioms inactiveExcludesAppliedSelection
#print axioms unavailableExcludesInactive
#print axioms freshAndUsedDisjoint
#print axioms nullAndUsedDisjoint
#print axioms unavailableExcludesUnsupported
#print axioms reuseFaultsExclusive
#print axioms advertisementsExclusive
#print axioms introductionCreatesOffer
#print axioms selectionEventFramesOtherKind
#print axioms clearingExpiresPreviousOffer
#print axioms receivingKeepsOffer
#print axioms receiveBranchesExclusive
#print axioms receiveMimeBranchesExclusive
#print axioms unlistedMimeExcludesInactive
#print axioms acceptedOutputsHaveLiveRecipients

end Wayland.DataControl
