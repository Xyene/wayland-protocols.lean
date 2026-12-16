import Wayland.Proto.XdgShellInvariants

namespace Wayland.XdgShell.Overlap

private def request (id : Id) (iface : String) (op : Op) : Request Op :=
  ⟨id, iface, .protocol op⟩

private def core (id : Id) (iface : String) (op : CoreOp) : Request Op :=
  ⟨id, iface, .core op⟩

/-- Interpret a finite prefix using only successful model requests. -/
def runRequests (s : XState) : List (Request Op) → Option XState
  | [] => some s
  | r :: rs => match step s r with
    | .ok next _ => runRequests next rs
    | _ => none

theorem runRequests_reachable (hs : Reachable s) (h : runRequests s requests = some next) :
    Reachable next := by
  induction requests generalizing s next with
  | nil =>
    have same : s = next := Option.some.inj h
    simpa [← same] using hs
  | cons r rs ih =>
    simp only [runRequests] at h
    split at h
    · rename_i middle events accepted
      exact ih (.request hs accepted) h
    all_goals contradiction

/-- Two bases, a toplevel parent, a complete positioner 8 and incomplete
positioner 9. Neither a buffer nor a server event is needed at construction. -/
def getPopupPrefix : List (Request Op) :=
  [core 3 "wl_compositor" (.bind (.compositor 6) 6),
   core 4 "xdg_wm_base" (.bind (.foreign "xdg_wm_base") 5),
   core 3 "wl_compositor" (.createSurface 5),
   request 4 "xdg_wm_base" (.getXdg 6 5),
   request 6 "xdg_surface" (.getTop 7),
   request 4 "xdg_wm_base" (.positioner 8),
   request 8 "xdg_positioner" (.posSize 1 1),
   request 8 "xdg_positioner" (.posAnchor 1 1),
   request 4 "xdg_wm_base" (.positioner 9),
   core 3 "wl_compositor" (.createSurface 10),
   request 4 "xdg_wm_base" (.getXdg 11 10)]

def getPopup (newId positioner : Id) : Request Op :=
  request 11 "xdg_surface" (.getPopup newId (some 6) positioner)

def ready : XState := (runRequests initial getPopupPrefix).getD initial

def withPopup : XState := (runRequests ready [getPopup 12 8]).getD initial

def withToplevel : XState :=
  (runRequests ready [request 11 "xdg_surface" (.getTop 12)]).getD initial

def withRetiredToplevel : XState :=
  (runRequests withToplevel [core 12 "xdg_toplevel" .destroy]).getD initial

theorem ready_reachable : Reachable ready :=
  runRequests_reachable .initial (requests := getPopupPrefix) rfl

theorem withPopup_reachable : Reachable withPopup :=
  runRequests_reachable ready_reachable (requests := [getPopup 12 8]) rfl

theorem withToplevel_reachable : Reachable withToplevel :=
  runRequests_reachable ready_reachable (requests := [request 11 "xdg_surface" (.getTop 12)]) rfl

theorem withRetiredToplevel_reachable : Reachable withRetiredToplevel :=
  runRequests_reachable withToplevel_reachable (requests := [core 12 "xdg_toplevel" .destroy]) rfl

/-- Fail the positioner check independently of receiver construction. -/
theorem incompletePositioner_only :
    step ready (getPopup 13 9) = .protocolError ⟨4, "xdg_wm_base", 5⟩ := rfl

/-- Fail the constructor check with a complete positioner. -/
theorem alreadyConstructed_only :
    step withPopup (getPopup 13 8) = .protocolError ⟨11, "xdg_surface", 2⟩ := rfl

/-- Destroying the earlier role object still leaves the permanent role. -/
theorem differentRole_only :
    step withRetiredToplevel (getPopup 13 8) = .protocolError ⟨4, "xdg_wm_base", 0⟩ := rfl

/-- The complete-positioner request without a live role is accepted. -/
theorem constructionControl : ∃ next events, step ready (getPopup 13 8) = .ok next events :=
  ⟨_, _, rfl⟩

