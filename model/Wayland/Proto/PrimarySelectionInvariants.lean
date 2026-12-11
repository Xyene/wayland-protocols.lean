import Wayland.Proto.PrimarySelectionReplay

namespace Wayland.PrimarySelection

theorem foreignReceiverFrame (s : PState) (id : Id) (obj : Object) (action : Action Op)
    (unowned : interfaces.contains obj.iface = false) :
    rules s id obj action = none := by
  cases obj with
  | foreign iface =>
    simp only [interfaces, Object.iface, List.contains_cons, List.contains_nil, Bool.or_false,
      Bool.or_eq_false_iff] at unowned
    unfold rules
    simp only [unowned.1, unowned.2.1, unowned.2.2.1, unowned.2.2.2, Bool.false_eq_true, ite_false]
  | compositor _ | seat _ | surface _ => rfl

theorem deviceConstructionTiesSeat (w : PWorld) (id seatObject seat : Id)
    (enabled : createDevice.Enabled (w, id, seatObject, seat)) :
    w.fresh id = true ∧ w.seatKey seatObject = some seat := enabled

theorem selectionWritesOnlyPrimary (w : PWorld) (seat : Id) (owner : Option Id)
    (accepted : selectPrimary w seat owner = .accept next events role tags) :
    next.selection seat .primary = owner ∧
      ∀ otherSeat otherKind, (otherSeat, otherKind) ≠ (seat, .primary) →
        next.selection otherSeat otherKind = w.selection otherSeat otherKind := by
  cases accepted
  exact ⟨select_owns w seat .primary owner, fun _ _ different => select_frames w owner different⟩

theorem appliedSelectionOwns (c : SelectionContext) (applied : c.applied = true)
    (accepted : selectionRule c = .accept next events role tags) :
    next.selection c.seat .primary = c.sourceId := by
  cases c with
  | mk state seat owner serial apply =>
    cases apply
    · contradiction
    cases witness : state.input.sawPress seat serial <;> cases owner with
    | none =>
      simp [selectionRule, Id.run, pure, ignoredSelection, clearSelection, witnessedPress,
        witness, Clause.test, Guard.ofBool, Decision.ofClause, Decision.withClauses,
        selectPrimary] at accepted
      obtain ⟨rfl, _, _, _⟩ := accepted
      exact select_owns _ _ _ _
    | some id =>
      cases sourceEntry : state.world.data.sources.lookup id with
      | none => simp [selectionRule, sourceEntry, Id.run, pure, badObject, err] at accepted
      | some src =>
        cases cancelled : src.cancelled <;>
          simp [selectionRule, sourceEntry, cancelled, Id.run, pure, cancelledSource,
            ignoredSelection, clearSelection, setSelection, witnessedPress, witness, Clause.test,
            Guard.ofBool, Decision.ofClause, Decision.withClauses, selectPrimary] at accepted
        obtain ⟨rfl, _, _, _⟩ := accepted
        exact select_owns _ _ _ _

theorem replacementObligatesCancellation (w : PWorld) (seat old : Id) (owner : Option Id)
    (previous : w.selection seat .primary = some old) (different : some old ≠ owner)
    (live : w.get old = some (.foreign source)) :
    selectPrimary w seat owner =
      .accept (w.select seat .primary owner).1 [selectionCancelled old source] := by
  simp [selectPrimary, World.select, previous, different, live, Object.iface]

theorem destroySourceClearsOwnership (w : PWorld) (id seat : Id) (kind : SelectionKind)
    (owns : w.selection seat kind = some id)
    (accepted : destroySource.effect (w, id) = .accept next events role tags) :
    next.selection seat kind = none := by
  cases accepted
  exact kill_clears_selection owns

theorem cancelSourceClearsOwnership (w : PWorld) (id seat : Id) (kind : SelectionKind)
    (src : Source) (owns : w.selection seat kind = some id) :
    (cancelSource.effect (w, id, src)).selection seat kind = none := by
  change (w.selection seat kind).filter (· != id) = none
  simp [owns]

theorem selectionEffectsDisjoint (c : SelectionContext) :
    (setSelection.Enabled c → ¬ clearSelection.Enabled c) ∧
      (ignoredSelection.Enabled c → ¬ setSelection.Enabled c ∧ ¬ clearSelection.Enabled c) := by
  cases c with
  | mk state seat owner serial applied =>
    cases owner <;> cases applied <;>
      simp [Clause.Enabled, setSelection, clearSelection, ignoredSelection, Guard.ofBool]

theorem pressWitnessUsesSeat (c : SelectionContext) (enabled : witnessedPress.Enabled c) :
    ∃ press ∈ c.state.input.presses, press.seat = c.seat ∧ press.serial = c.serial := by
  change c.state.input.sawPress c.seat c.serial = true at enabled
  obtain ⟨press, member, same⟩ := List.any_eq_true.mp enabled
  exact ⟨press, member, by simpa using same⟩

