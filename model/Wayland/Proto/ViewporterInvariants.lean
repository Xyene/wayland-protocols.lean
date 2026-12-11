import Wayland.Proto.ViewporterReplay

open Lean Replay

namespace Wayland.Viewporter

theorem store_lookup_self (xs : List (Id × α)) (id : Id) (value : α) :
    (store xs id value).lookup id = some value := by
  simp [store]

theorem store_preserves_unique_keys {id : Id} {value : α} (unique : (xs.map Prod.fst).Nodup) :
    ((store xs id value).map Prod.fst).Nodup := by
  simp only [store, List.map_cons, List.nodup_cons]
  refine ⟨?_, List.Nodup.sublist (List.filter_sublist.map Prod.fst) unique⟩
  intro duplicate
  obtain ⟨entry, present, same⟩ := List.mem_map.mp duplicate
  have different := (List.mem_filter.mp present).2
  simp [same] at different

theorem setter_preserves_current (crop : SurfaceCrop) (source : SourceRect) (destination : Size) :
    (crop.setSource source).current = crop.current ∧
      (crop.setDestination destination).current = crop.current :=
  ⟨rfl, rfl⟩

theorem setters_commute (crop : SurfaceCrop) (source : SourceRect) (destination : Size) :
    (crop.setSource source).setDestination destination =
      (crop.setDestination destination).setSource source := rfl

theorem removal_is_pending (crop : SurfaceCrop) :
    crop.remove.owner = none ∧ crop.remove.current = crop.current ∧
      crop.remove.apply.current = ({} : Crop) :=
  ⟨rfl, rfl, rfl⟩

theorem accepted_commit_applies_pending (tracked : (d.surfaces.lookup surface).isSome = true) :
    ((afterCommit d surface).crop surface).current = (d.crop surface).pending := by
  simp [afterCommit, tracked, Data.updateCrop, Data.crop, store_lookup_self, applyCrop,
    SurfaceCrop.apply]

theorem manager_preserves_children (s : State Data) (id : Id) :
    rules s id (.foreign manager) (.core .destroy) =
      some (.accept (s.world.kill id) [] none [destroyManager.id]) := rfl

theorem null_buffer_has_no_extent (crop : Crop) :
    crop.surfaceSize .noBuffer = none := rfl

theorem null_buffer_never_outside (resource : Id) (crop : Crop) :
    outOfBuffer.test ⟨resource, crop, .noBuffer⟩ = false := rfl

theorem destination_allows_fractional_crop (resource : Id) (source : Option SourceRect)
    (destination : Size) (bounds : Bounds) :
    badSize.test ⟨resource, ⟨source, some destination⟩, bounds⟩ = false := rfl

theorem transform_then_scale_control :
    BufferTransform.bounds ⟨2, 1⟩ ⟨128, 64⟩ = .known ⟨32, 64⟩ := rfl

theorem viewport_constructor_disjoint (c : Constructor) :
    viewportExists.test c = true → createViewport.test c = false := by
  intro occupied
  change Bool.not (viewportExists.test c) = false
  simp [occupied]

