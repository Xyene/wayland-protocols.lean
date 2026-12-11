import Std

namespace Wayland.Conformance

structure Expansion (Action State : Type) where
  edges : List (Action × State)
  problem : Option String := none

-- A step may be a segment with hidden transitions and one observed record.
-- Expansion carries the completeness boundary of the particular model.
structure Machine (State Action Observation : Type) where
  initial : State
  step : State → Action → State → Prop
  observes : Action → Observation → Prop
  expand : State → Observation → Expansion Action State
  sound : ∀ {s o a t}, (a, t) ∈ (expand s o).edges → step s a t ∧ observes a o
  complete : ∀ {s o a t}, (expand s o).problem = none → step s a t →
    observes a o → (a, t) ∈ (expand s o).edges

inductive SpecRun (m : Machine S A O) : S → List A → S → Prop where
  | empty : SpecRun m s [] s
  | step : m.step s a t → SpecRun m t as u → SpecRun m s (a :: as) u

inductive ObservedPrefix (m : Machine S A O) : List A → List O → Prop where
  | empty : ObservedPrefix m [] []
  | step : m.observes a o → ObservedPrefix m as os → ObservedPrefix m (a :: as) (o :: os)

def ExplainsPrefix (m : Machine S A O) (trace : List O) : Prop :=
  ∃ witness final, SpecRun m m.initial witness final ∧ ObservedPrefix m witness trace

inductive Verdict (Action : Type) where
  | consistent (witness : List Action)
  | divergence
  | inconclusive (reason : String)
  deriving Repr, BEq

private structure Path (State Action : Type) where
  state : State
  rev : List Action

private structure Frontier (State Action : Type) where
  paths : List (Path State Action)
  loss : Option String := none

private def extend (p : Path S A) (edge : A × S) : Path S A :=
  ⟨edge.2, edge.1 :: p.rev⟩

private def advance (m : Machine S A O) (o : O) : List (Path S A) → Frontier S A
  | [] => ⟨[], none⟩
  | p :: ps =>
    let here := m.expand p.state o
    let rest := advance m o ps
    ⟨here.edges.map (extend p) ++ rest.paths, here.problem.or rest.loss⟩

private def limit (cap : Nat) (f : Frontier S A) : Frontier S A :=
  if cap < f.paths.length then
    ⟨f.paths.take cap, f.loss.or (some "frontier width bound")⟩
  else f

private def advanceBounded (m : Machine S A O) (cap : Nat) (o : O)
    (frontier : Frontier S A) : Frontier S A :=
  let next := limit cap (advance m o frontier.paths)
  {next with loss := frontier.loss.or next.loss}

private def scan (m : Machine S A O) (cap : Nat) :
    List O → Frontier S A → Frontier S A
  | [], f => f
  | o :: os, f => scan m cap os (advanceBounded m cap o f)

private def finish (f : Frontier S A) : Verdict A :=
  match f.paths with
  | p :: _ => .consistent p.rev.reverse
  | [] => f.loss.elim .divergence .inconclusive

private def start (m : Machine S A O) (maxWidth : Nat) : Frontier S A :=
  limit maxWidth ⟨[⟨m.initial, []⟩], none⟩

private def search (m : Machine S A O) (cap : Nat) (trace : List O)
    (frontier : Frontier S A) : Verdict A :=
  finish (scan m cap trace frontier)

def check (m : Machine S A O) (maxWidth : Nat) (trace : List O) : Verdict A :=
  search m maxWidth trace (start m maxWidth)

def frontierAfter (m : Machine S A O) (maxWidth : Nat) (trace : List O) :
    Expansion (List A) S :=
  let result := scan m maxWidth trace (start m maxWidth)
  ⟨result.paths.map (fun p => (p.rev.reverse, p.state)), result.loss⟩

-- For coverage, retain the paths immediately before observations eliminate
-- the frontier. A failed suffix cannot turn a previously explained prefix
-- into a whole-trace witness.
private def scanExplained (m : Machine S A O) (cap : Nat)
    (f : Frontier S A) : List O → Verdict A × List (List A)
  | [] => (finish f, f.paths.map (·.rev.reverse))
  | o :: rest =>
    let next := advanceBounded m cap o f
    if next.paths.isEmpty then (finish next, f.paths.map (·.rev.reverse))
    else scanExplained m cap next rest

def lastExplained (m : Machine S A O) (maxWidth : Nat) (trace : List O) :
    Verdict A × List (List A) :=
  scanExplained m maxWidth (start m maxWidth) trace