/-- The two rejection conditions coexist at the final request. The receiver's
existing role is the requested role, so a role mismatch does not contribute. -/
theorem getPopupOverlapReachable :
    ∃ s : XState, Reachable s ∧
      resource s.world 9 = some (.pos {version := 5}) ∧
      s.world.roleOf 10 = some 12 ∧
      s.roles 10 = some "xdg_popup" ∧
      s.world.fresh 13 = true ∧
      resource s.world 7 = some (.top 6) ∧
      s.world.roleOf 5 = some 7 ∧
      (base s.world 6).map (·.surface) = some 5 :=
  ⟨withPopup, withPopup_reachable, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

private def input (s : XState) (p : Positioner) : PopupConstruction :=
  ⟨s, 11, {wm := 4, surface := 10, version := 5}, 13, p, some 6⟩

private def complete : Positioner := {size := true, anchor := .nonzero}

theorem incompleteLiveDistinct (c : PopupConstruction) :
    popupIncomplete.effect c ≠ popupLiveRole.effect c := by
  intro same
  have iface : "xdg_wm_base" = "xdg_surface" := congrArg Fault.interface same
  contradiction

theorem liveMismatchDistinct (c : PopupConstruction) :
    popupLiveRole.effect c ≠ popupRoleMismatch.effect c := by
  intro same
  have iface : "xdg_surface" = "xdg_wm_base" := congrArg Fault.interface same
  contradiction

theorem incompleteMismatchDistinct (c : PopupConstruction) :
    popupIncomplete.effect c ≠ popupRoleMismatch.effect c := by
  intro same
  have code : (5 : Nat) = 0 := congrArg Fault.code same
  contradiction

private def precedence : GapReason := ⟨toString (repr Gap.constructorPrecedence), true⟩

theorem incompleteAndLiveOverlap :
    ∃ c : PopupConstruction, Reachable c.state ∧ popupIncomplete.Enabled c ∧ popupLiveRole.Enabled c ∧
      ¬ popupRoleMismatch.Enabled c ∧ step c.state (getPopup 13 9) = .unspecified precedence := by
  let c := input withPopup {}
  exact ⟨c, withPopup_reachable, (popupIncomplete.test_reflects c).mp rfl,
    (popupLiveRole.test_reflects c).mp rfl,
    fun enabled => Bool.noConfusion ((popupRoleMismatch.test_reflects c).mpr enabled), rfl⟩

theorem liveAndMismatchOverlap :
    ∃ c : PopupConstruction, Reachable c.state ∧ popupLiveRole.Enabled c ∧ popupRoleMismatch.Enabled c ∧
      ¬ popupIncomplete.Enabled c ∧ step c.state (getPopup 13 8) = .unspecified precedence := by
  let c := input withToplevel complete
  exact ⟨c, withToplevel_reachable, (popupLiveRole.test_reflects c).mp rfl,
    (popupRoleMismatch.test_reflects c).mp rfl,
    fun enabled => Bool.noConfusion ((popupIncomplete.test_reflects c).mpr enabled), rfl⟩

theorem incompleteAndMismatchOverlap :
    ∃ c : PopupConstruction, Reachable c.state ∧ popupIncomplete.Enabled c ∧ popupRoleMismatch.Enabled c ∧
      ¬ popupLiveRole.Enabled c ∧ step c.state (getPopup 13 9) = .unspecified precedence := by
  let c := input withRetiredToplevel {}
  exact ⟨c, withRetiredToplevel_reachable, (popupIncomplete.test_reflects c).mp rfl,
    (popupRoleMismatch.test_reflects c).mp rfl,
    fun enabled => Bool.noConfusion ((popupLiveRole.test_reflects c).mpr enabled), rfl⟩

private def attachProbe (buffer : Bool) (x : Int) : Request Op :=
  core 10 "wl_surface" (.attach buffer x 0)

theorem attachFaultsOverlap :
    ∃ s : XState, Reachable s ∧
      step s (attachProbe false 1) = .protocolError ⟨10, "wl_surface", 3⟩ ∧
      step s (attachProbe true 0) = .protocolError ⟨11, "xdg_surface", 3⟩ ∧
      step s (attachProbe true 1) =
        .unspecified ⟨toString (repr Gap.attachPrecedence), true⟩ :=
  ⟨ready, ready_reachable, rfl, rfl, rfl⟩

