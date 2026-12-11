import Wayland.Proto.ForeignToplevelReplay

namespace Wayland.ForeignToplevel

theorem rectangleSetClearExclusive (context : HandleContext × Rectangle) :
    ¬ (rectangleSet.Enabled context ∧ rectangleClear.Enabled context) := by
  intro ⟨positive, zero⟩
  have widthPositive : 0 < context.2.width := positive.1
  have widthZero : context.2.width = 0 := zero.1
  omega

theorem rectangleSetGapExclusive (context : HandleContext × Rectangle) :
    ¬ (rectangleSet.Enabled context ∧ rectangleUnspecified.Enabled context) := by
  intro ⟨positive, unspecified⟩
  have yes := rectangleSet.test_reflects context |>.mpr positive
  have no := rectangleUnspecified.test_reflects context |>.mpr unspecified
  change !(rectangleSet.test context || rectangleClear.test context) = true at no
  simp [yes] at no

theorem rectangleClearGapExclusive (context : HandleContext × Rectangle) :
    ¬ (rectangleClear.Enabled context ∧ rectangleUnspecified.Enabled context) := by
  intro ⟨zero, unspecified⟩
  have yes := rectangleClear.test_reflects context |>.mpr zero
  have no := rectangleUnspecified.test_reflects context |>.mpr unspecified
  change !(rectangleSet.test context || rectangleClear.test context) = true at no
  simp [yes] at no

theorem stopClausesExclusive (family : Family) (c : ManagerContext) :
    ¬ ((stopClause family).Enabled c ∧ (stopAgain family).Enabled c) := by
  intro ⟨first, repeated⟩
  have first : (c.manager.phase == .active) = true := first
  have repeated : (c.manager.phase != .active) = true := repeated
  simp [bne, first] at repeated

theorem introducedHandleRegistered (family : Family) (c : ManagerContext) (id : Id) :
    ((introduceHandle family).effect (c, id)).get id = some (.foreign family.handle) := by
  simp [introduceHandle, putManager, putHandle, World.get, World.put, World.withData]

theorem introducedHandleLives (family : Family) (c : ManagerContext) (id : Id)
    (fresh : c.world.fresh id = true) :
    liveAs ((introduceHandle family).effect (c, id)) id family.handle = true := by
  have notDead := (Bool.and_eq_true_iff.mp fresh).2
  have sameDead : ((introduceHandle family).effect (c, id)).dead = c.world.dead := rfl
  simp only [liveAs, World.liveRecipient, sameDead, notDead, introducedHandleRegistered]
  simp [Object.iface]

theorem stagedTitlePreservesPublished (family : Family) (c : HandleContext) (title : String) :
    (((recordTitle family).effect (c, title)).data.handles c.id).map (·.published) =
      some c.handle.published := by
  simp [recordTitle, putHandle, World.withData, store]

theorem stagedAppIdPreservesPublished (family : Family) (c : HandleContext) (appId : String) :
    (((recordAppId family).effect (c, appId)).data.handles c.id).map (·.published) =
      some c.handle.published := by
  simp [recordAppId, putHandle, World.withData, store]

theorem donePublishesEntireBatch (family : Family) (c : HandleContext) :
    (((publish family).effect c).data.handles c.id).map (·.published) =
      some (some c.handle.pending) := by
  simp [publish, putHandle, World.withData, store]

theorem extAfterFinishCannotIntroduce (c : ManagerContext) (id : Id)
    (finished : c.manager.phase = .finished) :
    (introduceHandle .ext).test (c, id) = false := by
  have inactive : (ManagerPhase.finished == .active) = false := rfl
  have separate : (Family.ext == .wlr) = false := rfl
  simp [introduceHandle, Clause.test, Guard.ofBool, finished, inactive, separate]

theorem finishDoesNotRemoveHandles (family : Family) (c : ManagerContext) :
    ((finishManager family).effect c).data.handles = c.world.data.handles := by
  cases family <;> rfl

theorem closeLeavesHandleLive (family : Family) (c : HandleContext) :
    ((closeHandle family).effect c).get c.id = c.world.get c.id := rfl

theorem closeSetsInert (family : Family) (c : HandleContext) :
    (((closeHandle family).effect c).data.handles c.id).map (·.closed) = some true := by
  simp [closeHandle, putHandle, World.withData, store]

theorem outputLeaveHasPriorEnter (c : HandleContext) (output : Id)
    (allowed : removeOutput.Enabled (c, output)) : output ∈ c.handle.entered := by
  apply List.contains_iff_mem.mp
  exact (Bool.and_eq_true_iff.mp allowed).2

theorem retiredHandlePayloadGone (family : Family) (c : HandleContext) :
    (destroyHandle family).effect c =
      .accept (putHandle (c.world.kill c.id) c.id none) := rfl