private theorem scan_empty (empty : f.paths.isEmpty = true) :
    scan m cap observations f = f := by
  rcases f with ⟨paths, loss⟩
  have noPaths : paths = [] := List.isEmpty_iff.mp empty
  subst paths
  induction observations with
  | nil => rfl
  | cons o rest ih =>
    cases loss <;> simpa [scan, advanceBounded, advance, limit, Option.or] using ih

private theorem scanExplained_verdict :
    (scanExplained m cap f trace).1 = finish (scan m cap trace f) := by
  induction trace generalizing f with
  | nil => rfl
  | cons o rest ih =>
    simp only [scanExplained, scan]
    split
    · rename_i empty
      rw [scan_empty empty]
    · exact ih

theorem lastExplained_verdict :
    (lastExplained m maxWidth trace).1 = check m maxWidth trace :=
  scanExplained_verdict

#print axioms lastExplained_verdict

private theorem SpecRun.snoc (h : SpecRun m v as s) (last : m.step s a t) :
    SpecRun m v (as ++ [a]) t := by
  induction h with
  | empty => exact .step last .empty
  | step first _ ih => exact .step first (ih last)

private theorem ObservedPrefix.snoc (h : ObservedPrefix m as os) (last : m.observes a o) :
    ObservedPrefix m (as ++ [a]) (os ++ [o]) := by
  induction h with
  | empty => exact .step last .empty
  | step first _ ih => exact .step first ih

private theorem advanceSound (m : Machine S A O) (o : O) {ps : List (Path S A)}
    (member : q ∈ (advance m o ps).paths) :
    ∃ p ∈ ps, ∃ a, q.rev = a :: p.rev ∧ m.step p.state a q.state ∧ m.observes a o := by
  induction ps with
  | nil => simp [advance] at member
  | cons p ps ih =>
    simp only [advance, List.mem_append, List.mem_map] at member
    rcases member with ⟨⟨a, state⟩, h, rfl⟩ | h
    · obtain ⟨valid, observed⟩ := m.sound h
      exact ⟨p, List.mem_cons_self, a, rfl, valid, observed⟩
    · obtain ⟨origin, contained, a, hrev, hstep, hobs⟩ := ih h
      exact ⟨origin, List.mem_cons_of_mem p contained, a, hrev, hstep, hobs⟩

private theorem limitSound (f : Frontier S A) (member : p ∈ (limit cap f).paths) :
    p ∈ f.paths := by
  unfold limit at member
  split at member
  · exact List.mem_of_mem_take member
  · exact member

private theorem searchSound (m : Machine S A O) (cap : Nat) (trace : List O)
    (history : ∀ p ∈ f.paths, SpecRun m m.initial p.rev.reverse p.state ∧
      ObservedPrefix m p.rev.reverse past)
    (out : search m cap trace f = .consistent witness) :
    ∃ final, SpecRun m m.initial witness final ∧ ObservedPrefix m witness (past ++ trace) := by
  induction trace generalizing f past with
  | nil =>
    simp only [search, scan, finish] at out
    cases paths : f.paths with
    | nil => cases missing : f.loss <;> simp [paths, missing] at out
    | cons p ps =>
      simp only [paths, Verdict.consistent.injEq] at out
      obtain ⟨run, observed⟩ := history p (by simp [paths])
      exact ⟨p.state, by simpa [out] using run, by simpa [out] using observed⟩
  | cons o os ih =>
    have start : ∀ q ∈ (advanceBounded m cap o f).paths,
        SpecRun m m.initial q.rev.reverse q.state ∧
          ObservedPrefix m q.rev.reverse (past ++ [o]) := by
      intro q member
      obtain ⟨p, contained, a, hrev, hstep, hobs⟩ :=
        advanceSound m o (limitSound (advance m o f.paths) member)
      obtain ⟨run, observed⟩ := history p contained
      simpa [hrev] using And.intro (run.snoc hstep) (observed.snoc hobs)
    obtain ⟨final, run, observed⟩ := ih start out
    exact ⟨final, run, by simpa [List.append_assoc] using observed⟩

theorem witness_run (h : check m maxWidth trace = .consistent witness) :
    ∃ final, SpecRun m m.initial witness final ∧ ObservedPrefix m witness trace := by
  obtain ⟨final, run, observed⟩ := searchSound m maxWidth trace (past := [])
    (fun p member => by
      have unbounded := limitSound ⟨[⟨m.initial, []⟩], none⟩ member
      simp only [List.mem_singleton] at unbounded
      subst p
      exact ⟨.empty, .empty⟩) h
  exact ⟨final, run, observed⟩

