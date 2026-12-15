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

-- The rejection relation may deliberately overapproximate an incomplete
-- expansion. Positive evidence only uses actual edges, even if some *other*
-- explanation was lost. Pair each action with its own observation here.
inductive EdgeRun (m : Machine S A O) : S → List A → List O → S → Prop where
  | empty : EdgeRun m s [] [] s
  | step : (a, t) ∈ (m.expand s o).edges → EdgeRun m t as os u →
    EdgeRun m s (a :: as) (o :: os) u

private theorem EdgeRun.snoc (h : EdgeRun m v as os s) (last : (a, t) ∈ (m.expand s o).edges) :
    EdgeRun m v (as ++ [a]) (os ++ [o]) t := by
  induction h with
  | empty => exact .step last .empty
  | step first _ ih => exact .step first (ih last)

theorem EdgeRun.sound (h : EdgeRun m v as os s) :
    SpecRun m v as s ∧ ObservedPrefix m as os := by
  induction h with
  | empty => exact ⟨.empty, .empty⟩
  | step first _ ih =>
    obtain ⟨valid, seen⟩ := m.sound first
    exact ⟨.step valid ih.1, .step seen ih.2⟩

#print axioms EdgeRun.sound

private theorem advanceSound (m : Machine S A O) (o : O) {ps : List (Path S A)}
    (member : q ∈ (advance m o ps).paths) :
    ∃ p ∈ ps, ∃ a, q.rev = a :: p.rev ∧ (a, q.state) ∈ (m.expand p.state o).edges := by
  induction ps with
  | nil => simp [advance] at member
  | cons p ps ih =>
    simp only [advance, List.mem_append, List.mem_map] at member
    rcases member with ⟨⟨a, state⟩, h, rfl⟩ | h
    · exact ⟨p, List.mem_cons_self, a, rfl, h⟩
    · obtain ⟨origin, contained, a, hrev, edge⟩ := ih h
      exact ⟨origin, List.mem_cons_of_mem p contained, a, hrev, edge⟩

private theorem limitSound (f : Frontier S A) (member : p ∈ (limit cap f).paths) :
    p ∈ f.paths := by
  unfold limit at member
  split at member
  · exact List.mem_of_mem_take member
  · exact member

theorem frontier_edges (m : Machine S A O) (cap : Nat) (trace : List O)
    (member : (witness, final) ∈ (frontierAfter m cap trace).edges) :
    EdgeRun m m.initial witness trace final := by
  have retained (past : List O) (rest : List O) (f : Frontier S A)
      (history : ∀ p ∈ f.paths, EdgeRun m m.initial p.rev.reverse past p.state) :
      ∀ q ∈ (scan m cap rest f).paths, EdgeRun m m.initial q.rev.reverse (past ++ rest) q.state := by
    induction rest generalizing f past with
    | nil => simpa [scan] using history
    | cons observation rest ih =>
      intro q included
      have advanced : ∀ p ∈ (advanceBounded m cap observation f).paths,
          EdgeRun m m.initial p.rev.reverse (past ++ [observation]) p.state := by
        intro p nextMember
        obtain ⟨earlier, contained, action, rev, edge⟩ :=
          advanceSound m observation (limitSound (advance m observation f.paths) nextMember)
        simpa [rev] using (history earlier contained).snoc edge
      simpa [List.append_assoc] using ih _ _ advanced q included
  obtain ⟨path, included, same⟩ := List.mem_map.mp member
  cases same
  have initial : ∀ p ∈ (start m cap).paths, EdgeRun m m.initial p.rev.reverse [] p.state := by
    intro p included
    have unbounded := limitSound ⟨[⟨m.initial, []⟩], none⟩ included
    simp only [List.mem_singleton] at unbounded
    subst p
    exact .empty
  simpa using retained [] trace (start m cap) initial path included

theorem frontier_sound (m : Machine S A O) (cap : Nat) (trace : List O)
    (member : (witness, final) ∈ (frontierAfter m cap trace).edges) :
    SpecRun m m.initial witness final ∧ ObservedPrefix m witness trace :=
  (frontier_edges m cap trace member).sound

theorem witness_edges (h : check m maxWidth trace = .consistent witness) :
    ∃ final, EdgeRun m m.initial witness trace final := by
  let f := scan m maxWidth trace (start m maxWidth)
  change finish f = .consistent witness at h
  cases paths : f.paths with
  | nil => cases lost : f.loss <;> simp [finish, paths, lost] at h
  | cons p ps =>
    simp only [finish, paths, Verdict.consistent.injEq] at h
    refine ⟨p.state, frontier_edges m maxWidth trace ?_⟩
    change (witness, p.state) ∈ f.paths.map _
    simp [paths, h]

