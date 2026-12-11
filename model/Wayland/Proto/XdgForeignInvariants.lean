import Wayland.Proto.XdgForeignReplay
import Wayland.Proto.XdgShellReplay

namespace Wayland.XdgForeign

variable {d : Data} {id : Id}

theorem parentHasAvailableImport (live : d.parentRelation child = some link) :
    d.importAvailable link.owner = true := by
  have guards := (Option.filter_eq_some_iff.mp live).2
  exact (Bool.and_eq_true_iff.mp guards).2

theorem retiredExportInvalidatesImports (h : d.imports importer = some imported)
    (localSource : imported.origin = .localExport exported) :
    (d.putExport exported none).importAvailable importer = false := by
  simp [Data.importAvailable, Data.exportAvailable, Data.putExport, replace, h, localSource]

theorem retiredSurfaceInvalidatesExport (h : d.exports id = some exported) :
    (d.retire exported.surface).exportAvailable id = false := by
  simp [Data.exportAvailable, Data.retire, replace, h]

theorem destroyedInvalidatesImport (d : Data) (id : Id) :
    (d.notifyDestroyed id).importAvailable id = false := by
  cases h : d.imports id <;> simp [Data.notifyDestroyed, Data.importAvailable, Data.putImport, replace, h]

theorem destroyedInvalidatesParent (owned : d.parents child = some link) :
    (d.notifyDestroyed link.owner).parentRelation child = none := by
  have saved : (d.notifyDestroyed link.owner).parents child = some link := by
    cases h : d.imports link.owner <;> simp [Data.notifyDestroyed, Data.putImport, h, owned]
  simp [Data.parentRelation, saved, destroyedInvalidatesImport]

theorem destroyedChildCannotKeepParent (d : Data) (child : Id) :
    (d.retire child).parentRelation child = none := by
  cases h : d.parents child <;> simp [Data.parentRelation, Data.retire, replace, h]

theorem destroyedRoleCannotKeepParent (owned : d.parents child = some link) :
    (d.retire link.childRole).parentRelation child = none := by
  simp [Data.parentRelation, Data.retire, replace, owned]

theorem newImportKeepsExistingHandle (d : Data) (id : Id) (imported : Imported) :
    (d.putImport id (some imported)).allowedOrigins v handle = d.allowedOrigins v handle := rfl

theorem exportGuardPartition (v : Revision) (c : ExportRequest) :
    (Clause.active (exportClauses v) .state [] c).length = 1 := by
  rcases c with ⟨world, receiver, newId, surface, typ⟩
  cases v <;> cases typ <;> rfl

theorem v1BaseExportInterpretations (base : c.surfaceType = .xdgBase) :
    (exportGood .v1).Enabled c ∧ legacyExportScopeOpen .v1 c.surfaceType = true := by
  simp [Clause.Enabled, exportGood, Guard.ofBool, SurfaceClass.canExport, legacyExportScopeOpen, base]

theorem legacyExportScopeOnlyForV1Base :
    legacyExportScopeOpen v surfaceType = true ↔ v = .v1 ∧ surfaceType = .xdgBase := by
  cases v <;> cases surfaceType <;> simp [legacyExportScopeOpen]

theorem assignmentExcludesOtherClauses (enabled : (parentGood v).Enabled c) :
    ¬ (parentBad v).Enabled c ∧ ¬ (parentUnavailable v).Enabled c ∧
      ¬ (parentRetired v).Enabled c ∧ ¬ (parentCycle v).Enabled c := by
  change (c.surfaceType.canExport .v2 && c.canSet && !c.cycle) = true at enabled
  have first := Bool.and_eq_true_iff.mp enabled
  have ready := Bool.and_eq_true_iff.mp first.1
  have cls : ∃ id, c.surfaceType = .toplevel id := by
    cases h : c.surfaceType <;> simp [h, SurfaceClass.canExport] at ready
    exact ⟨_, rfl⟩
  obtain ⟨id, typ⟩ := cls
  have noCycle : c.cycle = false := by
    have noCycle := first.2
    simpa using noCycle
  simp [Clause.Enabled, Guard.ofBool, parentBad, parentUnavailable, parentRetired,
    parentCycle, SurfaceClass.canExport, typ, SurfaceClass.isRetired, ready.2, noCycle]

theorem cycleExcludesOtherFaults (enabled : (parentCycle v).Enabled c) :
    ¬ (parentBad v).Enabled c ∧ ¬ (parentUnavailable v).Enabled c ∧
      ¬ (parentRetired v).Enabled c := by
  change (c.surfaceType.canExport .v2 && c.canSet && c.cycle) = true at enabled
  have ready := Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp enabled).1
  have cls : ∃ id, c.surfaceType = .toplevel id := by
    cases h : c.surfaceType <;> simp [h, SurfaceClass.canExport] at ready
    exact ⟨_, rfl⟩
  obtain ⟨id, typ⟩ := cls
  simp [Clause.Enabled, Guard.ofBool, parentBad, parentUnavailable, parentRetired,
    SurfaceClass.canExport, typ, SurfaceClass.isRetired, ready.2]

