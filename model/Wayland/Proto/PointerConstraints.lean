import Wayland.Core
import Wayland.Wire.PointerConstraints

namespace Wayland.PointerConstraints

def managerInterface := "zwp_pointer_constraints_v1"

inductive Kind where
  | lock | confine
  deriving Repr, BEq, DecidableEq

def Kind.interface : Kind → String
  | .lock => "zwp_locked_pointer_v1"
  | .confine => "zwp_confined_pointer_v1"

def interfaces := [managerInterface, Kind.lock.interface, Kind.confine.interface]

inductive Lifetime where
  | oneshot | persistent
  deriving Repr, BEq, DecidableEq

def Lifetime.decode (value : Nat) : Option Lifetime :=
  if value == Wire.zwp_pointer_constraints_v1.Enum_lifetime.oneshot.value.toNat then some .oneshot
  else if value == Wire.zwp_pointer_constraints_v1.Enum_lifetime.persistent.value.toNat then some .persistent
  else none

inductive Phase where
  | waiting | active | defunct | detachedWaiting | detachedActive
  deriving Repr, BEq, DecidableEq

def Phase.reserving : Phase → Bool
  | .waiting | .active => true
  | _ => false

def Phase.activate : Phase → Phase
  | .waiting => .active
  | other => other

def Phase.deactivate (lifetime : Lifetime) : Phase → Phase
  | .active => if lifetime == .oneshot then .defunct else .waiting
  | .detachedActive => .defunct
  | other => other

def Phase.detach (kind : Kind) : Phase → Phase
  | .waiting => if kind == .lock then .defunct else .detachedWaiting
  | .active => .detachedActive
  | other => other

abbrev Slot := Id × Id -- surface incarnation and seat key
abbrev Region := Id × Nat -- region incarnation and revision at the request
abbrev Point := Int × Int -- fixed-point wire units

structure Constraint where
  slot : Slot
  pointer : Id
  kind : Kind
  lifetime : Lifetime
  phase : Phase := .waiting
  region : Option Region := none
  nextRegion : Option (Option Region) := none
  hint : Option Point := none
  nextHint : Option Point := none
  confineReactivationAmbiguous : Bool := false
  deriving Repr

def Constraint.commit (c : Constraint) : Constraint :=
  {c with
    region := c.nextRegion.getD c.region
    hint := c.nextHint.or c.hint
    nextRegion := none
    nextHint := none}

def Exclusive (entries : List (Id × Constraint)) : Prop :=
  ∀ {a b} (_ : a ∈ entries) (_ : b ∈ entries),
    a.2.slot = b.2.slot → a.2.phase.reserving = true → b.2.phase.reserving = true → a.1 = b.1

structure Slots where
  entries : List (Id × Constraint) := []
  exclusive : Exclusive entries := by simp [Exclusive]

def Slots.occupied (s : Slots) (slot : Slot) : Bool :=
  s.entries.any (fun entry => entry.2.slot == slot && entry.2.phase.reserving)

def Slots.claim (s : Slots) (id : Id) (c : Constraint)
    (free : s.occupied c.slot = false) : Slots :=
  ⟨(id, c) :: s.entries, by
    intro a b ha hb same reservesA reservesB
    have occupied : ∀ x ∈ s.entries, x.2.slot = c.slot →
        x.2.phase.reserving = true → False := by
      intro x hx key live
      have clash : s.occupied c.slot = true := List.any_eq_true.mpr
        ⟨x, hx, by simp [key, live]⟩
      simp [free] at clash
    rcases List.mem_cons.mp ha with rfl | ha
    · rcases List.mem_cons.mp hb with rfl | hb
      · rfl
      · exact (occupied b hb same.symm reservesB).elim
    · rcases List.mem_cons.mp hb with rfl | hb
      · exact (occupied a ha same reservesA).elim
      · exact s.exclusive ha hb same reservesA reservesB⟩

def Slots.erase (s : Slots) (id : Id) : Slots :=
  ⟨s.entries.filter (fun entry => entry.1 != id), by
    intro _ _ ha hb
    exact s.exclusive (List.mem_filter.mp ha).1 (List.mem_filter.mp hb).1⟩

