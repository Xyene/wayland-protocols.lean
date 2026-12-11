import Wayland.Proto.FractionalScaleReplay

namespace Wayland.FractionalScale

inductive Reachable : State Data → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | preferred : Reachable s → observePreferred ⟨s.world, object, numerator⟩ = some after →
      Reachable {s with world := after}

theorem uniqueAssociations (s : State Data) :
    (s.world.data.associations.map Prod.fst).Nodup ∧
    (s.world.data.associations.map Prod.snd).Nodup :=
  ⟨s.world.data.distinctObjects, s.world.data.distinctSurfaces⟩

theorem constructorPartition (c : Construction) :
    (duplicateScale.Enabled c ∧ ¬ createScale.Enabled c) ∨
    (createScale.Enabled c ∧ ¬ duplicateScale.Enabled c) := by
  cases h : c.world.data.hasSurface c.surface <;>
    simp [duplicateScale, createScale, Clause.Enabled, Guard.ofBool, h]

theorem managerDestroyFramesScales (s : State Data) (manager : Id) :
    ∃ next, rules s manager (.foreign managerInterface) (.core .destroy) =
      some (.accept next [] none [destroyManager.id]) ∧ next.data = s.world.data :=
  ⟨s.world.kill manager, rfl, rfl⟩

theorem preferredEventFrames (accepted : observePreferred c = some next) :
    next.live = c.world.live ∧ next.dead = c.world.dead ∧
    next.data.associations = c.world.data.associations ∧
    next.data.preferredNumerator c.object = some c.numerator ∧
    ∀ other, other ≠ c.object →
      next.data.preferredNumerator other = c.world.data.preferredNumerator other := by
  unfold observePreferred at accepted
  split at accepted
  · cases accepted
    refine ⟨rfl, rfl, rfl, ?_, ?_⟩
    · simp [preferredScale, World.withData]
    · intro other different
      simp [preferredScale, World.withData, different]
  · contradiction

theorem preferredEventRatio (accepted : observePreferred c = some next) :
    next.data.preferredRatio c.object = some (c.numerator, 120) := by
  simp [Data.preferredRatio, scaleDenominator, (preferredEventFrames accepted).2.2.2.1]

theorem preferredEventRequiresLiveObject (accepted : observePreferred c = some next) :
    c.world.liveRecipient ⟨c.object, scaleInterface, "preferred_scale", []⟩ = true := by
  unfold observePreferred at accepted
  split at accepted
  · rename_i good
    exact (Bool.and_eq_true_iff.mp good).1
  · contradiction

theorem retiredObjectCannotObserve (retired : c.world.dead.contains c.object = true) :
    observePreferred c = none := by
  have closed : c.world.liveRecipient ⟨c.object, scaleInterface, "preferred_scale", []⟩ = false := by
    simp only [World.liveRecipient, retired, Bool.not_true, Bool.false_and]
  simp [observePreferred, preferredScale, Clause.test, Guard.ofBool, closed]

theorem privateRulesFrame {id : Id} (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

private def runRequests (state : State Data) : List (Request Op) → Option (State Data)
  | [] => some state
  | req :: rest => match Wayland.step rules state req with
    | .ok next _ => runRequests next rest
    | _ => none

private theorem runRequestsReachable (start : Reachable state)
    (success : runRequests state requests = some next) : Reachable next := by
  induction requests generalizing state next with
  | nil =>
    have same : state = next := Option.some.inj success
    simpa [← same] using start
  | cons req tail ih =>
    simp only [runRequests] at success
    split at success
    · rename_i result events step
      exact ih (.request start step) success
    all_goals contradiction

private def bindManager (id : Id) : Request Op :=
  ⟨id, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩

private def initialRequests : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨3, "wl_compositor", .core (.createSurface 4)⟩,
   bindManager 5, bindManager 6,
   ⟨5, managerInterface, .protocol (.get 7 4)⟩]

private def associated : State Data :=
  (runRequests (Wayland.initial {}) initialRequests).getD (Wayland.initial {})

private theorem associatedReachable : Reachable associated :=
  runRequestsReachable .initial (requests := initialRequests) rfl

theorem duplicateAcrossManagers :
    Reachable associated ∧
    Wayland.step rules associated ⟨6, managerInterface, .protocol (.get 8 4)⟩ =
      .protocolError ⟨6, managerInterface, 0⟩ :=
  ⟨associatedReachable, rfl⟩

private def managerAndSurfaceTeardown : List (Request Op) :=
  [⟨5, managerInterface, .core .destroy⟩, ⟨4, "wl_surface", .core .destroy⟩]

private def orphan : State Data :=
  (runRequests associated managerAndSurfaceTeardown).getD (Wayland.initial {})

theorem orphanCanBeDestroyed :
    Reachable orphan ∧ orphan.world.data.surfaceOf 7 = some 4 ∧
    orphan.world.get 4 = none ∧
    ∃ after, Wayland.step rules orphan ⟨7, scaleInterface, .core .destroy⟩ = .ok after [] ∧
      after.world.data.surfaceOf 7 = none ∧ after.world.dead.contains 7 = true :=
  ⟨runRequestsReachable associatedReachable (requests := managerAndSurfaceTeardown) rfl,
    rfl, rfl, _, rfl, rfl, rfl⟩

theorem recreateAfterChildDestroy :
    ∃ after, runRequests associated
      [⟨7, scaleInterface, .core .destroy⟩, ⟨6, managerInterface, .protocol (.get 8 4)⟩] = some after ∧
      Reachable after ∧ after.world.data.surfaceOf 8 = some 4 :=
  ⟨_, rfl, runRequestsReachable associatedReachable (requests :=
    [⟨7, scaleInterface, .core .destroy⟩, ⟨6, managerInterface, .protocol (.get 8 4)⟩]) rfl, rfl⟩

#print axioms uniqueAssociations
#print axioms constructorPartition
#print axioms managerDestroyFramesScales
#print axioms preferredEventFrames
#print axioms preferredEventRatio
#print axioms preferredEventRequiresLiveObject
#print axioms retiredObjectCannotObserve
#print axioms privateRulesFrame
#print axioms duplicateAcrossManagers
#print axioms orphanCanBeDestroyed
#print axioms recreateAfterChildDestroy

end Wayland.FractionalScale