theorem toplevelFaultsOverlap :
    ∃ s : XState, Reachable s ∧
      step withToplevel (request 11 "xdg_surface" (.getTop 13)) =
        .protocolError ⟨11, "xdg_surface", 2⟩ ∧
      step s (request 11 "xdg_surface" (.getTop 13)) = .protocolError ⟨4, "xdg_wm_base", 0⟩ ∧
      step withPopup (request 11 "xdg_surface" (.getTop 13)) = .unspecified precedence := by
  let retire := [core 12 "xdg_popup" .destroy]
  let retired := (runRequests withPopup retire).getD initial
  exact ⟨retired, runRequests_reachable withPopup_reachable (requests := retire) rfl,
    rfl, rfl, rfl⟩

#print axioms attachFaultsOverlap
#print axioms toplevelFaultsOverlap

set_option maxHeartbeats 1000000 in
theorem baseRoleAndBufferCompatible :
    ∃ s : XState, Reachable s ∧
      step s (request 4 "xdg_wm_base" (.getXdg 13 5)) = .protocolError ⟨4, "xdg_wm_base", 0⟩ ∧
      (decideRequest rules s (request 4 "xdg_wm_base" (.getXdg 13 5))).clauses =
        ["xdg_wm_base.get_xdg_surface.buffered_surface", "xdg_wm_base.get_xdg_surface.role"] := by
  let commit := [core 5 "wl_surface" .commit]
  let committed := (runRequests ready commit).getD initial
  have hc : Reachable committed := runRequests_reachable ready_reachable (requests := commit) rfl
  let configured := observe committed (.configure 6 9)
  have configuredReachable : Reachable configured := Reachable.event (ev := .configure 6 9) hc
  let requests := [request 6 "xdg_surface" (.ack 9), core 5 "wl_surface" (.attach true 0 0)]
  let buffered := (runRequests configured requests).getD initial
  exact ⟨buffered, runRequests_reachable configuredReachable (requests := requests) rfl, rfl, rfl⟩

-- Use the deferred validation branch. Changing the opposite limit can
-- repair the pending pair without changing the published minimum.
private def limit (side : Size.Side) (width : Int) : Request Op :=
  request 7 "xdg_toplevel" (.limit side width 0 false)

private def surfaceCommit := core 5 "wl_surface" .commit

theorem repairBeforeCommit :
    ∃ conflict repaired : XState, Reachable conflict ∧ Reachable repaired ∧
      step conflict surfaceCommit = .protocolError ⟨7, "xdg_toplevel", 2⟩ ∧
      runRequests conflict [limit .minimum 0] = some repaired ∧
      (base repaired.world 6).map (·.hints.current.minimum) = some (64, 0) ∧
      (base repaired.world 6).map (·.hints.pending) = some ⟨(0, 0), (32, 0)⟩ ∧
      ∃ next events, step repaired surfaceCommit = .ok next events := by
  let setup := getPopupPrefix.take 5 ++ [limit .minimum 64, surfaceCommit, limit .maximum 32]
  let conflict := (runRequests initial setup).getD initial
  have reached : Reachable conflict := runRequests_reachable .initial (requests := setup) rfl
  let repaired := (runRequests conflict [limit .minimum 0]).getD initial
  have fixed : Reachable repaired := runRequests_reachable reached (requests := [limit .minimum 0]) rfl
  exact ⟨conflict, repaired, reached, fixed, rfl, rfl, rfl, rfl, _, _, rfl⟩

#print axioms repairBeforeCommit
#print axioms baseRoleAndBufferCompatible
#print axioms runRequests_reachable
#print axioms ready_reachable
#print axioms withPopup_reachable
#print axioms withToplevel_reachable
#print axioms withRetiredToplevel_reachable
#print axioms incompletePositioner_only
#print axioms alreadyConstructed_only
#print axioms differentRole_only
#print axioms constructionControl
#print axioms getPopupOverlapReachable
#print axioms incompleteLiveDistinct
#print axioms liveMismatchDistinct
#print axioms incompleteMismatchDistinct
#print axioms incompleteAndLiveOverlap
#print axioms liveAndMismatchOverlap
#print axioms incompleteAndMismatchOverlap

end Wayland.XdgShell.Overlap
