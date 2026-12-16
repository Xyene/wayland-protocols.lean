import Wayland.Proto.XdgShell

namespace Wayland.XdgShell

variable {id : Id}

-- Only determinate successful requests advance the model. A gap is not an
-- accepted request, nor a claim that the real protocol forbids the sequence.
inductive Reachable : XState → Prop where
  | initial : Reachable initial
  | request : Reachable s → step s r = .ok next events → Reachable next
  | event : Reachable s → Reachable (observe s ev)

theorem selfParentRejectedOnMappedBranch (w : XWorld) (id : Id) :
    invalidToplevelParent.test (w, id, id) = true := by
  simp [invalidToplevelParent, Clause.test, Guard.ofBool, onParentPath]

theorem spliceDropsDepartingToplevel (parents : List (Id × Id)) (id : Id)
    (noSelf : parents.lookup id ≠ some id) (h : (child, parent) ∈ spliceToplevelParent parents id) :
    child ≠ id ∧ parent ≠ id := by
  obtain ⟨⟨c, p⟩, _, fromEdge⟩ := List.mem_filterMap.mp h
  simp only at fromEdge
  by_cases hc : c = id
  · simp [hc] at fromEdge
  · by_cases hp : p = id
    · cases next : parents.lookup id with
      | none => simp [hc, hp, next] at fromEdge
      | some nextId =>
        simp [hc, hp, next] at fromEdge
        obtain ⟨rfl, rfl⟩ := fromEdge
        exact ⟨hc, fun eq => noSelf (eq ▸ next)⟩
    · simp [hc, hp] at fromEdge
      obtain ⟨rfl, rfl⟩ := fromEdge
      exact ⟨hc, hp⟩

theorem clearingParentRemovesEdge (w : XWorld) (id : Id) :
    (setToplevelParent w id none).data.topParents.lookup id = none := by
  change (w.data.topParents.filter (·.1 != id)).lookup id = none
  generalize w.data.topParents = edges
  induction edges with
  | nil => rfl
  | cons head tail ih =>
    obtain ⟨child, parent⟩ := head
    by_cases eq : child = id
    · simp [eq, ih]
    · have notSame : (id == child) = false := beq_eq_false_iff_ne.mpr (Ne.symm eq)
      simp [List.lookup, eq, notSame, ih]

theorem parentConfigureStoresHint (w : XWorld) (id : Id) (p : Positioner)
    (serial : Serial) (h : positionerParentConfigure.effect (w, id, p, serial) = .accept next es g cs) :
    resource next id = some (.pos {p with parentConfigure := some serial}) ∧ es = [] := by
  cases h
  simp [positionerParentConfigure, resource, putResource]

#print axioms selfParentRejectedOnMappedBranch
#print axioms spliceDropsDepartingToplevel
#print axioms clearingParentRemovesEdge
#print axioms parentConfigureStoresHint

theorem modeReplyEndsAtBase (w : XWorld) (role baseId : Id) (mode : WindowMode) :
    ∃ event, (modeReply mode).effect (w, role, baseId, true) = .accept w [event] ∧
      event.messages = [⟨role, "xdg_toplevel", "configure", []⟩,
        ⟨baseId, "xdg_surface", "configure", []⟩] ∧ event.coalesce = none := by
  cases mode <;> exact ⟨_, rfl, rfl, rfl⟩

theorem modeSetupHasNoExtraReply (w : XWorld) (role baseId : Id) (mode : WindowMode) :
    (modeReply mode).effect (w, role, baseId, false) = .accept w := by
  cases mode <;> rfl

theorem acceptedMenuActionHasSeatPress (s : XState) (seat : Id) (serial : Serial)
    (h : menuInput.test (s, seat, serial) = true) :
    ∃ press ∈ s.input.presses, press.seat = seat ∧ press.serial = serial := by
  change s.input.sawPress seat serial = true at h
  obtain ⟨press, hm, hfields⟩ := List.any_eq_true.mp h
  exact ⟨press, hm, (beq_iff_eq.mp (Bool.and_eq_true_iff.mp hfields).1),
    (beq_iff_eq.mp (Bool.and_eq_true_iff.mp hfields).2)⟩

theorem capabilityAnnotationLeavesResources (w : XWorld) (role : Id) (empty : Bool) :
    (observeWorld w (.capabilities role empty)).data.topCapabilities.lookup role = some empty ∧
    (observeWorld w (.capabilities role empty)).data.resources = w.data.resources ∧
    (observeWorld w (.capabilities role empty)).live = w.live := by
  simp [observeWorld, World.withData]

#print axioms modeReplyEndsAtBase
#print axioms modeSetupHasNoExtraReply
#print axioms acceptedMenuActionHasSeatPress
#print axioms capabilityAnnotationLeavesResources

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

def parentOf (s : XState) (id : Id) : Option Node := do
  let .popup p ← resource s.world id | none
  p.node.parent

def liveNode (s : XState) (id : Id) : Option Node :=
  match resource s.world id with
  | some (.top _) => some (.top id)
  | some (.popup p) => some p.node
  | _ => none

-- Edges in the connection's object table, indexed by parent and child ID.
def LiveEdge (s : XState) (parent child : Id) : Prop :=
  ∃ p c, liveNode s parent = some p ∧ liveNode s child = some c ∧ Edge p c

inductive LiveAncestor (s : XState) : Id → Id → Prop where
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

theorem popupForest (live : resource s.world id = some (.popup p)) :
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

theorem seatGrabChain (s : XState) (seat : Id) :
    let stack := (s.world.data.stacks seat).nodes
    Chain stack ∧ stack.Nodup ∧
    ∀ head, stack.head? = some head → ∀ n ∈ stack, ¬ Edge head n := by
  dsimp
  let stack := s.world.data.stacks seat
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

inductive Advances : XState → XState → Prop where
  | same : Advances s s
  | request : Advances a s → step s r = .ok next events → Advances a next
  | event : Advances a s → Advances a (observe s ev)

theorem rolePermanent (_ : Reachable a) (h : Advances a b)
    (assigned : a.roles id = some role) : b.roles id = some role := by
  induction h with
  | same => exact assigned
  | request _ stepOk ih => exact stepKeepsRole stepOk ih
  | event _ ih => exact ih

theorem destroyedNeverOK (_ : Reachable s) (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events :=
  stepRejectsDead dead

#print axioms popupForest
#print axioms seatGrabChain
#print axioms rolePermanent
#print axioms destroyedNeverOK

end Wayland.XdgShell
