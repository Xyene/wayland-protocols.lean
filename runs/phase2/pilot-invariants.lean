import Wayland.Model

namespace Wayland

variable {id : Id}

-- Only determinate successful requests advance the model. A gap is not an
-- accepted request, nor a claim that the real protocol forbids the sequence.
inductive Reachable : State → Prop where
  | initial : Reachable Wayland.initial
  | request : Reachable s → step s r = .ok next events → Reachable next
  | event : Reachable s → Reachable (observe s ev)

abbrev Edge (parent child : Node) := ParentEdge child parent

inductive Ancestor : Node → Node → Prop where
  | one : Edge p c → Ancestor p c
  | more : Ancestor a p → Edge p c → Ancestor a c

private theorem depth_lt (h : Edge p c) : p.depth < c.depth := by
  cases c with
  | top _ => simp [Edge, ParentEdge, Node.parent] at h
  | root _ => simp [Edge, ParentEdge, Node.parent] at h
  | child i up =>
    have h' : up = p := by simpa [Edge, ParentEdge, Node.parent] using h
    subst up
    exact Nat.lt_succ_self _

private theorem ancestor_depth (h : Ancestor a c) : a.depth < c.depth := by
  induction h with
  | one edge => exact depth_lt edge
  | more _ edge ih => exact Nat.lt_trans ih (depth_lt edge)

def parentOf (s : State) (id : Id) : Option Node := do
  let .popup p ← s.world.get id | none
  p.node.parent

def liveNode (s : State) (id : Id) : Option Node :=
  match s.world.get id with
  | some (.top _) => some (.top id)
  | some (.popup p) => some p.node
  | _ => none

-- Edges in the connection's object table, indexed by parent and child ID.
def LiveEdge (s : State) (parent child : Id) : Prop :=
  ∃ p c, liveNode s parent = some p ∧ liveNode s child = some c ∧ Edge p c

inductive LiveAncestor (s : State) : Id → Id → Prop where
  | one : LiveEdge s p c → LiveAncestor s p c
  | more : LiveAncestor s a p → LiveEdge s p c → LiveAncestor s a c

private theorem liveAncestor_depth (h : LiveAncestor s a c) :
    ((liveNode s a).map Node.depth).getD 0 < ((liveNode s c).map Node.depth).getD 0 := by
  induction h with
  | one edge =>
    obtain ⟨_, _, hp, hc, edge⟩ := edge
    simpa [hp, hc] using depth_lt edge
  | more _ edge ih =>
    apply Nat.lt_trans ih
    obtain ⟨_, _, hp, hc, edge⟩ := edge
    simpa [hp, hc] using depth_lt edge

-- The root reached by iterating parent edges is a toplevel or a popup
-- with no XDG parent. There is no arbitrary third kind of root.
private theorem hasRoot (n : Node) :
    ∃ root, (n = root ∨ Ancestor root n) ∧
      (∃ i, root = .top i ∨ root = .root i) := by
  induction n with
  | top i => exact ⟨.top i, .inl rfl, i, .inl rfl⟩
  | root i => exact ⟨.root i, .inl rfl, i, .inr rfl⟩
  | child i up ih =>
    obtain ⟨root, same | below, kind⟩ := ih
    · subst root
      exact ⟨up, .inr (.one rfl), kind⟩
    · exact ⟨root, .inr (.more below rfl), kind⟩

theorem popupForest (_ : Reachable s) (live : s.world.get id = some (.popup p)) :
    parentOf s id = p.node.parent ∧ ¬ LiveAncestor s id id ∧ ¬ Ancestor p.node p.node ∧
    ∃ root, (p.node = root ∨ Ancestor root p.node) ∧
      (∃ i, root = .top i ∨ root = .root i) := by
  refine ⟨?_, fun h => Nat.lt_irrefl _ (liveAncestor_depth h),
    fun h => Nat.lt_irrefl _ (ancestor_depth h), hasRoot p.node⟩
  simp [parentOf, live]

private theorem chain_smaller (head : Node) (rest : List Node)
    (chain : Chain (head :: rest)) : ∀ n ∈ rest, n.depth < head.depth := by
  induction rest generalizing head with
  | nil => simp
  | cons first tail ih =>
    intro n hn
    have h₁ := depth_lt chain.1
    rcases List.mem_cons.mp hn with rfl | inTail
    · exact h₁
    · exact Nat.lt_trans (ih first chain.2 n inTail) h₁

private theorem chain_nodup (l : List Node) (chain : Chain l) : l.Nodup := by
  induction l with
  | nil => simp
  | cons head rest ih =>
    refine List.nodup_cons.mpr ⟨fun h => Nat.lt_irrefl _ (chain_smaller head rest chain head h), ?_⟩
    apply ih
    cases rest with
    | nil => trivial
    | cons _ _ => exact chain.2

theorem seatGrabChain (_ : Reachable s) (seat : Id) :
    let stack := (s.world.stacks seat).nodes
    Chain stack ∧ stack.Nodup ∧
    ∀ head, stack.head? = some head → ∀ n ∈ stack, ¬ Edge head n := by
  dsimp
  let stack := s.world.stacks seat
  change Chain stack.nodes ∧ stack.nodes.Nodup ∧ _
  refine ⟨stack.chain, chain_nodup _ stack.chain, ?_⟩
  cases hs : stack.nodes with
  | nil => simp
  | cons first rest =>
    intro head h n hn edge
    have h' : first = head := by simpa [hs] using h
    subst first
    have nLess := depth_lt edge
    have chain := stack.chain
    rw [hs] at chain
    rcases List.mem_cons.mp hn with rfl | tail
    · exact Nat.lt_irrefl _ nLess
    · exact Nat.lt_asymm (chain_smaller head rest chain n tail) nLess

private theorem resolve_role (h : resolve s d = .ok next events)
    (old : s.roles id = some role) : next.roles id = some role := by
  cases d <;> simp [resolve] at h
  rcases h with ⟨rfl, _⟩
  simp [remember, old]

private theorem step_role (h : step s r = .ok next events)
    (old : s.roles id = some role) : next.roles id = some role := by
  unfold step at h
  split at h
  · exact resolve_role h old
  · split at h
    · split at h
      all_goals try (exact resolve_role h old)
      all_goals split at h <;> exact resolve_role h old
    · exact resolve_role h old

inductive Advances : State → State → Prop where
  | same : Advances s s
  | request : Advances a s → step s r = .ok next events → Advances a next
  | event : Advances a s → Advances a (observe s ev)

theorem rolePermanent (_ : Reachable a) (h : Advances a b)
    (assigned : a.roles id = some role) : b.roles id = some role := by
  induction h with
  | same => exact assigned
  | request _ stepOk ih => exact step_role stepOk ih
  | event _ ih =>
    unfold observe
    split <;> split <;> first | exact ih | split <;> exact ih

theorem destroyedNeverOK (_ : Reachable s) (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events := by
  intro next events eq
  unfold step at eq
  simp only [dead, ite_true] at eq
  cases eq

#print axioms popupForest
#print axioms seatGrabChain
#print axioms rolePermanent
#print axioms destroyedNeverOK

end Wayland
