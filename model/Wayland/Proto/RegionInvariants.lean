import Wayland.Core

namespace Wayland

theorem newestRegionEditWins (edits : Region) (edit : RegionEdit) (x y : Int)
    (inside : edit.rectangle.contains x y = true) :
    regionContains (edit :: edits) x y = edit.add := by
  simp [regionContains, inside]

theorem regionEditFramesOutside (edits : Region) (edit : RegionEdit) (x y : Int)
    (outside : edit.rectangle.contains x y = false) :
    regionContains (edit :: edits) x y = regionContains edits x y := by
  simp [regionContains, outside]

theorem inputRegionCopyOnCommit (s : Surface) (region : Option Region) :
    (s.setPendingProperty (.inputRegion region)).inputRegion = s.inputRegion ∧
      (s.setPendingProperty (.inputRegion region)).commit.inputRegion = region := ⟨rfl, rfl⟩

theorem opaqueRegionCopyOnCommit (s : Surface) (region : Option Region) :
    (s.setPendingProperty (.opaqueRegion (region.getD []))).opaqueRegion = s.opaqueRegion ∧
      (s.setPendingProperty (.opaqueRegion (region.getD []))).commit.opaqueRegion = region.getD [] := ⟨rfl, rfl⟩

theorem inputSnapshotSurvivesRegionDestroy (w : World σ) (s : Surface)
    (regionId surfaceId : Id) (region : Region) (distinct : regionId ≠ surfaceId) :
    (((w.put surfaceId (.surface (s.setPendingProperty (.inputRegion (some region))))).kill
      regionId).surface surfaceId).map (·.commit.inputRegion) = some (some region) := by
  have keep : (surfaceId != regionId) = true := bne_iff_ne.mpr distinct.symm
  simp only [World.surface, World.get, World.put, World.kill, List.filter_cons, keep, ite_true,
    List.lookup_cons, beq_self_eq_true]
  exact congrArg some (inputRegionCopyOnCommit s (some region)).2

theorem regionEditsDisjoint (w : World σ) (id : Id) (r : Region) (edit : RegionEdit) :
    ¬ (addRegionClause.test (w, id, r, edit) = true ∧
       subtractRegionClause.test (w, id, r, edit) = true) := by
  cases h : edit.add <;> simp [addRegionClause, subtractRegionClause, Clause.test, Guard.ofBool, h]

#print axioms newestRegionEditWins
#print axioms regionEditFramesOutside
#print axioms inputRegionCopyOnCommit
#print axioms opaqueRegionCopyOnCommit
#print axioms inputSnapshotSurvivesRegionDestroy
#print axioms regionEditsDisjoint

end Wayland
