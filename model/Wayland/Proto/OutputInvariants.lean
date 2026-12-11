import Wayland.Proto.OutputReplay

open Replay

namespace Wayland.Output

theorem stagedChange_preservesPublished (b : Batch α) (update : α → α) :
    (b.record true update).published = b.published := rfl

theorem unbatchedChange_isPublished (b : Batch α) (update : α → α) :
    (b.record false update).published = update b.pending := rfl

theorem publish_commitsPending (b : Batch α) : b.publish.published = b.pending := rfl

theorem done_publishesMatchingLogical (parent : Id) (child : Logical)
    (h : publishLogicalV3.Enabled (parent, child)) :
    (publishV3 parent child).batch.published = child.batch.pending := by
  have hit : (child.source == parent && decide (child.version ≥ 3) && child.complete) = true :=
    (publishLogicalV3.test_reflects _).mpr h
  simp [publishV3, hit, Batch.publish]

theorem done_framesOtherBinding (parent : Id) (child : Logical) (h : child.source ≠ parent) :
    publishV3 parent child = child := by
  simp [publishV3, h]

theorem done_framesLegacyChild (parent : Id) (child : Logical) (h : child.version < 3) :
    publishV3 parent child = child := by
  simp [publishV3, Nat.not_le_of_lt h]

theorem v3ChildDone_preservesBatch (c : LogicalSeen) :
    deprecatedDone.effect c = c.world := rfl

theorem coreDone_commitsBothBatches (c : CoreSeen) :
    (coreDone.effect c).data.outputs.lookup c.object =
        some {c.binding with batch := c.binding.batch.publish} ∧
      (coreDone.effect c).data.logical =
        c.world.data.logical.map (fun (id, child) => (id, publishV3 c.object child)) := by
  simp [coreDone, publishCore, store, World.withData]

theorem managerRetirement_preservesChildren (c : Retirement) :
    ∃ next : OutputWorld, destroyManager.effect c = .accept next ∧
      next.data.logical = c.world.data.logical := ⟨_, rfl, rfl⟩

theorem sourceRetirement_preservesChildren (c : Retirement) :
    ∃ next : OutputWorld, releaseOutput.effect c = .accept next ∧
      next.data.logical = c.world.data.logical := ⟨_, rfl, rfl⟩

theorem globalRemoval_preservesRecipients (w : OutputWorld) (name : Nat) :
    (removeGlobal w name).live = w.live ∧ (removeGlobal w name).data.logical = w.data.logical ∧
      (removeGlobal w name).data.outputs = w.data.outputs := ⟨rfl, rfl, rfl⟩

theorem removedEpoch_isAbsent (w : OutputWorld) (name : Nat) :
    (removeGlobal w name).data.present (.registry name (w.data.epoch name)) = false := by
  simp [removeGlobal, Data.epoch, Data.present, store, World.withData]

theorem learnGlobal_keepsBinding (w : OutputWorld) (id : Id) (name : Nat) (binding : Binding)
    (h : w.data.outputs.lookup id = some binding) :
    (learnGlobal w id name).data.outputs.lookup id =
      some {binding with globalRef := .registry name (w.data.epoch name)} := by
  simp [learnGlobal, h, store, World.withData]

theorem coreClauses_atMostOne (w : OutputWorld) (id : Id) (b : Binding)
    (event : Wire.wl_output.Event) (exactString : Bool) :
    (coreClauses.filter (fun clause => clause.test ⟨w, id, b, event, exactString⟩)).length ≤ 1 := by
  cases event <;> simp [coreClauses, coreGeometry, coreMode, coreScale, coreName,
    coreDescription, coreDone, Clause.test, Guard.ofBool, List.filter] <;>
    split <;> decide

theorem logicalClauses_atMostOne (w : OutputWorld) (id : Id) (b : Logical)
    (event : Wire.zxdg_output_v1.Event) (exactString : Bool) :
    (logicalClauses.filter (fun clause => clause.test ⟨w, id, b, event, exactString⟩)).length ≤ 1 := by
  by_cases version : b.version < 3
  · have h := Nat.not_le_of_lt version
    cases event <;> simp [logicalClauses, logicalPosition, logicalSize, logicalName,
      logicalDescription, logicalDone, deprecatedDone, Clause.test, Guard.ofBool,
      List.filter, version, h] <;> split <;> decide
  · have h := Nat.le_of_not_gt version
    cases event <;>
    simp [logicalClauses, logicalPosition, logicalSize, logicalName, logicalDescription,
      logicalDone, deprecatedDone, Clause.test, Guard.ofBool, List.filter, version, h] <;>
    split <;> decide

theorem rules_frame {id : Id} {object : Object} {s : OutputState} {action : Action Op}
    (h : protocol.owns (fun _ _ _ => false) s id object = false) :
    protocol.scoped.rules s id object action = none := Protocol.scopedRules_frame _ h

#print axioms stagedChange_preservesPublished
#print axioms unbatchedChange_isPublished
#print axioms publish_commitsPending
#print axioms done_publishesMatchingLogical
#print axioms done_framesOtherBinding
#print axioms done_framesLegacyChild
#print axioms v3ChildDone_preservesBatch
#print axioms coreDone_commitsBothBatches
#print axioms managerRetirement_preservesChildren
#print axioms sourceRetirement_preservesChildren
#print axioms globalRemoval_preservesRecipients
#print axioms removedEpoch_isAbsent
#print axioms learnGlobal_keepsBinding
#print axioms coreClauses_atMostOne
#print axioms logicalClauses_atMostOne
#print axioms rules_frame

end Wayland.Output
