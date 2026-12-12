import Wayland.Proto.DataDeviceReplay

namespace Wayland.DataDevice

inductive Reachable : DState → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | observe : Reachable s → Reachable
      {s with world := observeMessage s.world msg, input := Replay.inputEvent s.input msg}

inductive Continues : DState → DState → Prop
  | refl : Continues s s
  | request : Continues first s → Wayland.step rules s r = .ok next events → Continues first next
  | observe : Continues first s → Continues first
      {s with world := observeMessage s.world msg, input := Replay.inputEvent s.input msg}

theorem dragIconPermanent (later : Continues first last)
    (assigned : first.roles surface = some dragIcon) : last.roles surface = some dragIcon := by
  induction later with
  | refl => exact assigned
  | request _ step keeps => exact stepKeepsRole step keeps
  | observe _ keeps => exact keeps

theorem destroyedNeverOK (_ : Reachable s) (dead : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead dead

theorem finishNeedsDropAndNegotiation (h : finishFault o = none) :
    o.phase = .dropped ∧ o.accepted.isSome = true ∧ o.finalAction ≠ 0 ∧ o.finalAction ≠ 4 := by
  unfold finishFault at h
  split at h
  · contradiction
  split at h
  · contradiction
  split at h
  · contradiction
  split at h
  · contradiction
  · rename_i valid
    refine ⟨?_, ?_, fun eq => valid (.inr (.inr (.inl eq))), ?_⟩
    · exact Classical.byContradiction fun phase => valid (.inl phase)
    · cases mime : o.accepted with
      | none => exact False.elim (valid (.inr (.inl mime)))
      | some => rfl
    · exact fun eq => valid (.inr (.inr (.inr eq)))

theorem invalidatedTouchCannotGrab
    (absent : ∀ entry ∈ s.contacts, entry.1.1 ≠ seat) :
    activeTouchGrab s seat origin serial = false := by
  unfold activeTouchGrab
  apply List.any_eq_false.mpr
  intro entry present
  obtain ⟨⟨key, contact⟩, target⟩ := entry
  have unequal : key ≠ seat := absent _ present
  simp [unequal]

theorem repeatSourceActionsRequiresError {srcId : Id} (valid : validMask mask = true)
    (previous : src.actions.isSome = true) :
    sourceActionsRule w srcId src mask =
      (gap "sourceActionsTiming" true).withClauses [sourceTiming.id] := by
  have phase : (Phase.state == Phase.state) = true := rfl
  simp [sourceActionsRule, resolveChecks, Clause.active, Clause.test, Guard.ofBool,
    sourceMask, sourceTiming, valid, previous, Decision.ofClause, phase]

theorem actionConfiguredCannotBecomeSelection {srcId : Id}
    (present : w.data.sources.lookup srcId = some src) (actions : src.actions.isSome = true) :
    selectionRule w seat (some srcId) =
      (gap "selectionWithActions" true).withClauses [selectionUsesActions.id] := by
  simp [selectionRule, present, actions, Id.run, pure, activeCheck,
    Clause.test, selectionUsesActions, Guard.ofBool, Decision.ofClause]

theorem sourceUseCannotBeRepeated {srcId : Id} (present : w.data.sources.lookup srcId = some src)
    (used : src.used.isSome = true) (noActions : src.actions.isSome = false) :
    selectionRule w seat (some srcId) = gap "usedSource" := by
  simp [selectionRule, present, used, Id.run, pure, activeCheck, Clause.test,
    selectionUsesActions, Guard.ofBool, noActions]

theorem ignoredSelectionUsesSource {srcId : Id} (present : w.data.sources.lookup srcId = some src)
    (unused : src.used.isSome = false) (noActions : src.actions.isSome = false)
    (live : src.cancelled = false) :
    selectionRule w seat (some srcId) false = .accept (World.useSource w (some srcId) .selection) := by
  simp [selectionRule, present, unused, live, Id.run, pure, activeCheck, Clause.test,
    selectionUsesActions, Guard.ofBool, noActions]

theorem touchGrab_hasObservedContact
    (valid : activeTouchGrab input seat origin serial = true) :
    ∃ contact, ((seat, contact), origin) ∈ input.contacts ∧
      ∃ evidence ∈ input.presses, evidence.kind = .touch ∧ evidence.seat = seat ∧
        evidence.contact = some contact ∧ evidence.serial = serial ∧ evidence.surface = some origin := by
  unfold activeTouchGrab at valid
  obtain ⟨⟨⟨key, contact⟩, surface⟩, live, same⟩ := List.any_eq_true.mp valid
  simp only [Bool.and_eq_true, beq_iff_eq] at same
  obtain ⟨⟨seatEq, surfaceEq⟩, same⟩ := same
  subst key
  subst surface
  refine ⟨contact, live, ?_⟩
  cases found : input.presses.find? (fun p =>
    p.kind == .touch && p.seat == seat && p.contact == some contact) with
  | none => simp [found] at same
  | some p =>
    have equalities := List.find?_some found
    have member := List.mem_of_find?_eq_some found
    simp [found] at same
    simp only [Bool.and_eq_true, beq_iff_eq] at equalities
    have hasTouchKind := equalities.1.1
    have touch : p.kind = .touch := by
      cases k : p.kind
      · rw [k] at hasTouchKind
        cases hasTouchKind
      · rw [k] at hasTouchKind
        cases hasTouchKind
      · rfl
    exact ⟨p, member, touch, equalities.1.2, equalities.2, same.1, same.2⟩

private def bindManager : DState :=
  match Wayland.step rules (Wayland.initial {}) ⟨3, manager, .core (.bind (.foreign manager) 3)⟩ with
  | .ok next _ => next
  | _ => Wayland.initial {}

private theorem bindManager_reachable : Reachable bindManager := .request (r := ⟨3, manager, .core (.bind (.foreign manager) 3)⟩) .initial rfl

private def bindSeat : DState :=
  match Wayland.step rules bindManager ⟨4, "wl_seat", .core (.bind (.seat 21) 9)⟩ with
  | .ok next _ => next
  | _ => bindManager

private theorem bindSeat_reachable : Reachable bindSeat := .request (r := ⟨4, "wl_seat", .core (.bind (.seat 21) 9)⟩) bindManager_reachable rfl

private def withSource : DState :=
  match Wayland.step rules bindSeat ⟨3, manager, .protocol (.createSource 5)⟩ with
  | .ok next _ => next
  | _ => bindSeat

private theorem withSource_reachable : Reachable withSource :=
  .request (r := ⟨3, manager, .protocol (.createSource 5)⟩) bindSeat_reachable rfl

private def withActions : DState :=
  match Wayland.step rules withSource ⟨5, source, .protocol (.sourceActions 1)⟩ with
  | .ok next _ => next
  | _ => withSource

theorem sourceFaultOverlapReachable :
    ∃ s, Reachable s ∧
      ∃ src, s.world.data.sources.lookup 5 = some src ∧
        sourceMask.Enabled ⟨s.world, 5, src, 8⟩ ∧
        sourceTiming.Enabled ⟨s.world, 5, src, 8⟩ ∧
        Wayland.step rules s ⟨5, source, .protocol (.sourceActions 8)⟩ =
          .unspecified ⟨"dataDevice.sourceFaultOverlap", true⟩ :=
  ⟨withActions, .request (r := ⟨5, source, .protocol (.sourceActions 1)⟩) withSource_reachable rfl, {version := 3, actions := some 1},
    rfl, rfl, rfl, rfl⟩

private def withDevice : DState :=
  match Wayland.step rules bindSeat ⟨3, manager, .protocol (.getDevice 5 4)⟩ with
  | .ok next _ => next
  | _ => bindSeat

private theorem withDevice_reachable : Reachable withDevice :=
  .request (r := ⟨3, manager, .protocol (.getDevice 5 4)⟩) bindSeat_reachable rfl

private def event (iface name : String) (id : Id) (args : Array Lean.Json) : Replay.Message :=
  ⟨"event", 0, id, iface, name, args, none, some 3, .null, none⟩

private def afterEvent (s : DState) (m : Replay.Message) : DState :=
  {s with world := observeMessage s.world m, input := Replay.inputEvent s.input m}

private def withOffer := afterEvent withDevice (event device "data_offer" 5 #[Lean.toJson 6])
private theorem withOffer_reachable : Reachable withOffer := .observe withDevice_reachable

private def withSelection := afterEvent withOffer (event device "selection" 5 #[Lean.toJson 6])

theorem selectionActionOverlapReachable :
    ∃ s, Reachable s ∧ ∃ o, s.world.data.offers.lookup 6 = some o ∧
      let context : OfferActionContext := ⟨⟨s.world, 6, o⟩, 8, 2⟩
      actionsSelection.Enabled context ∧ destinationMask.Enabled context ∧
        preferredAction.Enabled context ∧
        Wayland.step rules s ⟨6, offer, .protocol (.offerActions 8 2)⟩ =
          .unspecified ⟨"dataDevice.offerActionOverlap", true⟩ :=
  ⟨withSelection, .observe withOffer_reachable, {deviceId := 5, version := 3, phase := .selection},
    rfl, rfl, rfl, rfl, rfl⟩

private def withSourceMask := afterEvent withOffer (event offer "source_actions" 6 #[Lean.toJson 5])
private def withAsk := afterEvent withSourceMask (event offer "action" 6 #[Lean.toJson 4])
private def withEnter := afterEvent withAsk
  (event device "enter" 5 #[Lean.toJson 18, Lean.toJson 0, Lean.toJson 0, Lean.toJson 0, Lean.toJson 6])
private def withDrop := afterEvent withEnter (event device "drop" 5 #[])

theorem askActionOverlapReachable :
    ∃ s, Reachable s ∧ ∃ o, s.world.data.offers.lookup 6 = some o ∧
      let context : OfferActionContext := ⟨⟨s.world, 6, o⟩, 8, 2⟩
      askAction.Enabled context ∧ destinationMask.Enabled context ∧
        preferredAction.Enabled context ∧
        Wayland.step rules s ⟨6, offer, .protocol (.offerActions 8 2)⟩ =
          .unspecified ⟨"dataDevice.offerActionOverlap", true⟩ :=
  ⟨withDrop, .observe (.observe (.observe (.observe withOffer_reachable))),
    {deviceId := 5, version := 3, phase := .dropped, sourceMask := some 5, action := 4},
    rfl, rfl, rfl, rfl, rfl⟩

theorem recordedAskChoiceUsedForFinish (o : Offer)
    (ask : o.action = 4) (choice : o.askChoice = some action) : o.finalAction = action := by
  simp [Offer.finalAction, ask, choice]

theorem selectionAndAskDisjoint (selection : actionsSelection.Enabled c) :
    ¬ askAction.Enabled c := by
  change (c.value.phase == .selection) = true at selection
  change (c.value.phase == .dropped && _ && _) ≠ true
  have other : (c.value.phase == .dropped) = false := by
    cases h : c.value.phase <;> first | rfl | (rw [h] at selection; cases selection)
  simp [other]

#print axioms dragIconPermanent
#print axioms destroyedNeverOK
#print axioms finishNeedsDropAndNegotiation
#print axioms invalidatedTouchCannotGrab
#print axioms repeatSourceActionsRequiresError
#print axioms sourceUseCannotBeRepeated
#print axioms ignoredSelectionUsesSource
#print axioms actionConfiguredCannotBecomeSelection
#print axioms touchGrab_hasObservedContact
#print axioms sourceFaultOverlapReachable
#print axioms selectionActionOverlapReachable
#print axioms askActionOverlapReachable
#print axioms recordedAskChoiceUsedForFinish
#print axioms selectionAndAskDisjoint

end Wayland.DataDevice