theorem witness_sound (h : check m maxWidth trace = .consistent witness) :
    ExplainsPrefix m trace :=
  ⟨witness, witness_run h⟩

theorem frontier_sound (m : Machine S A O) (cap : Nat) (trace : List O)
    (member : (witness, final) ∈ (frontierAfter m cap trace).edges) :
    SpecRun m m.initial witness final ∧ ObservedPrefix m witness trace := by
  have retained (past : List O) (rest : List O) (f : Frontier S A)
      (history : ∀ p ∈ f.paths, SpecRun m m.initial p.rev.reverse p.state ∧
        ObservedPrefix m p.rev.reverse past) :
      ∀ q ∈ (scan m cap rest f).paths, SpecRun m m.initial q.rev.reverse q.state ∧
        ObservedPrefix m q.rev.reverse (past ++ rest) := by
    induction rest generalizing f past with
    | nil => simpa [scan] using history
    | cons observation rest ih =>
      intro q included
      have advanced : ∀ p ∈ (advanceBounded m cap observation f).paths,
          SpecRun m m.initial p.rev.reverse p.state ∧
            ObservedPrefix m p.rev.reverse (past ++ [observation]) := by
        intro p nextMember
        obtain ⟨earlier, contained, action, rev, step, observed⟩ :=
          advanceSound m observation (limitSound (advance m observation f.paths) nextMember)
        obtain ⟨run, seen⟩ := history earlier contained
        simpa [rev] using And.intro (run.snoc step) (seen.snoc observed)
      simpa [List.append_assoc] using ih _ _ advanced q included
  obtain ⟨path, included, same⟩ := List.mem_map.mp member
  cases same
  have initial : ∀ p ∈ (start m cap).paths, SpecRun m m.initial p.rev.reverse p.state ∧
      ObservedPrefix m p.rev.reverse [] := by
    intro p included
    have unbounded := limitSound ⟨[⟨m.initial, []⟩], none⟩ included
    simp only [List.mem_singleton] at unbounded
    subst p
    exact ⟨.empty, .empty⟩
  simpa using retained [] trace (start m cap) initial path included

#print axioms frontier_sound

private theorem completeAdvance (m : Machine S A O) (o : O) {ps : List (Path S A)}
    (closed : (advance m o ps).loss = none) (member : p ∈ ps)
    (legal : m.step p.state a t) (observed : m.observes a o) :
    extend p (a, t) ∈ (advance m o ps).paths := by
  induction ps with
  | nil => simp at member
  | cons first rest ih =>
    simp only [advance, Option.or_eq_none_iff] at closed
    rcases List.mem_cons.mp member with rfl | later
    · exact List.mem_append_left _ (List.mem_map.mpr ⟨_, m.complete closed.1 legal observed, rfl⟩)
    · exact List.mem_append_right _ (ih closed.2 later)

private theorem limitComplete (f : Frontier S A) (closed : (limit cap f).loss = none) :
    limit cap f = f := by
  unfold limit at closed ⊢
  split at closed
  · simp at closed
  · simp [*]

private theorem scanNoLoss (m : Machine S A O) (cap : Nat) (trace : List O)
    (closed : (scan m cap trace f).loss = none) : f.loss = none := by
  induction trace generalizing f with
  | nil => exact closed
  | cons o os ih =>
    have next : (advanceBounded m cap o f).loss = none := ih closed
    exact (Option.or_eq_none_iff.mp next).1

private theorem scanComplete (m : Machine S A O) (cap : Nat) (trace : List O)
    (closed : (scan m cap trace f).loss = none) (member : p ∈ f.paths)
    (run : SpecRun m p.state witness final) (observed : ObservedPrefix m witness trace) :
    ⟨final, witness.reverse ++ p.rev⟩ ∈ (scan m cap trace f).paths := by
  induction trace generalizing f p witness final with
  | nil =>
    cases observed
    cases run
    simpa [scan] using member
  | cons o os ih =>
    cases observed with
    | step justObserved tailObserved =>
      rename_i action rest
      cases run with
      | step justRan tailRan =>
        rename_i next
        have afterRecord : (advanceBounded m cap o f).loss = none := scanNoLoss m cap os closed
        have afterLimit : (limit cap (advance m o f.paths)).loss = none :=
          (Option.or_eq_none_iff.mp afterRecord).2
        have kept := limitComplete (advance m o f.paths) afterLimit
        have beforeLimit : (advance m o f.paths).loss = none := by simpa only [kept] using afterLimit
        have memberNext := completeAdvance m o beforeLimit member justRan justObserved
        have memberBounded : extend p (action, next) ∈ (advanceBounded m cap o f).paths := by
          simpa only [advanceBounded, kept] using memberNext
        have finishRun := ih closed memberBounded tailRan tailObserved
        simpa [scan, extend, List.append_assoc] using finishRun

