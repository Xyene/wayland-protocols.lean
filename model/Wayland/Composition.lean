import Wayland.Replay

namespace Wayland.Composition

open Replay

def left (s : State (α × β)) : State α := s.withData s.world.data.1
def right (s : State (α × β)) : State β := s.withData s.world.data.2

-- A private request obtains its entire primary decision from its owner.
theorem leftRule_frame (a : Protocol α op) (b : Protocol β op') {id : Id}
    (h : a.rules (left s) id obj (.protocol action) = some (.accept w events role clauses)) :
    (a.product b).rules s id obj (.protocol (.inl action)) =
        some (.accept (w.withData (w.data, s.world.data.2)) events role clauses) := by
  unfold left at h
  simp [Protocol.product, h, Decision.withData]

theorem rightRule_frame (a : Protocol α op) (b : Protocol β op') {id : Id}
    (h : b.rules (right s) id obj (.protocol action) = some (.accept w events role clauses)) :
    (a.product b).rules s id obj (.protocol (.inr action)) =
        some (.accept (w.withData (s.world.data.1, w.data)) events role clauses) := by
  unfold right at h
  simp [Protocol.product, h, Decision.withData]

-- A core request uses the same projections, after establishing sole ownership.
theorem leftCore_frame (a : Protocol α op) (b : Protocol β op') {id : Id}
    (h : a.rules (left s) id obj (.core action) = some (.accept w events role clauses))
    (other : b.rules (right s) id obj (.core action) = none) :
    (a.product b).rules s id obj (.core action) =
        some (.accept (w.withData (w.data, s.world.data.2)) events role clauses) := by
  unfold left at h
  unfold right at other
  simp [Protocol.product, h, other, Decision.withData]

theorem rightCore_frame (a : Protocol α op) (b : Protocol β op') {id : Id}
    (other : a.rules (left s) id obj (.core action) = none)
    (h : b.rules (right s) id obj (.core action) = some (.accept w events role clauses)) :
    (a.product b).rules s id obj (.core action) =
        some (.accept (w.withData (s.world.data.1, w.data)) events role clauses) := by
  unfold right at h
  unfold left at other
  simp [Protocol.product, h, other, Decision.withData]

def CoreRely (s t : State α) : Prop :=
  t.world.data = s.world.data ∧ ∀ id role, s.roles id = some role → t.roles id = some role

theorem resolveLeft_project {d : Decision α}
    (h : resolve s (d.withData (fun data => (data, s.world.data.2))) = .ok next events) :
    resolve (left s) d = .ok (left next) events ∧ CoreRely (right s) (right next) := by
  cases d <;> simp [resolve, Decision.withData] at h
  obtain ⟨rfl, rfl⟩ := h
  exact ⟨rfl, rfl, fun id role old => by
    change s.roles id = some role at old
    simp [right, State.withData, remember, old]⟩

theorem resolveRight_project {d : Decision β}
    (h : resolve s (d.withData (fun data => (s.world.data.1, data))) = .ok next events) :
    CoreRely (left s) (left next) ∧ resolve (right s) d = .ok (right next) events := by
  cases d <;> simp [resolve, Decision.withData] at h
  obtain ⟨rfl, rfl⟩ := h
  exact ⟨⟨rfl, fun id role old => by
    change s.roles id = some role at old
    simp [left, State.withData, remember, old]⟩, rfl⟩

theorem observeLeft_frame (a : Protocol α op) (b : Protocol β op') (w : World (α × β)) :
    ((a.product b).observe w message).data.1 = (a.observe (w.withData w.data.1) message).data := rfl

theorem observeRight_project (a : Protocol α op) (b : Protocol β op') (w : World (α × β)) :
    let first := a.observe (w.withData w.data.1) message
    ((a.product b).observe w message).withData ((a.product b).observe w message).data.2 =
      b.observe (first.withData w.data.2) message := by
  dsimp [Protocol.product]
  generalize b.observe ((a.observe (w.withData w.data.1) message).withData w.data.2) message = second
  cases second
  rfl

inductive Reachable (step : S → S → Prop) (init : S) : S → Prop where
  | initial : Reachable step init init
  | advance : Reachable step init s → step s t → Reachable step init t

-- A local reachability proof may include shared transitions admitted by a
-- rely relation. Equality is a stutter.
theorem projectReachable (project : S → T) {globalStep : S → S → Prop}
    {localStep rely : T → T → Prop}
    (preserves : ∀ s t, Reachable globalStep init s → globalStep s t →
      localStep (project s) (project t) ∨ rely (project s) (project t) ∨ project s = project t)
    (h : Reachable globalStep init last) :
    Reachable (fun s t => localStep s t ∨ rely s t) (project init) (project last) := by
  induction h with
  | initial => exact .initial
  | advance reachable step ih =>
    rcases preserves _ _ reachable step with own | shared | stutter
    · exact .advance ih (.inl own)
    · exact .advance ih (.inr shared)
    · rw [← stutter]
      exact ih

theorem liftInvariant (project : S → T) {globalStep : S → S → Prop}
    {localStep rely : T → T → Prop} {invariant : T → Prop}
    (preserves : ∀ s t, Reachable globalStep init s → globalStep s t →
      localStep (project s) (project t) ∨ rely (project s) (project t) ∨ project s = project t)
    (localInvariant : ∀ t,
      Reachable (fun s t => localStep s t ∨ rely s t) (project init) t → invariant t)
    (h : Reachable globalStep init last) : invariant (project last) :=
  localInvariant _ (projectReachable project preserves h)

#print axioms leftRule_frame
#print axioms rightRule_frame
#print axioms leftCore_frame
#print axioms rightCore_frame
#print axioms resolveLeft_project
#print axioms resolveRight_project
#print axioms observeLeft_frame
#print axioms observeRight_project
#print axioms projectReachable
#print axioms liftInvariant

end Wayland.Composition
