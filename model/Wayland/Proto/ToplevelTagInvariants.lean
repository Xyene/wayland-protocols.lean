import Wayland.Proto.ToplevelTagReplay
import Wayland.Proto.XdgShellReplay

namespace Wayland.ToplevelTag

theorem setterPartition (c : Setting) :
    Clause.active setterClauses .arguments [] c =
      [if liveToplevel c.world c.toplevel then
        match c.field with | .tag => setTag | .description => setDescription
       else invalidTarget] := by
  rcases c with ⟨w, field, toplevel, text⟩
  cases field <;> cases live : liveToplevel w toplevel <;>
    simp [setterClauses, Clause.active, Clause.test, invalidTarget, setTag, setDescription,
      Guard.ofBool, live, show (Phase.arguments == Phase.arguments) = true from rfl,
      show (Field.tag == Field.tag) = true from rfl,
      show (Field.description == Field.description) = true from rfl,
      show (Field.tag == Field.description) = false from rfl,
      show (Field.description == Field.tag) = false from rfl]

theorem invalidTargetDecides (c : Setting) (dead : liveToplevel c.world c.toplevel = false) :
    setters c = Decision.ofClause invalidTarget c := by
  unfold setters
  rw [setterPartition]
  simp [dead]

theorem tagFramesDescription (c : Setting) :
    ∃ next, setTag.effect c = .accept next ∧ next.live = c.world.live ∧
      (next.data.metadata c.toplevel).tag = some c.text ∧
      (next.data.metadata c.toplevel).description = (c.world.data.metadata c.toplevel).description ∧
      ∀ other, other ≠ c.toplevel → next.data.metadata other = c.world.data.metadata other := by
  refine ⟨_, rfl, rfl, ?_, ?_, ?_⟩
  · simp [World.withData, Data.set]
  · simp [World.withData, Data.set]
  · intro other different
    simp [World.withData, Data.set, different]

theorem descriptionFramesTag (c : Setting) :
    ∃ next, setDescription.effect c = .accept next ∧ next.live = c.world.live ∧
      (next.data.metadata c.toplevel).description = some c.text ∧
      (next.data.metadata c.toplevel).tag = (c.world.data.metadata c.toplevel).tag ∧
      ∀ other, other ≠ c.toplevel → next.data.metadata other = c.world.data.metadata other := by
  refine ⟨_, rfl, rfl, ?_, ?_, ?_⟩
  · simp [World.withData, Data.set]
  · simp [World.withData, Data.set]
  · intro other different
    simp [World.withData, Data.set, different]

theorem managerDestroyFramesMetadata (w : TagWorld) (manager : Id) :
    ∃ next, destroyManager.effect (w, manager) = .accept next ∧ next.data = w.data :=
  ⟨w.kill manager, rfl, rfl⟩

theorem retiredMetadataInvisible (w : TagWorld) (toplevel : Id)
    (noToplevel : liveToplevel w toplevel = false) : metadataFor w toplevel = none := by
  simp [metadataFor, noToplevel]

theorem retireClearsOnlyTarget (before after : TagWorld) (toplevel : Id)
    (prior : liveToplevel before toplevel = true) (gone : liveToplevel after toplevel = false) :
    (retireMetadata before after toplevel).data.metadata toplevel = {} ∧
      ∀ other, other ≠ toplevel →
        (retireMetadata before after toplevel).data.metadata other = after.data.metadata other := by
  constructor
  · simp [retireMetadata, prior, gone, World.withData, Data.set]
  · intro other different
    simp [retireMetadata, prior, gone, World.withData, Data.set, different]

theorem privateRulesFrame {id : Id} (outside : protocol.owns (fun _ _ _ => false) s id obj = false) :
    protocol.scoped.rules s id obj action = none :=
  Replay.Protocol.scopedRules_frame protocol outside

private def combined := XdgShell.protocol.scoped.product protocol.scoped
private abbrev CombinedState := State (XdgShell.Data × Data)
private abbrev CombinedOp := Sum XdgShell.Op Op

private def initialState : CombinedState := Wayland.initial combined.initial

private def combinedStep (state : CombinedState) (req : Request CombinedOp) : Outcome (XdgShell.Data × Data) :=
  let name := match req.action with | .core .destroy => "destroy" | _ => ""
  let msg : Replay.Message := ⟨"request", 0, req.object, req.interface, name, #[], none, none, .null, none⟩
  match Replay.applyRequest combined state msg req.action with
  | .ok next events => .ok (Replay.finishRequest combined state msg req.action next) events
  | other => other