theorem foreignReceiverFrame (s : TState) (id : Id) (obj : Object) (action : Action Op)
    (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame _ outside

inductive Reachable : TState → Prop where
  | initial : Reachable (Wayland.initial ({} : Data))
  | request : Reachable s → step s r = .ok next es → Reachable next
  | event {id : Id} {iface : String} {event : ServerEvent} :
      Reachable s → observe s.world id iface event = .ok (w, tags) →
      Reachable {s with world := w}

private def after (s : TState) (request : Request Op) : TState :=
  match step s request with
  | .ok next _ => next
  | _ => s

private def heard (s : TState) (id : Id) (iface : String) (event : ServerEvent) : TState :=
  match observe s.world id iface event with
  | .ok (next, _) => {s with world := next}
  | _ => s

private def init : TState := Wayland.initial ({} : Data)

private def worldWithSurface : TState :=
  let s := after init ⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩
  after s ⟨3, "wl_compositor", .core (.createSurface 4)⟩

private theorem surfaceReachable : Reachable worldWithSurface :=
  .request (.request .initial (r := ⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩) rfl)
    (r := ⟨3, "wl_compositor", .core (.createSurface 4)⟩) rfl

private def wlrBound : TState :=
  after worldWithSurface ⟨5, Family.wlr.manager, .core (.bind (.foreign Family.wlr.manager) 3)⟩

private theorem wlrBoundReachable : Reachable wlrBound :=
  .request surfaceReachable (r := ⟨5, Family.wlr.manager, .core (.bind (.foreign Family.wlr.manager) 3)⟩) rfl

private def wlrStopped : TState := after wlrBound ⟨5, Family.wlr.manager, .protocol .stop⟩

private theorem wlrStoppedReachable : Reachable wlrStopped :=
  .request wlrBoundReachable (r := ⟨5, Family.wlr.manager, .protocol .stop⟩) rfl

private def wlrHandle : TState := heard wlrStopped 5 Family.wlr.manager (.toplevel 6)

theorem wlrHandleCanArriveAfterStop :
    Reachable wlrHandle ∧ liveAs wlrHandle.world 6 Family.wlr.handle = true :=
  ⟨.event wlrStoppedReachable (id := 5) (iface := Family.wlr.manager) (event := .toplevel 6) rfl, rfl⟩

private def wlrClosed : TState := heard wlrHandle 6 Family.wlr.handle .closed

private theorem closedReachable : Reachable wlrClosed :=
  .event wlrHandleCanArriveAfterStop.1 (id := 6) (iface := Family.wlr.handle) (event := .closed) rfl

private def rectangleReq (width height : Int) : Request Op :=
  ⟨6, Family.wlr.handle, .protocol (.rectangle ⟨4, 0, 0, width, height⟩)⟩

/-- The same well-typed request has unresolved dimensions when open and is
unconditionally ignored after close, as the XML specifies for an inert handle. -/
theorem closedRectanglePrecedenceReachable :
    Reachable wlrHandle ∧ Reachable wlrClosed ∧
    step wlrHandle (rectangleReq (-1) 1) =
      .unspecified ⟨"foreignToplevel.invalidRectangleDefinition", false⟩ ∧
    step wlrClosed (rectangleReq (-1) 1) = .ok wlrClosed [] :=
  ⟨wlrHandleCanArriveAfterStop.1, closedReachable, rfl, rfl⟩

theorem closedDoneRefuted : Reachable wlrClosed ∧ refutes wlrClosed.world 6 Family.wlr.handle .done = true :=
  ⟨closedReachable, rfl⟩

theorem wlrInitialDoneNeedsState :
    Reachable wlrHandle ∧ refutes wlrHandle.world 6 Family.wlr.handle .done = true ∧
    refutes (heard wlrHandle 6 Family.wlr.handle (.stateBytes 0)).world 6 Family.wlr.handle .done = false :=
  ⟨wlrHandleCanArriveAfterStop.1, rfl, rfl⟩

private def extBound : TState :=
  after init ⟨3, Family.ext.manager, .core (.bind (.foreign Family.ext.manager) 1)⟩

private theorem extBoundReachable : Reachable extBound :=
  .request .initial (r := ⟨3, Family.ext.manager, .core (.bind (.foreign Family.ext.manager) 1)⟩) rfl

private def extStopped : TState := after extBound ⟨3, Family.ext.manager, .protocol .stop⟩

theorem extStopDeliveryBoundaryReachable :
    Reachable extStopped ∧ observe extStopped.world 3 Family.ext.manager (.toplevel 4) =
      .error "foreignToplevel.stopDeliveryTiming" :=
  ⟨.request extBoundReachable (r := ⟨3, Family.ext.manager, .protocol .stop⟩) rfl, rfl⟩

private def extIntroduced : TState := heard extBound 3 Family.ext.manager (.toplevel 4)

private theorem extIntroducedReachable : Reachable extIntroduced :=
  .event extBoundReachable (id := 3) (iface := Family.ext.manager) (event := .toplevel 4) rfl

theorem extIdentifierCanPublishWithoutUnsetStrings :
    ∃ s : TState, Reachable s ∧ (s.world.data.handles 4).bind (·.published) =
      some ({identifier := some "window"} : Properties) := by
  let identified := heard extIntroduced 4 Family.ext.handle (.identifier "window")
  have known : Reachable identified :=
    .event extIntroducedReachable (id := 4) (iface := Family.ext.handle)
      (event := .identifier "window") rfl
  exact ⟨heard identified 4 Family.ext.handle .done,
    .event known (id := 4) (iface := Family.ext.handle) (event := .done) rfl, rfl⟩

#print axioms rectangleSetClearExclusive
#print axioms rectangleSetGapExclusive
#print axioms rectangleClearGapExclusive
#print axioms stopClausesExclusive
#print axioms introducedHandleRegistered
#print axioms introducedHandleLives
#print axioms stagedTitlePreservesPublished
#print axioms stagedAppIdPreservesPublished
#print axioms donePublishesEntireBatch
#print axioms extAfterFinishCannotIntroduce
#print axioms finishDoesNotRemoveHandles
#print axioms closeLeavesHandleLive
#print axioms closeSetsInert
#print axioms outputLeaveHasPriorEnter
#print axioms retiredHandlePayloadGone
#print axioms foreignReceiverFrame
#print axioms wlrHandleCanArriveAfterStop
#print axioms closedRectanglePrecedenceReachable
#print axioms closedDoneRefuted
#print axioms wlrInitialDoneNeedsState
#print axioms extStopDeliveryBoundaryReachable
#print axioms extIdentifierCanPublishWithoutUnsetStrings

end Wayland.ForeignToplevel