def Slots.map (s : Slots) (f : Id → Constraint → Constraint)
    (key : ∀ i c, (f i c).slot = c.slot)
    (reserving : ∀ i c, (f i c).phase.reserving = true → c.phase.reserving = true) : Slots :=
  ⟨s.entries.map (fun entry => (entry.1, f entry.1 entry.2)), by
    intro a b ha hb same reservesA reservesB
    obtain ⟨srcA, memA, eqA⟩ := List.mem_map.mp ha
    obtain ⟨srcB, memB, eqB⟩ := List.mem_map.mp hb
    subst a
    subst b
    exact s.exclusive (a := srcA) (b := srcB) memA memB
      ((key srcA.1 srcA.2).symm.trans (same.trans (key srcB.1 srcB.2)))
      (reserving _ _ reservesA) (reserving _ _ reservesB)⟩

def Slots.edit (s : Slots) (id : Id) (f : Constraint → Constraint)
    (key : ∀ c, (f c).slot = c.slot)
    (reserving : ∀ c, (f c).phase.reserving = true → c.phase.reserving = true) : Slots :=
  s.map (fun i c => if i == id then f c else c)
    (by intros; split <;> simp_all) (by intros; split at * <;> simp_all)

structure Data where
  slots : Slots := {}
  pointerSeat : Id → Option Id := fun _ => none
  pointerAvailable : Id → Bool := fun _ => false
  regionRevision : Id → Option Nat := fun _ => none

def Data.get (d : Data) (id : Id) : Option Constraint := d.slots.entries.lookup id

def Data.notePointer (d : Data) (pointer seat : Id) : Data :=
  {d with pointerSeat := fun i => if i == pointer then some seat else d.pointerSeat i}

def Data.notePointerCapability (d : Data) (seat : Id) (present : Bool) : Data :=
  {d with pointerAvailable := fun i => if i == seat then present else d.pointerAvailable i}

def Data.noteRegion (d : Data) (region : Id) (revision : Option Nat) : Data :=
  {d with regionRevision := fun i => if i == region then revision else d.regionRevision i}

def Data.region (d : Data) (id : Option Id) : Option (Option Region) :=
  match id with
  | none => some none
  | some i => (d.regionRevision i).map (fun rev => some (i, rev))

def Data.commit (d : Data) (surface : Id) : Data :=
  let slots := d.slots.map (fun _ c => if c.slot.1 == surface then c.commit else c)
    (by intros; split <;> rfl) (by intros; split at * <;> assumption)
  {d with slots}

def Data.detach (d : Data) (surface : Id) : Data :=
  let slots := d.slots.map
    (fun _ c => if c.slot.1 == surface then {c with phase := c.phase.detach c.kind} else c)
    (by intros; split <;> rfl) (by
      intro _ c live
      split at live
      · cases phase : c.phase <;> cases kind : c.kind <;> simp_all [Phase.detach, Phase.reserving]
      · exact live)
  {d with slots}

abbrev ConstraintWorld := World Data
abbrev ConstraintState := State Data

inductive Op where
  | create (kind : Kind) (id surface pointer : Id) (region : Option Id) (lifetime : Nat)
  | setRegion (region : Option Id)
  | setHint (point : Point)
  deriving Repr

def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/pointer-constraints/pointer-constraints-unstable-v1.xml",
    iface, element, quote⟩

structure Create where
  world : ConstraintWorld
  manager : Id
  id : Id
  kind : Kind
  slot : Slot
  pointer : Id
  region : Option Region
  lifetime : Nat

def alreadyConstrained : Clause Create (Decision Data) where
  id := "zwp_pointer_constraints_v1.create.already_constrained"
  xml := anchor managerInterface "description"
    "If a lock or confinement is requested when another lock or confinement is active or requested on the same surface and with any of the wl_pointer objects of the same seat, an 'already_constrained' error will be raised."
  phase := .state
  guard := Guard.ofBool (fun c => c.world.data.slots.occupied c.slot)
  effect c := err c.manager managerInterface Wire.zwp_pointer_constraints_v1.Enum_error.already_constrained.value

def unknownLifetime : Clause Create (Decision Data) where
  id := "zwp_pointer_constraints_v1.create.unknown_lifetime"
  xml := anchor managerInterface "enum/lifetime"
    "These values represent different lifetime semantics. They are passed as arguments to the factory requests to specify how the constraint lifetimes should be managed."
  phase := .arguments
  guard := Guard.ofBool (fun c => (Lifetime.decode c.lifetime).isNone)
  effect _ := .gap {name := "pointerConstraints.unknownLifetime"}

def unavailablePointerDuplicate : Clause Create (Decision Data) where
  id := "zwp_pointer_constraints_v1.create.unavailable_pointer_duplicate"
  xml := ⟨"wayland/wayland.xml", "wl_seat", "request/get_pointer/description",
    "This request only takes effect if the seat has the pointer capability, or has had the pointer capability in the past."⟩
  phase := .state
  guard := Guard.ofBool (fun c =>
    alreadyConstrained.test c && !c.world.data.pointerAvailable c.slot.2)
  effect _ := .gap {name := "pointerConstraints.duplicateWithoutPointerCapability"}

