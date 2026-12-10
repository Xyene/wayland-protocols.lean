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

theorem parentForest (_ : Reachable s) (surface : Id) :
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

#print axioms parentForest
#print axioms permanentRole
#print axioms retiredRoleRejectsRequests
#print axioms syncCommitQueuesContent
#print axioms syncCommitPreservesAppliedLayout
#print axioms localSyncIsEffective

end Wayland.Subsurface
