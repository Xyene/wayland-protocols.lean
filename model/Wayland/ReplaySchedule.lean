import Wayland.ReplaySoundness

namespace Wayland.Conformance.Schedule

-- A legal hidden schedule ends where the next observation can be consumed.
-- An unresolved expansion admits unknown hidden steps for rejection purposes.
inductive Run (next : S → Expansion A S) (canStop : S → Bool) :
    S → List A → S → Prop where
  | stop : canStop s = true → Run next canStop s [] s
  | step : (a, t) ∈ (next s).edges → Run next canStop t moves last →
    Run next canStop s (a :: moves) last
  | unknown : (next s).problem = some reason → Run next canStop t moves last →
    Run next canStop s (a :: moves) last

-- Unlike Run this has no rule for an unmodeled transition. A witness
-- must be supported even when a sibling branch made the scan incomplete.
inductive Known (next : S → Expansion A S) (canStop : S → Bool) :
    S → List A → S → Prop where
  | stop : canStop s = true → Known next canStop s [] s
  | step : (a, t) ∈ (next s).edges → Known next canStop t moves last →
    Known next canStop s (a :: moves) last

theorem Known.run (h : Known next canStop s moves last) : Run next canStop s moves last := by
  induction h with
  | stop stop => exact .stop stop
  | step edge _ ih => exact .step edge ih

theorem Known.allowed (h : Known next canStop s moves last) : canStop last = true := by
  induction h with
  | stop stop => exact stop
  | step _ _ ih => exact ih

#print axioms Known.run
#print axioms Known.allowed

private def merge (a b : Expansion A S) : Expansion A S :=
  ⟨a.edges ++ b.edges, a.problem.or b.problem⟩

private def join (parts : List (Expansion A S)) : Expansion A S :=
  parts.foldr merge ⟨[], none⟩

private def prepend (action : A) (paths : Expansion (List A) S) : Expansion (List A) S :=
  ⟨paths.edges.map (fun (moves, last) => (action :: moves, last)), paths.problem⟩

private def stops (canStop : S → Bool) (s : S) : List (List A × S) :=
  if canStop s then [([], s)] else []

private def limit (paths : Expansion A S) : Expansion A S :=
  if 128 < paths.edges.length then
    ⟨paths.edges.take 128, paths.problem.or (some "hidden schedule width bound")⟩
  else paths

-- Depth bounds each schedule. Width bounds successors and retained results
-- at each state. An expansion with a discarded branch always carries loss.
def scan (next : S → Expansion A S) (canStop : S → Bool) :
    Nat → S → Expansion (List A) S
  | 0, s =>
    let here := next s
    ⟨stops canStop s, here.problem.or
      (if here.edges.isEmpty then none else some "hidden schedule depth bound")⟩
  | n + 1, s =>
    let here := limit (next s)
    let delayed := here.edges.map (fun (a, t) => prepend a (scan next canStop n t))
    limit (merge ⟨stops canStop s, here.problem⟩ (join delayed))

private theorem limitSubsets (h : edge ∈ (limit paths : Expansion A S).edges) :
    edge ∈ paths.edges := by
  unfold limit at h
  split at h
  · exact List.mem_of_mem_take h
  · exact h

private theorem limitComplete (h : (limit paths : Expansion A S).problem = none) :
    limit paths = paths := by
  unfold limit at h ⊢
  split at h
  · simp at h
  · simp [*]

private theorem joinMember (h : e ∈ (join parts : Expansion A S).edges) :
    ∃ p ∈ parts, e ∈ p.edges := by
  induction parts with
  | nil => simp [join] at h
  | cons p rest ih =>
    change e ∈ p.edges ++ (join rest).edges at h
    rcases List.mem_append.mp h with here | there
    · exact ⟨p, List.mem_cons_self, here⟩
    · obtain ⟨candidate, kept, member⟩ := ih there
      exact ⟨candidate, List.mem_cons_of_mem p kept, member⟩

private theorem memJoin {p : Expansion A S} (member : p ∈ parts) (h : e ∈ p.edges) :
    e ∈ (join parts).edges := by
  induction parts with
  | nil => simp at member
  | cons first rest ih =>
    change e ∈ first.edges ++ (join rest).edges
    rcases List.mem_cons.mp member with rfl | there
    · exact List.mem_append_left _ h
    · exact List.mem_append_right _ (ih there)