def ambiguousConfinementDuplicate : Clause Create (Decision Data) where
  id := "zwp_pointer_constraints_v1.create.duplicate_after_unconfined"
  xml := anchor Kind.confine.interface "description"
    "The wp_confined_pointer object is at this point defunct and should be destroyed."
  phase := .state
  guard := Guard.ofBool (fun c => c.world.data.slots.entries.any fun (_, child) =>
    child.slot == c.slot && child.phase.reserving && child.confineReactivationAmbiguous)
  effect _ := .gap {name := "pointerConstraints.duplicateAfterPersistentUnconfined"}

private def construct (c : Create) : Decision Data :=
  if free : c.world.data.slots.occupied c.slot = false then
    match Lifetime.decode c.lifetime with
    | some lifetime =>
      let child : Constraint := {
        slot := c.slot
        kind := c.kind
        pointer := c.pointer
        region := c.region
        lifetime}
      let data := {c.world.data with slots := c.world.data.slots.claim c.id child free}
      .accept ((c.world.put c.id (.foreign c.kind.interface)).withData data)
    | none => unknownLifetime.effect c
  else alreadyConstrained.effect c

def createLock : Clause Create (Decision Data) where
  id := "zwp_pointer_constraints_v1.lock_pointer.request"
  xml := anchor managerInterface "request/lock_pointer"
    "The request creates a new object wp_locked_pointer which is used to interact with the lock as well as receive updates about its state."
  phase := .effect
  guard := Guard.ofBool (fun c => c.kind == .lock && !alreadyConstrained.test c && !unknownLifetime.test c)
  effect := construct

def createConfinement : Clause Create (Decision Data) where
  id := "zwp_pointer_constraints_v1.confine_pointer.request"
  xml := anchor managerInterface "request/confine_pointer"
    "The request will create a new object wp_confined_pointer which is used to interact with the confinement as well as receive updates about its state."
  phase := .effect
  guard := Guard.ofBool (fun c => c.kind == .confine && !alreadyConstrained.test c && !unknownLifetime.test c)
  effect := construct

def createDecision (c : Create) : Decision Data :=
  let gaps := ([unavailablePointerDuplicate, ambiguousConfinementDuplicate]).filter (·.test c)
  match gaps with
  | [gap] =>
    let ids := alreadyConstrained.id :: gaps.map (·.id)
    (gap.effect c).withClauses (if unknownLifetime.test c then unknownLifetime.id :: ids else ids)
  | [] =>
    match alreadyConstrained.test c, unknownLifetime.test c with
    | true, true =>
      .gap {name := "pointerConstraints.duplicateUnknownLifetime"}
        [alreadyConstrained.id, unknownLifetime.id]
    | true, false => Decision.ofClause alreadyConstrained c
    | false, true => Decision.ofClause unknownLifetime c
    | false, false =>
      Decision.ofClause (if c.kind == .lock then createLock else createConfinement) c
  | _ =>
    .gap {name := "pointerConstraints.overlappingDuplicateGaps"}
      (alreadyConstrained.id :: gaps.map (·.id) ++ if unknownLifetime.test c then [unknownLifetime.id] else [])

def retireManager : Clause (ConstraintWorld × Id) (Decision Data) where
  id := "zwp_pointer_constraints_v1.destroy.retire"
  xml := anchor managerInterface "request/destroy"
    "Used by the client to notify the server that it will no longer use this pointer constraints object."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c := .accept (c.1.kill c.2)

structure Child where
  world : ConstraintWorld
  id : Id
  child : Constraint

private def retireChild (c : Child) : Decision Data :=
  .accept ((c.world.kill c.id).withData
    {c.world.data with slots := c.world.data.slots.erase c.id})

def retireLock : Clause Child (Decision Data) where
  id := "zwp_locked_pointer_v1.destroy.retire"
  xml := anchor Kind.lock.interface "request/destroy"
    "Destroy the locked pointer object. If applicable, the compositor will unlock the pointer."
  phase := .effect
  guard := Guard.ofBool (fun c => c.child.kind == .lock)
  effect := retireChild

def retireConfinement : Clause Child (Decision Data) where
  id := "zwp_confined_pointer_v1.destroy.retire"
  xml := anchor Kind.confine.interface "request/destroy"
    "Destroy the confined pointer object. If applicable, the compositor will unconfine the pointer."
  phase := .effect
  guard := Guard.ofBool (fun c => c.child.kind == .confine)
  effect := retireChild

