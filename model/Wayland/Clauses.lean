namespace Wayland

structure XmlAnchor where
  path : String
  interface : String
  element : String
  quote : String
  deriving Repr, BEq

inductive Phase where
  | receiver | arguments | state | effect
  deriving Repr, BEq, DecidableEq

structure Guard (Context : Type) where
  holds : Context → Prop
  test : Context → Bool
  reflects : ∀ c, test c = true ↔ holds c

def Guard.ofBool (test : Context → Bool) : Guard Context :=
  ⟨fun c => test c = true, test, fun _ => Iff.rfl⟩

def Guard.ofDecidable (holds : Context → Prop) [∀ c, Decidable (holds c)] :
    Guard Context :=
  ⟨holds, fun c => decide (holds c), fun _ => Iff.of_eq decide_eq_true_eq⟩

structure Clause (Context Effect : Type) where
  id : String
  xml : XmlAnchor
  phase : Phase
  guard : Guard Context
  effect : Context → Effect

def Clause.Enabled (clause : Clause Context Effect) (context : Context) : Prop :=
  clause.guard.holds context

def Clause.test (clause : Clause Context Effect) (context : Context) : Bool :=
  clause.guard.test context

theorem Clause.test_reflects (clause : Clause Context Effect) (context : Context) :
    clause.test context = true ↔ clause.Enabled context :=
  clause.guard.reflects context

structure Precedence where
  first : String
  second : String
  xml : XmlAnchor
  deriving Repr

-- Callers supply the semantic phase after dispatch and argument validation.
-- Suppression applies only when both clauses are enabled in that phase.
def Clause.active (clauses : List (Clause Context Effect)) (phase : Phase)
    (edges : List Precedence) (context : Context) : List (Clause Context Effect) :=
  let enabled := clauses.filter (fun clause => clause.phase == phase && clause.test context)
  enabled.filter fun clause =>
    !edges.any fun edge => edge.second == clause.id && enabled.any (·.id == edge.first)

def Clause.effects (clauses : List (Clause Context Effect)) (phase : Phase)
    (context : Context) (edges : List Precedence := []) : List Effect :=
  (Clause.active clauses phase edges context).map (·.effect context)

theorem Clause.mem_active_enabled {clauses : List (Clause Context Effect)}
    {phase : Phase} (h : c ∈ Clause.active clauses phase edges context) : c.Enabled context := by
  unfold Clause.active at h
  have enabled := List.mem_filter.mp (List.mem_filter.mp h).1
  exact (c.test_reflects context).mp (Bool.and_eq_true_iff.mp enabled.2).2

#print axioms Clause.test_reflects
#print axioms Clause.mem_active_enabled

end Wayland