inductive Reachable : CombinedState → Prop
  | initial : Reachable initialState
  | request : Reachable state → combinedStep state req = .ok next events → Reachable next

private def runRequests (state : CombinedState) : List (Request CombinedOp) → Option CombinedState
  | [] => some state
  | req :: rest => match combinedStep state req with
    | .ok next _ => runRequests next rest
    | _ => none

private theorem runRequestsReachable (start : Reachable state)
    (success : runRequests state requests = some next) : Reachable next := by
  induction requests generalizing state next with
  | nil =>
    have same : state = next := Option.some.inj success
    simpa [← same] using start
  | cons req tail ih =>
    simp only [runRequests] at success
    split at success
    · rename_i middle events step
      exact ih (.request start step) success
    all_goals contradiction

private def set (manager toplevel : Id) (field : Field) (value : String) : Request CombinedOp :=
  ⟨manager, managerInterface, .protocol (.inr (.set field toplevel value))⟩

private def construction : List (Request CombinedOp) :=
  [⟨3, "wl_compositor", .core (.bind (.compositor 6) 6)⟩,
   ⟨4, "xdg_wm_base", .core (.bind (.foreign "xdg_wm_base") 5)⟩,
   ⟨5, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨6, managerInterface, .core (.bind (.foreign managerInterface) 1)⟩,
   ⟨3, "wl_compositor", .core (.createSurface 7)⟩,
   ⟨4, "xdg_wm_base", .protocol (.inl (.getXdg 8 7))⟩,
   ⟨8, "xdg_surface", .protocol (.inl (.getTop 9))⟩,
   ⟨3, "wl_compositor", .core (.createSurface 10)⟩,
   ⟨4, "xdg_wm_base", .protocol (.inl (.getXdg 11 10))⟩,
   ⟨11, "xdg_surface", .protocol (.inl (.getTop 12))⟩]

private def tagged : CombinedState :=
  (runRequests initialState (construction ++ [set 5 9 .tag "settings", set 6 12 .tag "settings",
    set 6 9 .description "Settings window", ⟨5, managerInterface, .core .destroy⟩])).getD initialState

theorem duplicateTagsAcrossManagers :
    Reachable tagged ∧ tagged.world.dead.contains 5 = true ∧
    tagged.world.data.2.metadata 9 = ⟨some "settings", some "Settings window"⟩ ∧
    tagged.world.data.2.metadata 12 = ⟨some "settings", none⟩ ∧
    tagged.roles 7 = some "xdg_toplevel" ∧ tagged.roles 10 = some "xdg_toplevel" :=
  ⟨runRequestsReachable .initial (requests := construction ++ [set 5 9 .tag "settings",
      set 6 12 .tag "settings", set 6 9 .description "Settings window",
      ⟨5, managerInterface, .core .destroy⟩]) rfl,
    rfl, rfl, rfl, rfl, rfl⟩

private def retire : Request CombinedOp := ⟨9, toplevelInterface, .core .destroy⟩
private def retired : CombinedState := (runRequests tagged [retire]).getD initialState

theorem toplevelRetirementLifecycle :
    Reachable retired ∧ retired.world.data.2.metadata 9 = {} ∧
    retired.world.data.2.metadata 12 = ⟨some "settings", none⟩ ∧
    combinedStep retired (set 6 9 .tag "settings") = .protocolError ⟨1, "wl_display", 0⟩ :=
  ⟨runRequestsReachable duplicateTagsAcrossManagers.1 (requests := [retire]) rfl, rfl, rfl, rfl⟩

theorem duplicateTagDoesNotAdmitWrongInterface :
    combinedStep tagged (set 6 8 .tag "settings") = .protocolError ⟨1, "wl_display", 0⟩ := rfl

#print axioms setterPartition
#print axioms invalidTargetDecides
#print axioms tagFramesDescription
#print axioms descriptionFramesTag
#print axioms managerDestroyFramesMetadata
#print axioms retiredMetadataInvisible
#print axioms retireClearsOnlyTarget
#print axioms privateRulesFrame
#print axioms duplicateTagsAcrossManagers
#print axioms toplevelRetirementLifecycle
#print axioms duplicateTagDoesNotAdmitWrongInterface

end Wayland.ToplevelTag