theorem frontier_complete (closed : (frontierAfter m maxWidth trace).problem = none)
    (run : SpecRun m m.initial witness final) (observed : ObservedPrefix m witness trace) :
    (witness, final) ∈ (frontierAfter m maxWidth trace).edges := by
  have startClosed : (start m maxWidth).loss = none := scanNoLoss m maxWidth trace closed
  have initial : ⟨m.initial, []⟩ ∈ (start m maxWidth).paths := by
    have kept := limitComplete ⟨[⟨m.initial, []⟩], none⟩ startClosed
    simp [start, kept]
  have member := scanComplete m maxWidth trace closed initial run observed
  apply List.mem_map.mpr
  exact ⟨_, member, by simp⟩

theorem divergence_sound (h : check m maxWidth trace = .divergence) :
    ¬ ExplainsPrefix m trace := by
  let f := scan m maxWidth trace (start m maxWidth)
  change finish f = .divergence at h
  have empty : f.paths = [] := by
    cases paths : f.paths with
    | nil => rfl
    | cons p ps => simp [finish, paths] at h
  have closed : f.loss = none := by
    cases lost : f.loss with
    | none => rfl
    | some reason => simp [finish, empty, lost] at h
  rintro ⟨witness, final, run, observed⟩
  have retained := frontier_complete closed run observed
  change (witness, final) ∈ f.paths.map _ at retained
  simp [empty] at retained

-- The reference enumerates every finite explanation without a frontier cap.
-- It retains complete paths and deliberately does no state sharing or pruning.
def enumerate (m : Machine S A O) (s : S) : List O → Expansion (List A) S
  | [] => ⟨[([], s)], none⟩
  | o :: os =>
    let here := m.expand s o
    here.edges.foldl (fun all (a, t) =>
      let rest := enumerate m t os
      ⟨all.edges ++ rest.edges.map (fun (path, final) => (a :: path, final)),
        all.problem.or rest.problem⟩) ⟨[], here.problem⟩

def reference (m : Machine S A O) (trace : List O) : Verdict A :=
  let all := enumerate m m.initial trace
  match all.edges with
  | (witness, _) :: _ => .consistent witness
  | [] => all.problem.elim .divergence .inconclusive

private def validateFrom [BEq A] (m : Machine S A O) (s : S) :
    List O → List A → Bool
  | [], [] => true
  | o :: os, a :: as =>
    (m.expand s o).edges.any (fun (label, next) => label == a && validateFrom m next os as)
  | _, _ => false

def validateWitness [BEq A] (m : Machine S A O) (trace : List O) (witness : List A) : Bool :=
  validateFrom m m.initial trace witness

private theorem validateFrom_sound [BEq A] [LawfulBEq A] (m : Machine S A O) (trace : List O)
    (checked : validateFrom m s trace witness = true) :
    ∃ final, SpecRun m s witness final ∧ ObservedPrefix m witness trace := by
  induction trace generalizing s witness with
  | nil =>
    cases witness with
    | nil => exact ⟨s, .empty, .empty⟩
    | cons => simp [validateFrom] at checked
  | cons o os ih =>
    cases witness with
    | nil => simp [validateFrom] at checked
    | cons a as =>
      simp only [validateFrom, List.any_eq_true, Prod.exists, Bool.and_eq_true,
        beq_iff_eq] at checked
      obtain ⟨_, next, member, rfl, suffix⟩ := checked
      obtain ⟨step, observed⟩ := m.sound member
      obtain ⟨final, run, rest⟩ := ih suffix
      exact ⟨final, .step step run, .step observed rest⟩

theorem validateWitness_sound [BEq A] [LawfulBEq A] {m : Machine S A O}
    (h : validateWitness m trace witness = true) : ExplainsPrefix m trace :=
  ⟨witness, validateFrom_sound m trace h⟩

#print axioms witness_run
#print axioms witness_sound
#print axioms frontier_complete
#print axioms divergence_sound
#print axioms validateWitness_sound

end Wayland.Conformance