theorem offerActivationFollowsAnnouncement (w : PWorld) (dev id : Id) (entry : Offer)
    (enabled : selectOffer.Enabled (w, dev, id, entry)) :
    w.data.offers.lookup id = some entry ∧ entry.deviceId = dev ∧ entry.phase = .announced := enabled

theorem announcedOfferIsLive (w : PWorld) (dev id seat : Id)
    (enabled : announceOffer.Enabled (w, dev, id, seat)) :
    (announceOffer.effect (w, dev, id, seat)).liveRecipient ⟨id, offer, "offer", []⟩ = true := by
  have fresh : w.fresh id = true := enabled.1
  have alive : id ∉ w.dead := by
    simpa using (Bool.and_eq_true_iff.mp fresh).2
  simp [announceOffer, putOffer, World.withData, World.put, World.get, World.liveRecipient,
    Object.iface, alive]

theorem mimeAnnouncementAndTransferDisjoint (w : PWorld) (id : Id) (entry : Offer) (mime : String) :
    advertiseOfferMime.Enabled (w, id, entry, mime) → ¬ receiveMime.Enabled (w, entry, mime) := by
  intro advert transfer
  have announced : entry.phase = .announced := advert.1
  have selected : entry.phase = .selected := transfer.1
  simp [announced] at selected

theorem receiveChecksDisjointFromAccept (w : PWorld) (entry : Offer) (mime : String)
    (valid : receiveMime.Enabled (w, entry, mime)) :
    ¬ receiveInactive.Enabled (w, entry, mime) ∧ ¬ receiveUnadvertised.Enabled (w, entry, mime) :=
  ⟨fun inactive => inactive valid.1, fun missing => missing valid.2⟩

theorem receiveRuleAcceptsOnlyAdvertisedMime (w : PWorld) (entry : Offer) (mime : String)
    (accepted : receiveRule w entry mime = .accept next events role tags) :
    entry.phase = .selected ∧ mime ∈ entry.mimes := by
  cases phase : entry.phase <;> by_cases member : mime ∈ entry.mimes <;>
    simp [receiveRule, Clause.test, Guard.ofDecidable, receiveInactive, receiveUnadvertised,
      receiveMime, phase, member, Decision.ofClause, Decision.withClauses] at accepted ⊢

private def witnessWorld : PWorld :=
  {live := [(2, .seat 3), (4, .foreign manager)], data := {}}

private def witnessDevice : PWorld :=
  match createDevice.effect (witnessWorld, 5, 2, 3) with
  | .accept w _ _ _ => w
  | _ => witnessWorld

private def witnessOffer : Offer := ⟨5, 3, .announced, []⟩

private def witnessAnnounced : PWorld := announceOffer.effect (witnessDevice, 5, 6, 3)

private def witnessWithMime : PWorld :=
  advertiseOfferMime.effect (witnessAnnounced, 6, witnessOffer, "text/plain")

private def witnessAdvertised : Offer := {witnessOffer with mimes := ["text/plain"]}

private def witnessSelected : PWorld := selectOffer.effect (witnessWithMime, 5, 6, witnessAdvertised)

private def witnessExpired : PWorld := deselectOffer.effect (witnessSelected, 5)

theorem receiveGapOverlapReachable :
    createDevice.test (witnessWorld, 5, 2, 3) = true ∧
    announceOffer.test (witnessDevice, 5, 6, 3) = true ∧
    advertiseOfferMime.test (witnessAnnounced, 6, witnessOffer, "text/plain") = true ∧
    selectOffer.test (witnessWithMime, 5, 6, witnessAdvertised) = true ∧
    deselectOffer.test (witnessSelected, 5) = true ∧
    ∃ expired, witnessExpired.data.offers.lookup 6 = some expired ∧
      receiveInactive.test (witnessExpired, expired, "image/png") = true ∧
      receiveUnadvertised.test (witnessExpired, expired, "image/png") = true := by
  exact ⟨rfl, rfl, rfl, rfl, rfl, {witnessAdvertised with phase := .expired}, rfl, rfl, rfl⟩

#print axioms foreignReceiverFrame
#print axioms deviceConstructionTiesSeat
#print axioms selectionWritesOnlyPrimary
#print axioms appliedSelectionOwns
#print axioms replacementObligatesCancellation
#print axioms destroySourceClearsOwnership
#print axioms cancelSourceClearsOwnership
#print axioms selectionEffectsDisjoint
#print axioms pressWitnessUsesSeat
#print axioms offerActivationFollowsAnnouncement
#print axioms announcedOfferIsLive
#print axioms mimeAnnouncementAndTransferDisjoint
#print axioms receiveChecksDisjointFromAccept
#print axioms receiveRuleAcceptsOnlyAdvertisedMime
#print axioms receiveGapOverlapReachable

end Wayland.PrimarySelection