private def updateChild (c : Child) (f : Constraint → Constraint)
    (slot : ∀ child, (f child).slot = child.slot)
    (phase : ∀ child, (f child).phase = child.phase) : Decision Data :=
  let slots := c.world.data.slots.edit c.id f slot (by
    intro child live
    rwa [phase child] at live)
  .accept (c.world.withData {c.world.data with slots})

def setLockRegion : Clause (Child × Option Region) (Decision Data) where
  id := "zwp_locked_pointer_v1.set_region.queue"
  xml := anchor Kind.lock.interface "request/set_region"
    "The new lock region is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.child.kind == .lock && c.1.child.phase.reserving)
  effect c := updateChild c.1 (fun child => {child with nextRegion := some c.2}) (fun _ => rfl) (fun _ => rfl)

def setConfineRegion : Clause (Child × Option Region) (Decision Data) where
  id := "zwp_confined_pointer_v1.set_region.queue"
  xml := anchor Kind.confine.interface "request/set_region"
    "The new confine region is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.child.kind == .confine && c.1.child.phase.reserving)
  effect c := updateChild c.1 (fun child => {child with nextRegion := some c.2}) (fun _ => rfl) (fun _ => rfl)

def setHint : Clause (Child × Point) (Decision Data) where
  id := "zwp_locked_pointer_v1.set_cursor_position_hint.queue"
  xml := anchor Kind.lock.interface "request/set_cursor_position_hint"
    "The cursor position hint is double-buffered state, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.child.kind == .lock && c.1.child.phase.reserving)
  effect c := updateChild c.1 (fun child => {child with nextHint := some c.2}) (fun _ => rfl) (fun _ => rfl)

def updateEnded : Clause Child (Decision Data) where
  id := "zwp_pointer_constraints_v1.update.ended_constraint"
  xml := anchor managerInterface "enum/lifetime/entry/oneshot"
    "A oneshot pointer constraint will never reactivate once it has been deactivated."
  phase := .state
  guard := Guard.ofBool (fun c => !c.child.phase.reserving)
  effect _ := .gap {name := "pointerConstraints.updateAfterConstraintEnded"}

def commitConstraintState : Clause (ConstraintWorld × Id) ConstraintWorld where
  id := "zwp_pointer_constraints_v1.surface_commit.apply_pending"
  xml := anchor Kind.lock.interface "request/set_region"
    "The new lock region is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool (fun (w, surface) => w.data.slots.entries.any fun (_, child) =>
    child.slot.1 == surface && (child.nextRegion.isSome || child.nextHint.isSome))
  effect c := c.1.withData (c.1.data.commit c.2)

def surfaceRetiresWaitingLock : Clause (ConstraintWorld × Id) ConstraintWorld where
  id := "zwp_locked_pointer_v1.surface_destroy.retire_waiting"
  xml := anchor Kind.lock.interface "description"
    "If the surface the lock was requested on is destroyed and the lock is not yet activated, the wp_locked_pointer object is now defunct and must be destroyed."
  phase := .effect
  guard := Guard.ofBool (fun (w, surface) => w.data.slots.entries.any fun (_, child) =>
    child.slot.1 == surface && child.kind == .lock && child.phase == .waiting)
  effect c := c.1.withData (c.1.data.detach c.2)

def rules : Rules Data Op := fun state id obj action => do
  let w := state.world
  if obj.iface == managerInterface then
    match action with
    | .core .destroy => return Decision.ofClause retireManager (w, id)
    | .protocol (.create kind child surface pointer region lifetime) =>
      if !w.fresh child then return badObject
      if (w.surface surface).isNone then return badObject
      if !(w.get pointer).any (fun entry => entry.iface == "wl_pointer") then return badObject
      let some seat := w.data.pointerSeat pointer |
        return .gap {name := "pointerConstraints.missingPointerSeat"}
      let some region := w.data.region region |
        return .gap {name := "pointerConstraints.missingRegionRevision"}
      return createDecision ⟨w, id, child, kind, (surface, seat), pointer, region, lifetime⟩
    | _ => none
  else if obj.iface == Kind.lock.interface || obj.iface == Kind.confine.interface then
    let child ← w.data.get id
    let c := Child.mk w id child
    match action with
    | .core .destroy =>
      return Decision.ofClause (if child.kind == .lock then retireLock else retireConfinement) c
    | .protocol (.setRegion region) =>
      if updateEnded.test c then return Decision.ofClause updateEnded c
      let some region := w.data.region region |
        return .gap {name := "pointerConstraints.missingRegionRevision"}
      return Decision.ofClause (if child.kind == .lock then setLockRegion else setConfineRegion) (c, region)
    | .protocol (.setHint point) =>
      if child.kind != .lock then return badMethod
      if updateEnded.test c then return Decision.ofClause updateEnded c
      return Decision.ofClause setHint (c, point)
    | _ => none
  else none