theorem witness_run (h : check m maxWidth trace = .consistent witness) :
    ∃ final, SpecRun m m.initial witness final ∧ ObservedPrefix m witness trace := by
  obtain ⟨final, path⟩ := witness_edges h
  exact ⟨final, path.sound⟩

theorem witness_sound (h : check m maxWidth trace = .consistent witness) :
    ExplainsPrefix m trace :=
  ⟨witness, witness_run h⟩

#print axioms frontier_edges
#print axioms frontier_sound
#print axioms witness_edges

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

-- A coverage row can come from a connection without a whole-trace
-- witness. Locate the exact cut that justified saving this path. At the
-- cut, either the trace ends or *one* more observation already determines
-- the final verdict. This doesn't assume the frontier never lost paths.
private theorem scanExplained_cut {m : Machine S A O} {cap : Nat} {f : Frontier S A}
    {trace : List O} {w : List A} (kept : w ∈ (scanExplained m cap f trace).2) :
    ∃ past rest, trace = past ++ rest ∧
      w ∈ (scan m cap past f).paths.map (·.rev.reverse) ∧
      finish (scan m cap (past ++ rest.take 1) f) = (scanExplained m cap f trace).1 := by
  induction trace generalizing f with
  | nil => exact ⟨[], [], rfl, kept, rfl⟩
  | cons o os ih =>
    simp only [scanExplained] at kept ⊢
    split at kept <;> rename_i empty
    · rw [ite_eq_left empty]
      exact ⟨[], o :: os, rfl, kept, rfl⟩
    · rw [ite_eq_right empty]
      obtain ⟨past, rest, eq, path, stopped⟩ := ih kept
      exact ⟨o :: past, rest, by rw [eq]; rfl, path, stopped⟩

private theorem observed_length (h : ObservedPrefix m w trace) : w.length = trace.length := by
  induction h with
  | empty => rfl
  | step _ _ ih => simp [ih]

-- Soundness for *every* path searched for COVERED evidence, including the
-- last supported prefix of an inconclusive or divergent connection.
theorem lastExplained_edges (kept : w ∈ (lastExplained m cap trace).2) :
    ∃ final, EdgeRun m m.initial w (trace.take w.length) final := by
  obtain ⟨past, rest, rfl, path, _⟩ := scanExplained_cut kept
  obtain ⟨p, member, rfl⟩ := List.mem_map.mp path
  have edge : (p.rev.reverse, p.state) ∈ (frontierAfter m cap past).edges :=
    List.mem_map.mpr ⟨p, member, rfl⟩
  have run := frontier_edges m cap past edge
  exact ⟨p.state, by rw [observed_length run.sound.2, List.take_left]; exact run⟩

#print axioms lastExplained_edges

theorem lastExplained_run (kept : w ∈ (lastExplained m cap trace).2) :
    ∃ final, SpecRun m m.initial w final ∧ ObservedPrefix m w (trace.take w.length) := by
  obtain ⟨final, path⟩ := lastExplained_edges kept
  exact ⟨final, path.sound⟩

-- The zero-based observation at index w.length is the first impossible
-- observation, not necessarily the request that caused it.
theorem firstUnexplained_sound (diverged : (lastExplained m cap trace).1 = .divergence)
    (kept : w ∈ (lastExplained m cap trace).2) :
    w.length < trace.length ∧ ExplainsPrefix m (trace.take w.length) ∧
      ¬ ExplainsPrefix m (trace.take (w.length + 1)) := by
  have explained : ExplainsPrefix m (trace.take w.length) := ⟨w, lastExplained_run kept⟩
  obtain ⟨past, rest, rfl, path, cut⟩ := scanExplained_cut kept
  obtain ⟨p, member, rfl⟩ := List.mem_map.mp path
  have edge : (p.rev.reverse, p.state) ∈ (frontierAfter m cap past).edges :=
    List.mem_map.mpr ⟨p, member, rfl⟩
  have len := observed_length (frontier_sound m cap past edge).2
  have none := divergence_sound (m := m) (maxWidth := cap) (trace := past ++ rest.take 1)
    (cut.trans diverged)
  cases rest with
  | nil =>
    simp [len] at explained none
    exact (none explained).elim
  | cons o os =>
    refine ⟨by simp [len], explained, ?_⟩
    simpa [len, List.take_append, List.take_of_length_le (Nat.le_succ past.length)] using none

#print axioms lastExplained_run
#print axioms firstUnexplained_sound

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