private def msg (object : Id) (iface name : String) (args : Array Json := #[]) : Message :=
  ⟨"request", 0, object, iface, name, args, none, none, Json.null, none⟩

private def advance (s : State Data) (m : Message) (action : Action Op) : State Data :=
  match applyRequest protocol s m action with
  | .ok next _ => finishRequest protocol s m action next
  | _ => s

inductive Reachable : State Data → Prop where
  | initial : Reachable (Wayland.initial {})
  | checked : Reachable s → applyRequest protocol s m action = .ok next events →
      Reachable (finishRequest protocol s m action next)
  | buffer : Reachable s → m.interface = "wl_shm_pool" → m.name = "create_buffer" →
      Reachable {s with world := protocol.observeRequest s.world m}

private theorem checked_reachable (previous : Reachable s)
    (h : applyRequest protocol s m action = .ok next events) :
    Reachable (advance s m action) := by
  simp [advance, h]
  exact previous.checked h

private def boundCompositor :=
  advance (Wayland.initial {}) (msg 2 "wl_compositor" "bind") (.core (.bind (.compositor 6) 6))

private def boundManager :=
  advance boundCompositor (msg 3 manager "bind") (.core (.bind (.foreign manager) 1))

private def createdSurface :=
  advance boundManager (msg 2 "wl_compositor" "create_surface") (.core (.createSurface 4))

private def createdViewport :=
  advance createdSurface (msg 3 manager "get_viewport") (.protocol (.getViewport 5 4))

private def destroyedSurface :=
  advance createdViewport (msg 4 "wl_surface" "destroy") (.core .destroy)

private theorem createdViewport_reachable : Reachable createdViewport :=
  checked_reachable
    (checked_reachable (checked_reachable (checked_reachable .initial rfl) rfl) rfl) rfl

theorem dead_surface_setter_overlaps : ∃ s, Reachable s ∧
    noSurface.test (⟨s.world, 5, 4, ⟨0, 0, 0, 256⟩⟩ : Setter SourceRect) = true ∧
    badSource.test ⟨s.world, 5, 4, ⟨0, 0, 0, 256⟩⟩ = true ∧
    noSurface.test (⟨s.world, 5, 4, ⟨-1, 1⟩⟩ : Setter Size) = true ∧
    badDestination.test ⟨s.world, 5, 4, ⟨-1, 1⟩⟩ = true :=
  ⟨destroyedSurface, checked_reachable createdViewport_reachable rfl, rfl, rfl, rfl, rfl⟩

private def overlappingSource : SourceRect := ⟨120 * 256, 0, 12 * 256 + 128, 256⟩

private def withSource :=
  advance createdViewport (msg 5 viewport "set_source") (.protocol (.setSource overlappingSource))

private def bufferMessage := msg 6 "wl_shm_pool" "create_buffer" (#[7, 0, 128, 64].map toJson : Array Json)

private def withBuffer : State Data :=
  {withSource with world := protocol.observeRequest withSource.world bufferMessage}

private def attached :=
  advance withBuffer (msg 4 "wl_surface" "attach" #[toJson (7 : Nat)])
    (.core (.attach true 0 0))

theorem fractional_and_outside_overlap : ∃ s c, Reachable s ∧
    c = (⟨5, (s.world.data.crop 4).pending,
      s.world.data.bounds 4 ((s.world.surface 4).getD {version := 6}).commit⟩ : Commit) ∧
    badSize.test c = true ∧ outOfBuffer.test c = true :=
  ⟨attached, _,
    checked_reachable
      (Reachable.buffer (checked_reachable createdViewport_reachable rfl) rfl rfl) rfl,
    rfl, by decide +kernel, by decide +kernel⟩

theorem commit_errors_distinct (c : Commit) :
    (badSize.effect c).code ≠ (outOfBuffer.effect c).code := by
  change 1 ≠ 2
  decide

theorem source_error_and_update_disjoint (c : Setter SourceRect) :
    setSource.test c = true → noSurface.test c = false ∧ badSource.test c = false := by
  change (Bool.not (noSurface.test c) && Bool.not (badSource.test c) && !c.value.unset) = true → _
  simp
  intro noSurfaceDisabled badSourceDisabled _
  exact ⟨noSurfaceDisabled, badSourceDisabled⟩

theorem destination_error_and_update_disjoint (c : Setter Size) :
    setDestination.test c = true → noSurface.test c = false ∧ badDestination.test c = false := by
  change (Bool.not (noSurface.test c) && Bool.not (badDestination.test c) && !c.value.unset) = true → _
  simp
  intro noSurfaceDisabled badDestinationDisabled _
  exact ⟨noSurfaceDisabled, badDestinationDisabled⟩

theorem source_updates_disjoint (c : Setter SourceRect) :
    unsetSource.test c = true → setSource.test c = false := by
  change (Bool.not (noSurface.test c) && c.value.unset) = true →
    (Bool.not (noSurface.test c) && Bool.not (badSource.test c) && !c.value.unset) = false
  intro ready
  simp [(Bool.and_eq_true_iff.mp ready).2]

theorem destination_updates_disjoint (c : Setter Size) :
    unsetDestination.test c = true → setDestination.test c = false := by
  change (Bool.not (noSurface.test c) && c.value.unset) = true →
    (Bool.not (noSurface.test c) && Bool.not (badDestination.test c) && !c.value.unset) = false
  intro ready
  simp [(Bool.and_eq_true_iff.mp ready).2]

#print axioms store_lookup_self
#print axioms store_preserves_unique_keys
#print axioms setter_preserves_current
#print axioms setters_commute
#print axioms removal_is_pending
#print axioms accepted_commit_applies_pending
#print axioms manager_preserves_children
#print axioms null_buffer_has_no_extent
#print axioms null_buffer_never_outside
#print axioms destination_allows_fractional_crop
#print axioms transform_then_scale_control
#print axioms viewport_constructor_disjoint
#print axioms dead_surface_setter_overlaps
#print axioms fractional_and_outside_overlap
#print axioms commit_errors_distinct
#print axioms source_error_and_update_disjoint
#print axioms destination_error_and_update_disjoint
#print axioms source_updates_disjoint
#print axioms destination_updates_disjoint

end Wayland.Viewporter
