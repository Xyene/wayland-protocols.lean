import Wayland.Proto.Subsurface

namespace Wayland.Subsurface

inductive ParentPath (links : List Link) : Id → Id → Prop
  | edge (l : Link) (member : l ∈ links) : ParentPath links l.surface l.parent
  | trans : ParentPath links a b → ParentPath links b c → ParentPath links a c

inductive Reachable : State Data → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | rootCommit : Reachable s → Reachable {s with world := afterRootCommit s.world surface}
  | parentDestroy : Reachable s → Reachable {s with world := afterParentDestroy s.world surface}

private theorem pathRank (g : Topology) (path : ParentPath g.links child parent) :
    g.rank parent < g.rank child := by
  induction path with
  | edge link member => exact g.decreasing link member
  | trans _ _ ab bc => exact Nat.lt_trans bc ab

theorem parentForest (s : State Data) (surface : Id) :
    ¬ ParentPath s.world.data.topology.links surface surface := by
  intro path
  exact Nat.lt_irrefl _ (pathRank s.world.data.topology path)

theorem permanentRole (h : Wayland.step rules s r = .ok next events)
    (old : s.roles surface = some role) : next.roles surface = some role :=
  stepKeepsRole h old

theorem retiredRoleRejectsRequests (_ : Reachable s)
    (dead : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead dead

private theorem refreshPreservesData (world : World Data) :
    (refresh world).data = world.data := by
  unfold refresh
  suffices h : ∀ (ls : List Link) (w : World Data),
      (ls.foldl (fun acc edge =>
        match acc.surface edge.surface with
        | none => acc
        | some wl => acc.put edge.surface (.surface {wl with mapped := visible world edge.surface}))
        w).data = w.data by
    exact h _ _
  intro ls
  induction ls with
  | nil => intro w; rfl
  | cons edge rest ih =>
    intro w
    simp only [List.foldl_cons, ih]
    split <;> rfl

theorem syncCommitQueuesContent (w : World Data) (surface : Id) (attach : Option Bool)
    (mode : synchronized w.data surface = true) :
    (enqueue w surface attach).data.queue.length = w.data.queue.length + 1 := by
  simp [enqueue, mode, refreshPreservesData, World.withData]

theorem syncCommitPreservesAppliedLayout (w : World Data) (surface : Id) (attach : Option Bool)
    (mode : synchronized w.data surface = true) :
    (enqueue w surface attach).data.applied = w.data.applied := by
  simp [enqueue, mode, refreshPreservesData, World.withData]

theorem localSyncIsEffective (d : Data) (edge : Link)
    (found : linkFrom d.topology.links edge.surface = some edge)
    (mode : (!d.desynchronized.contains edge.resource) = true) :
    synchronized d edge.surface = true := by
  unfold synchronized
  cases shape : d.topology.links with
  | nil =>
    simp [linkFrom, shape] at found
  | cons first rest =>
    -- There is at least one edge, so the first hop observes the local mode.
    simp only [shape, List.length_cons, synchronized.go]
    rw [← shape, found]
    change ((!d.desynchronized.contains edge.resource) || _) = true
    rw [mode]
    rfl

theorem childFaultsCompatible (c : Construction) :
    childRoleClause.effect c = liveChildRoleClause.effect c := rfl

private def runRequests (state : State Data) : List (Request Op) → Option (State Data)
  | [] => some state
  | req :: rest => match Wayland.step rules state req with
    | .ok next _ => runRequests next rest
    | _ => none

private theorem runRequestsReachable (start : Reachable state)
    (success : runRequests state requests = some next) : Reachable next := by
  induction requests generalizing state next with
  | nil =>
    simp [runRequests] at success
    simpa [← success] using start
  | cons req tail ih =>
    simp only [runRequests] at success
    split at success
    · rename_i result events step
      exact ih (.request start step) success
    all_goals contradiction

private def prefixRequests : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
    ⟨4, "wl_subcompositor", .core (.bind (.foreign "wl_subcompositor") 1)⟩,
    ⟨3, "wl_compositor", .core (.createSurface 5)⟩,
    ⟨3, "wl_compositor", .core (.createSurface 6)⟩]

private def subsurfaceCtor : Request Op :=
  ⟨4, "wl_subcompositor", .protocol (.getSubsurface 7 6 5)⟩

private def initialState : State Data := Wayland.initial {}

private def duplicateChild : State Data :=
  (runRequests initialState (prefixRequests ++ [subsurfaceCtor])).getD initialState

private def foreignChildRequests : List (Request Op) :=
  prefixRequests ++
    [⟨8, "zwlr_layer_shell_v1", .core (.bind (.foreign "zwlr_layer_shell_v1") 1)⟩,
      ⟨8, "zwlr_layer_shell_v1", .core (.foreignRole 6 (some 9) "zwlr_layer_surface_v1")⟩]

private def foreignChild : State Data :=
  (runRequests initialState foreignChildRequests).getD initialState

theorem liveChildAndParentOverlap :
    ∃ c : Construction, Reachable c.state ∧ c.state.world.fresh c.edge.resource = true ∧
      liveChildRoleClause.Enabled c ∧ parentClause.Enabled c ∧
      liveChildRoleClause.effect c ≠ parentClause.effect c := by
  refine ⟨⟨duplicateChild, 4, ⟨10, 6, 6⟩⟩, ?_, rfl, rfl, rfl, ?_⟩
  · exact runRequestsReachable .initial (requests := prefixRequests ++ [subsurfaceCtor]) rfl
  · intro h
    have code := congrArg Fault.code h
    contradiction