inductive Signal where
  | activate | deactivate
  deriving Repr, BEq, DecidableEq

structure Observation where
  child : Constraint
  signal : Signal
  surfaceLive : Bool

def lockActivated : Clause Observation Signal where
  id := "zwp_locked_pointer_v1.locked.activate"
  xml := anchor Kind.lock.interface "event/locked"
    "Notification that the pointer lock of the seat's pointer is activated."
  phase := .state
  guard := Guard.ofBool (fun c =>
    c.child.kind == .lock && c.signal == .activate && c.child.phase == .waiting && c.surfaceLive)
  effect _ := .activate

def confinementActivated : Clause Observation Signal where
  id := "zwp_confined_pointer_v1.confined.activate"
  xml := anchor Kind.confine.interface "event/confined"
    "Notification that the pointer confinement of the seat's pointer is activated."
  phase := .state
  guard := Guard.ofBool (fun c =>
    c.child.kind == .confine && c.signal == .activate && c.child.phase == .waiting && c.surfaceLive)
  effect _ := .activate

def lockDeactivated : Clause Observation Signal where
  id := "zwp_locked_pointer_v1.unlocked.deactivate"
  xml := anchor Kind.lock.interface "event/unlocked"
    "Notification that the pointer lock of the seat's pointer is no longer active."
  phase := .state
  guard := Guard.ofBool (fun c =>
    c.child.kind == .lock && c.signal == .deactivate &&
      (c.child.phase == .active || c.child.phase == .detachedActive))
  effect _ := .deactivate

def confinementDeactivated : Clause Observation Signal where
  id := "zwp_confined_pointer_v1.unconfined.deactivate"
  xml := anchor Kind.confine.interface "event/unconfined"
    "Notification that the pointer confinement of the seat's pointer is no longer active."
  phase := .state
  guard := Guard.ofBool (fun c =>
    c.child.kind == .confine && c.signal == .deactivate &&
      (c.child.phase == .active || c.child.phase == .detachedActive))
  effect _ := .deactivate

def observeSignal (w : ConstraintWorld) (id : Id) (kind : Kind) (signal : Signal) :
    Except String (ConstraintWorld × String) := do
  let some child := w.data.get id | throw "pointerConstraints.unresolvedEventReceiver"
  if child.kind != kind then throw "pointerConstraints.eventKind"
  let context : Observation := ⟨child, signal, (w.surface child.slot.1).isSome⟩
  let selected := Clause.active [lockActivated, confinementActivated,
    lockDeactivated, confinementDeactivated] .state [] context
  let [clause] := selected | throw "pointerConstraints.eventPhase"
  let update (c : Constraint) :=
    let transition := clause.effect context
    let phase := match transition with
      | .activate => c.phase.activate
      | .deactivate => c.phase.deactivate c.lifetime
    let ambiguous := transition == .deactivate && c.kind == .confine &&
      c.phase == .active && c.lifetime == .persistent
    {c with phase, confineReactivationAmbiguous := ambiguous}
  let slots := w.data.slots.edit id update (fun _ => rfl) (by
    intro c stays
    cases transition : clause.effect context <;> cases phase : c.phase <;>
      cases lifetime : c.lifetime <;>
      simp_all [update, Phase.activate, Phase.deactivate, Phase.reserving])
  return (w.withData {w.data with slots}, clause.id)

def Data.hasActiveLock (d : Data) (seat : Id) : Bool :=
  d.slots.entries.any (fun (_, c) =>
    c.slot.2 == seat && c.kind == .lock && c.phase == .active)

def lockBlocksMotion : Clause (ConstraintWorld × Id) String where
  id := "zwp_locked_pointer_v1.locked.blocks_motion"
  xml := anchor Kind.lock.interface "description"
    "While the lock of this object is active, the wl_pointer objects of the associated seat will not emit any wl_pointer.motion events."
  phase := .state
  guard := Guard.ofBool (fun (w, pointer) => (w.data.pointerSeat pointer).any w.data.hasActiveLock)
  effect _ := "pointerConstraints.motionWhileLocked"

end Wayland.PointerConstraints
