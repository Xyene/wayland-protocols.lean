import Wayland.Proto.XdgShellOverlap

namespace Wayland.XdgShell.Teardown

def destroy (id : Id) (iface : String) : Request Op :=
  ⟨id, iface, .core .destroy⟩

-- The explicit scope gives the core surfaces the auditor associates with the
-- XDG client. Private XDG resources come from the model's own resource table.
def candidates (surfaces : List Id) (s : XState) : List (Request Op) :=
  (s.world.data.resources.map (fun (id, obj) => destroy id obj.iface)) ++
    ((surfaces.filter (fun id => (s.world.surface id).isSome)).map (destroy · "wl_surface"))

def rank (surfaces : List Id) (s : XState) : Nat :=
  (candidates surfaces s).length

def Clean (surfaces : List Id) (s : XState) : Prop :=
  rank surfaces s = 0

inductive Cleanup (surfaces : List Id) : XState → List (Request Op) → XState → Prop where
  | done : Cleanup surfaces s [] s
  | next : r ∈ candidates surfaces s → step s r = .ok next events →
      rank surfaces next < rank surfaces s → Cleanup surfaces next rest final →
      Cleanup surfaces s (r :: rest) final

-- A plan is committed only after each request succeeds and lowers the rank.
-- Backtracking handles peers whose permitted destructor order is different.
def plan (surfaces : List Id) : Nat → XState → Option (List (Request Op) × XState)
  | 0, s => if rank surfaces s = 0 then some ([], s) else none
  | n + 1, s =>
    if rank surfaces s = 0 then some ([], s)
    else (candidates surfaces s).findSome? fun r => do
      let .ok next _ := step s r | none
      if rank surfaces next < rank surfaces s then
        let (tail, final) ← plan surfaces n next
        some (r :: tail, final)
      else none

private theorem emptyPlan (clean : rank surfaces s = 0)
    (result : some ([], s) = some (requests, final)) :
    Cleanup surfaces s requests final ∧ Clean surfaces final := by
  cases result
  exact ⟨.done, clean⟩

theorem plan_sound (result : plan surfaces fuel s = some (requests, final)) :
    Cleanup surfaces s requests final ∧ Clean surfaces final := by
  induction fuel generalizing s requests final with
  | zero =>
    simp only [plan] at result
    split at result
    · exact emptyPlan ‹_› result
    · contradiction
  | succ n ih =>
    simp only [plan] at result
    split at result
    · exact emptyPlan ‹_› result
    · rw [List.findSome?_eq_some_iff] at result
      obtain ⟨before, r, after, splitList, found, _⟩ := result
      have mem : r ∈ candidates surfaces s := by simp [splitList]
      split at found
      · rename_i next events accepted
        split at found
        · rename_i decreases
          cases tail : plan surfaces n next with
          | none => simp [tail] at found
          | some pair =>
            rcases pair with ⟨rest, endState⟩
            simp only [tail] at found
            obtain ⟨rfl, rfl⟩ := found
            obtain ⟨continues, clean⟩ := ih tail
            exact ⟨.next mem accepted decreases continues, clean⟩
        · contradiction
      all_goals contradiction

-- In the typed kernel a generic external projection can clear a live role
-- link without retiring the typed role payload. The wire adapter does not
-- decode the projection below.
private def construction : List (Request Op) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨4, "xdg_wm_base", .core (.bind (.foreign "xdg_wm_base") 5)⟩,
   ⟨7, "wl_output", .core (.bind (.foreign "wl_output") 4)⟩,
   ⟨3, "wl_compositor", .core (.createSurface 5)⟩,
   ⟨4, "xdg_wm_base", .protocol (.getXdg 6 5)⟩,
   ⟨6, "xdg_surface", .protocol (.getTop 8)⟩]

private def orphaning : List (Request Op) :=
  construction ++
    [⟨7, "wl_output", .core (.foreignRole 5 none "xdg_toplevel")⟩,
     destroy 6 "xdg_surface", destroy 5 "wl_surface", destroy 4 "xdg_wm_base"]

def blocked : XState := (Overlap.runRequests initial orphaning).getD initial

theorem blocked_reachable : Reachable blocked :=
  Overlap.runRequests_reachable .initial (requests := orphaning) rfl

theorem blocked_has_orphan :
    candidates [5] blocked = [destroy 8 "xdg_toplevel"] ∧
      resource blocked.world 8 = some (.top 6) ∧
      blocked.world.dead.contains 6 = true ∧
      step blocked (destroy 8 "xdg_toplevel") = .protocolError ⟨1, "wl_display", 0⟩ :=
  ⟨rfl, rfl, rfl, rfl⟩

theorem blocked_no_destructor (action : r ∈ candidates [5] blocked) :
    step blocked r ≠ .ok next events := by
  rw [blocked_has_orphan.1] at action
  have only : r = destroy 8 "xdg_toplevel" := List.mem_singleton.mp action
  rw [only, blocked_has_orphan.2.2.2]
  intro h
  cases h

theorem popup_cleanup :
    let original := Overlap.withPopup
    ∃ requests final, Cleanup [5, 10] original requests final ∧ Clean [5, 10] final := by
  dsimp
  exact ⟨_, _, plan_sound (fuel := rank [5, 10] Overlap.withPopup) rfl⟩

#print axioms plan_sound
#print axioms blocked_reachable
#print axioms blocked_has_orphan
#print axioms blocked_no_destructor
#print axioms popup_cleanup

end Wayland.XdgShell.Teardown