theorem roleAndParentOverlap :
    ∃ c : Construction, Reachable c.state ∧ c.state.world.fresh c.edge.resource = true ∧
      childRoleClause.Enabled c ∧ parentClause.Enabled c ∧
      childRoleClause.effect c ≠ parentClause.effect c := by
  refine ⟨⟨foreignChild, 4, ⟨10, 6, 6⟩⟩, ?_, rfl, rfl, rfl, ?_⟩
  · exact runRequestsReachable .initial (requests := foreignChildRequests) rfl
  · intro h
    have code := congrArg Fault.code h
    contradiction

private def commit (surface : Id) : Request Op := ⟨surface, "wl_surface", .core .commit⟩

private def nested : State Data :=
  let requests := prefixRequests ++ [subsurfaceCtor,
    ⟨3, "wl_compositor", .core (.createSurface 10)⟩,
    ⟨4, "wl_subcompositor", .protocol (.getSubsurface 11 10 6)⟩,
    ⟨11, "wl_subsurface", .protocol (.setSync false)⟩,
    ⟨10, "wl_surface", .core (.attach true 0 0)⟩, commit 10, commit 6]
  (runRequests initialState requests).getD initialState

-- A locally desynchronized grandchild inherits its parent's effective
-- synchronization. The root commit activates both queued updates.
theorem nestedUpdateActivation :
    synchronized nested.world.data 10 = true ∧
      nested.world.data.queue.length = 2 ∧
      (nested.world.surface 10).any (·.buffer) = false ∧
      (afterRootCommit nested.world 5).data.queue.isEmpty = true ∧
      ((afterRootCommit nested.world 5).surface 10).any (·.buffer) = true :=
  ⟨rfl, rfl, rfl, rfl, rfl⟩

private def moved : State Data :=
  let requests := prefixRequests ++ [subsurfaceCtor,
    ⟨7, "wl_subsurface", .protocol (.setPosition (-4) 12)⟩, commit 6]
  (runRequests initialState requests).getD initialState

theorem positionAppliesWithParent :
    ((moved.world.data.applied.lookup 5).bind (·.positions.lookup 7)) = none ∧
      (((afterRootCommit moved.world 5).data.applied.lookup 5).bind (·.positions.lookup 7)) =
        some (-4, 12) :=
  ⟨rfl, rfl⟩

private def pendingAttachment : State Data :=
  let w := duplicateChild.world
  match w.surface 6 with
  | some wl =>
    {duplicateChild with world := w.put 6 (.surface
      {wl with pendingBuffer := some true, pendingBufferId := some 12})}
  | none => duplicateChild

private def committedAttachment : State Data :=
  (runRequests pendingAttachment [commit 6]).getD pendingAttachment

theorem attachmentIdentityAppliesWithParent :
    ((committedAttachment.world.surface 6).bind (·.pendingBufferId)) = none ∧
      ((committedAttachment.world.surface 6).bind (·.bufferId)) = none ∧
      (((afterRootCommit committedAttachment.world 5).surface 6).bind (·.bufferId)) = some 12 :=
  ⟨rfl, rfl, rfl⟩

private def setAlpha (s : State Data) (value : Nat) : State Data :=
  match s.world.surface 6 with
  | none => s
  | some surface => {s with world := s.world.put 6 (.surface (surface.setPendingProperty (.alphaMultiplier value)))}

private def cachedProperties : State Data :=
  let pending := setAlpha duplicateChild 4
  let queued := (runRequests pending [commit 6]).getD pending
  setAlpha queued 5

theorem propertiesApplyWithParent :
    (cachedProperties.world.surface 6).bind (·.property .alphaMultiplier) = none ∧
      ((afterRootCommit cachedProperties.world 5).surface 6).bind (·.property .alphaMultiplier) =
        some (.alphaMultiplier 4) ∧
      ((afterRootCommit cachedProperties.world 5).surface 6).map (·.pendingProperties) =
        some [.alphaMultiplier 5] :=
  ⟨rfl, rfl, rfl⟩

#print axioms propertiesApplyWithParent

private def oldChild : State Data :=
  let bind : Request Op := ⟨3, "wl_compositor", .core (.bind (.compositor 4) 4)⟩
  let requests := bind :: (prefixRequests.drop 1 ++ [subsurfaceCtor])
  (runRequests initialState requests).getD initialState

theorem oldChildRejectsOffset :
    Wayland.step rules oldChild ⟨6, "wl_surface", .protocol .offset⟩ =
      .protocolError ⟨1, "wl_display", 1⟩ := rfl

#print axioms attachmentIdentityAppliesWithParent
#print axioms oldChildRejectsOffset
#print axioms childFaultsCompatible
#print axioms liveChildAndParentOverlap
#print axioms roleAndParentOverlap
#print axioms nestedUpdateActivation
#print axioms positionAppliesWithParent
#print axioms parentForest
#print axioms permanentRole
#print axioms retiredRoleRejectsRequests
#print axioms syncCommitQueuesContent
#print axioms syncCommitPreservesAppliedLayout
#print axioms localSyncIsEffective

end Wayland.Subsurface