theorem retiredExcludesInvalidChild (enabled : (parentRetired v).Enabled c) :
    ¬ (parentBad v).Enabled c := by
  change c.surfaceType.isRetired = true at enabled
  cases typ : c.surfaceType <;> simp [typ, SurfaceClass.isRetired] at enabled
  simp [Clause.Enabled, Guard.ofBool, parentBad, typ, SurfaceClass.isRetired]

theorem outsideInterfaceFrame {s : ForeignState} (outside : interfaces.contains obj.iface = false) :
    (protocol.scoped).rules s id obj action = none := by
  apply Replay.Protocol.scopedRules_frame
  cases obj <;> simp_all [protocol, Replay.Protocol.owns, Object.iface]

namespace Overlap

private def product := XdgShell.protocol.product protocol
private abbrev S := State (XdgShell.Data × Data)
private abbrev R := Request (Sum XdgShell.Op Op)
private def initial : S := Wayland.initial product.initial

private inductive Reached : S → Prop where
  | initial : Reached initial
  | request : Reached s → step product.rules s r = .ok next events → Reached next

private def run (s : S) : List R → Option S
  | [] => some s
  | r :: rs => match step product.rules s r with
    | .ok next _ => run next rs
    | _ => none

private theorem run_reached (start : Reached s) (accepted : run s requests = some next) :
    Reached next := by
  induction requests generalizing s next with
  | nil => cases accepted; exact start
  | cons r rs ih =>
    simp only [run] at accepted
    split at accepted
    · rename_i middle events ok
      exact ih (.request start ok) accepted
    all_goals contradiction

private def core (id : Id) (iface : String) (op : CoreOp) : R :=
  ⟨id, iface, .core op⟩

private def xdg (id : Id) (iface : String) (op : XdgShell.Op) : R :=
  ⟨id, iface, .protocol (.inl op)⟩

private def foreign (id : Id) (iface : String) (op : Op) : R :=
  ⟨id, iface, .protocol (.inr op)⟩

private def basePrefix : List R :=
  [core 2 "wl_compositor" (.bind (.compositor 6) 6),
   core 3 "zxdg_importer_v2" (.bind (.foreign "zxdg_importer_v2") 1),
   core 2 "wl_compositor" (.createSurface 4),
   foreign 3 "zxdg_importer_v2" (.importHandle 5 "missing" .unavailable)]

private def retiredPrefix : List R :=
  basePrefix ++
  [core 6 "xdg_wm_base" (.bind (.foreign "xdg_wm_base") 5),
   xdg 6 "xdg_wm_base" (.getXdg 7 4),
   xdg 7 "xdg_surface" (.getTop 8),
   core 8 "xdg_toplevel" .destroy]

private def invalid : S := (run initial basePrefix).getD initial
private def retired : S := (run initial retiredPrefix).getD initial

private def context (s : S) : ParentRequest :=
  let projected := s.withData s.world.data.2
  ⟨projected.world, 5, 4, surfaceClass projected 4 ((s.world.surface 4).getD {version := 6})⟩

theorem invalidChildAndUnavailable :
    Reached invalid ∧ (parentBad .v2).Enabled (context invalid) ∧
      (parentUnavailable .v2).Enabled (context invalid) ∧
      step product.rules invalid (foreign 5 "zxdg_imported_v2" (.setParentOf 4)) =
        .unspecified {name := "xdgForeign.parentPrecedence"} :=
  ⟨run_reached .initial (requests := basePrefix) rfl, rfl, rfl, rfl⟩

theorem retiredChildAndUnavailable :
    Reached retired ∧ (parentRetired .v2).Enabled (context retired) ∧
      (parentUnavailable .v2).Enabled (context retired) ∧
      step product.rules retired (foreign 5 "zxdg_imported_v2" (.setParentOf 4)) =
        .unspecified {name := "xdgForeign.parentPrecedence"} :=
  ⟨run_reached .initial (requests := retiredPrefix) rfl, rfl, rfl, rfl⟩

end Overlap

#print axioms parentHasAvailableImport
#print axioms retiredExportInvalidatesImports
#print axioms retiredSurfaceInvalidatesExport
#print axioms destroyedInvalidatesImport
#print axioms destroyedInvalidatesParent
#print axioms destroyedChildCannotKeepParent
#print axioms destroyedRoleCannotKeepParent
#print axioms newImportKeepsExistingHandle
#print axioms exportGuardPartition
#print axioms v1BaseExportInterpretations
#print axioms legacyExportScopeOnlyForV1Base
#print axioms assignmentExcludesOtherClauses
#print axioms cycleExcludesOtherFaults
#print axioms retiredExcludesInvalidChild
#print axioms outsideInterfaceFrame
#print axioms Overlap.invalidChildAndUnavailable
#print axioms Overlap.retiredChildAndUnavailable

end Wayland.XdgForeign