private theorem joinComplete (closed : (join parts : Expansion A S).problem = none)
    (member : p ∈ parts) : p.problem = none := by
  induction parts with
  | nil => simp at member
  | cons first rest ih =>
    change first.problem.or (join rest).problem = none at closed
    obtain ⟨here, there⟩ := Option.or_eq_none_iff.mp closed
    rcases List.mem_cons.mp member with rfl | later
    · exact here
    · exact ih there later

private theorem stopSound (h : (moves, last) ∈ stops canStop s) :
    Known next canStop s moves last ∧ moves.length ≤ budget := by
  by_cases yes : canStop s = true
  · simp [stops, yes] at h
    rcases h with ⟨rfl, rfl⟩
    exact ⟨.stop yes, Nat.zero_le _⟩
  · simp [stops, yes] at h

theorem scan_known (h : (moves, last) ∈ (scan next canStop budget s).edges) :
    Known next canStop s moves last ∧ moves.length ≤ budget := by
  induction budget generalizing s moves last with
  | zero => exact stopSound h
  | succ budget ih =>
    have member := limitSubsets h
    change (moves, last) ∈ stops canStop s ++ (join _).edges at member
    rcases List.mem_append.mp member with stop | delayed
    · exact stopSound stop
    · obtain ⟨p, belongs, reached⟩ := joinMember delayed
      obtain ⟨⟨label, state⟩, valid, rfl⟩ := List.mem_map.mp belongs
      obtain ⟨⟨suffix, endpoint⟩, history, eq⟩ := List.mem_map.mp reached
      cases eq
      obtain ⟨steps, bound⟩ := ih history
      exact ⟨.step (limitSubsets valid) steps, Nat.succ_le_succ bound⟩

theorem scan_sound (h : (moves, last) ∈ (scan next canStop budget s).edges) :
    Run next canStop s moves last :=
  (scan_known h).1.run

#print axioms scan_known

private theorem scanZeroComplete (closed : (scan next canStop 0 s).problem = none) :
    (next s).problem = none ∧ (next s).edges = [] := by
  simp only [scan, Option.or_eq_none_iff] at closed
  refine ⟨closed.1, ?_⟩
  cases edges : (next s).edges with
  | nil => rfl
  | cons first rest => rw [edges] at closed; simp at closed

private theorem scanSuccComplete (closed : (scan next canStop (n + 1) s).problem = none) :
    limit (next s) = next s ∧ (next s).problem = none ∧
      (∀ e ∈ (next s).edges, (scan next canStop n e.2).problem = none) := by
  have outer := limitComplete closed
  change (limit (merge _ _)).problem = none at closed
  rw [outer] at closed
  have components := Option.or_eq_none_iff.mp closed
  have inner := limitComplete components.1
  refine ⟨inner, by simpa only [inner] using components.1, ?_⟩
  intro edge member
  have kept : edge ∈ (limit (next s)).edges := by simpa only [inner] using member
  change (prepend edge.1 (scan next canStop n edge.2)).problem = none
  apply joinComplete components.2
  exact List.mem_map.mpr ⟨edge, kept, by cases edge; rfl⟩

theorem scan_complete (closed : (scan next canStop budget s).problem = none)
    (run : Run next canStop s moves last) :
    (moves, last) ∈ (scan next canStop budget s).edges := by
  induction run generalizing budget with
  | stop allowed =>
    cases budget with
    | zero => simp [scan, stops, allowed]
    | succ n =>
      have outer := limitComplete closed
      change _ ∈ (limit (merge _ _)).edges
      rw [outer]
      exact List.mem_append_left _ (by simp [stops, allowed])
  | @step s a t moves last edge suffix ih =>
    cases budget with
    | zero =>
      rw [(scanZeroComplete closed).2] at edge
      exact (List.not_mem_nil edge).elim
    | succ n =>
      have kept := scanSuccComplete closed
      have found := ih (kept.2.2 (a, t) edge)
      have outer := limitComplete closed
      change (a :: moves, last) ∈ (limit (merge _ _)).edges
      rw [outer]
      apply List.mem_append_right
      apply memJoin (p := prepend a (scan next canStop n t))
      · exact List.mem_map.mpr ⟨(a, t), by simpa only [kept.1] using edge, rfl⟩
      · exact List.mem_map.mpr ⟨(moves, last), found, rfl⟩
  | unknown problem _ _ =>
    cases budget with
    | zero => simp [(scanZeroComplete closed).1] at problem
    | succ n => simp [(scanSuccComplete closed).2.1] at problem

#print axioms scan_sound
#print axioms scan_complete

end Wayland.Conformance.Schedule
