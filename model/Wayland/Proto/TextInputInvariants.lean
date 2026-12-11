import Wayland.Proto.TextInputReplay

namespace Wayland.TextInput

open Replay

def step := Wayland.step rules

def observeState (s : State Data) (m : Message) : State Data :=
  {s with world := observe s.world m}

inductive Reachable : State Data → Prop where
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → step s r = .ok next events → Reachable next
  | event : Reachable s → m.tag = "event" → validateEvent s m = none →
    Reachable (observeState s m)

inductive Advances : State Data → State Data → Prop where
  | same : Advances s s
  | request : Advances start s → step s r = .ok next events → Advances start next
  | event : Advances start s → m.tag = "event" → validateEvent s m = none →
    Advances start (observeState s m)

theorem popupRolePermanent (_ : Reachable first) (path : Advances first last)
    (old : first.roles surface = some role) : last.roles surface = some role := by
  induction path with
  | same => exact old
  | request _ ok ih => exact stepKeepsRole ok ih
  | event _ _ _ ih => exact ih

theorem retiredNeverAccepts (_ : Reachable s) (retired : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events :=
  stepRejectsDead retired

theorem unfocusedCommitCounts (a : App) (unfocused : a.focus = none) :
    a.commit.commits = a.commits + 1 ∧
    a.commit.current = a.current ∧ a.commit.pending = a.pending := by
  simp [App.commit, unfocused]

theorem staleSerialPreservesMethod (m : Method) (stale : serial ≠ m.done) :
    m.commit serial = m := by
  simp [Method.commit, stale]

theorem doneAppliesPendingActivation (m : Method) :
    m.finishEvents.active = m.pendingActive.getD m.active ∧
    m.finishEvents.pendingActive = none ∧
    m.finishEvents.done = (m.done + 1) % 4294967296 ∧
    m.finishEvents.currentText = m.pendingText :=
  ⟨rfl, rfl, rfl, rfl⟩

theorem activateIsBuffered (m : Method) :
    m.activate.active = m.active ∧ m.activate.currentEdits = m.currentEdits ∧
      m.activate.finishEvents.active = true ∧ m.activate.finishEvents.currentEdits = {} :=
  ⟨rfl, rfl, rfl, rfl⟩

theorem v2RectangleWaitsForFocusedSurface (a : App) (version : 2 ≤ a.version)
    {id surface : Id} (focus : a.focus = some surface) (other : id ≠ surface) :
    a.surfaceCommit id = a ∧
    (a.surfaceCommit surface).current.rectangle = a.committedRectangle.or a.current.rectangle ∧
    (a.surfaceCommit surface).committedRectangle = none := by
  have different : surface ≠ id := Ne.symm other
  simp [App.surfaceCommit, version, focus, different]

theorem closeMethodRetiresMethod (w : World Data) (method : Id) :
    (closeMethod w method).dead.contains method = true := by
  simp [closeMethod, World.withData, World.kill]

theorem competingEnableCompatible (c : AppRequest) :
    appWithoutFocus.effect c = competingEnable.effect c := rfl

private def core (object : Id) (iface : String) (op : CoreOp) : Request Op :=
  ⟨object, iface, .core op⟩

private def request (object : Id) (iface : String) (op : Op) : Request Op :=
  ⟨object, iface, .protocol op⟩

private def acceptedPrefix : State Data → List (Request Op) → Option (State Data)
  | s, [] => some s
  | s, r :: rs =>
    match step s r with
    | .ok next _ => acceptedPrefix next rs
    | _ => none

private theorem prefixReachable (start : Reachable s)
    (computed : acceptedPrefix s requests = some next) : Reachable next := by
  induction requests generalizing s with
  | nil =>
    have same : s = next := Option.some.inj computed
    simpa [← same] using start
  | cons r rs ih =>
    simp only [acceptedPrefix] at computed
    split at computed
    · rename_i middle events ok
      exact ih (.request start ok) computed
    all_goals contradiction

private def appSetup : List (Request Op) :=
  [core 3 "wl_compositor" (.bind (.compositor 6) 6),
   core 4 "wl_seat" (.bind (.seat 1) 9),
   core 5 textManager (.bind (.foreign textManager) 2),
   core 3 "wl_compositor" (.createSurface 6),
   request 5 textManager (.getApp 7 4 2)]

private def appState : State Data := (acceptedPrefix (initial {}) appSetup).getD (initial {})

private def focusEvent (name : String) : Message :=
  {tag := "event", op := 0, object := 7, interface := textInput, name,
   args := #[Lean.toJson (6 : Id)], seat := some 1, version := some 2, raw := .null}

private def afterLeave : State Data :=
  observeState (observeState appState (focusEvent "enter")) (focusEvent "leave")

theorem unfocusedInvalidActionsOverlap :
    ∃ s a, Reachable s ∧ s.world.data.apps.lookup 7 = some a ∧
      appWithoutFocus.Enabled ⟨s.world, 7, a⟩ ∧
      invalidActions.Enabled (⟨s.world, 7, a⟩, [0]) ∧
      step s (request 7 textInput (.appActions [0])) =
        .unspecified {name := "textInput.actionWhileUnfocused"} := by
  have created : Reachable appState := prefixReachable .initial (requests := appSetup) rfl
  have left : Reachable afterLeave := .event (.event created rfl rfl) rfl rfl
  exact ⟨afterLeave, _, left, rfl, rfl, rfl, rfl⟩

private def methodSetup : List (Request Op) :=
  [core 3 "wl_compositor" (.bind (.compositor 6) 6),
   core 4 "wl_seat" (.bind (.seat 1) 9),
   core 5 methodManager (.bind (.foreign methodManager) 1),
   core 3 "wl_compositor" (.createSurface 6),
   request 5 methodManager (.getMethod 7 4),
   request 7 inputMethod (.getPopup 8 6),
   core 8 popup .destroy]

private def retiredPopup : State Data :=
  (acceptedPrefix (initial {}) methodSetup).getD (initial {})

theorem secondPopupRejectsSameRole :
    Reachable retiredPopup ∧ retiredPopup.roles 6 = some popup ∧
      retiredPopup.world.roleOf 6 = none ∧
      step retiredPopup (request 7 inputMethod (.getPopup 9 6)) =
        .protocolError ⟨7, inputMethod, 0⟩ :=
  ⟨prefixReachable .initial (requests := methodSetup) rfl, rfl, rfl, rfl⟩

#print axioms popupRolePermanent
#print axioms retiredNeverAccepts
#print axioms unfocusedCommitCounts
#print axioms staleSerialPreservesMethod
#print axioms doneAppliesPendingActivation
#print axioms activateIsBuffered
#print axioms v2RectangleWaitsForFocusedSurface
#print axioms closeMethodRetiresMethod
#print axioms competingEnableCompatible
#print axioms unfocusedInvalidActionsOverlap
#print axioms secondPopupRejectsSameRole

end Wayland.TextInput
