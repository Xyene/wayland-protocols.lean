import Wayland.Core
import Wayland.Wire.KeyboardShortcutsInhibit

namespace Wayland.KeyboardShortcutsInhibit

def managerInterface := "zwp_keyboard_shortcuts_inhibit_manager_v1"
def inhibitorInterface := "zwp_keyboard_shortcuts_inhibitor_v1"

def interfaces : List String := [managerInterface, inhibitorInterface]

-- The association uses a core surface incarnation and the underlying seat key.
-- Destroying one wl_seat binding does not destroy the physical seat.
structure Pair where
  surface : Id
  seat : Id
  deriving BEq, DecidableEq, ReflBEq, LawfulBEq, Repr

inductive Authorization where
  | granted
  | withdrawn
  deriving BEq, DecidableEq, ReflBEq, LawfulBEq, Repr

structure Data where
  associations : List (Id × Pair) := []
  distinctObjects : (associations.map Prod.fst).Nodup := by simp
  distinctPairs : (associations.map Prod.snd).Nodup := by simp
  authorization : Id → Option Authorization := fun _ => none

def Data.pairOf (d : Data) (inhibitor : Id) : Option Pair :=
  d.associations.lookup inhibitor

def Data.hasPair (d : Data) (pair : Pair) : Bool :=
  d.associations.any (·.2 == pair)

private theorem absentFromProjection [BEq β] [LawfulBEq β]
    {entries : List α} {project : α → β} {key : β}
    (unused : entries.any (fun entry => project entry == key) = false) :
    key ∉ entries.map project := by
  intro present
  obtain ⟨entry, contained, projected⟩ := List.mem_map.mp present
  have used : entries.any (fun entry => project entry == key) = true :=
    List.any_eq_true.mpr ⟨entry, contained, by simp [projected]⟩
  simp only [unused] at used
  contradiction

def Data.associate (d : Data) (inhibitor : Id) (pair : Pair)
    (objectFree : (d.associations.any (·.1 == inhibitor)) = false)
    (pairFree : d.hasPair pair = false) : Data :=
  {d with
    associations := (inhibitor, pair) :: d.associations
    distinctObjects := List.nodup_cons.mpr ⟨absentFromProjection objectFree, d.distinctObjects⟩
    distinctPairs := List.nodup_cons.mpr ⟨absentFromProjection pairFree, d.distinctPairs⟩
    authorization := fun id => if id = inhibitor then none else d.authorization id}

def Data.detach (d : Data) (inhibitor : Id) : Data :=
  let keep := fun entry : Id × Pair => entry.1 != inhibitor
  let sub := List.filter_sublist (p := keep) (l := d.associations)
  {d with
    associations := d.associations.filter keep
    distinctObjects := d.distinctObjects.sublist (sub.map Prod.fst)
    distinctPairs := d.distinctPairs.sublist (sub.map Prod.snd)
    authorization := fun id => if id = inhibitor then none else d.authorization id}

def Data.authorize (d : Data) (inhibitor : Id) (choice : Authorization) : Data :=
  {d with authorization := fun id =>
    if id = inhibitor then some choice else d.authorization id}

inductive Op where
  | inhibit (newId surface seatBinding : Id)
  deriving BEq, Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/keyboard-shortcuts-inhibit/keyboard-shortcuts-inhibit-unstable-v1.xml",
    iface, element, quote⟩

structure Construction where
  world : World Data
  manager : Id
  inhibitor : Id
  pair : Pair
  objectFree : world.data.associations.any (·.1 == inhibitor) = false

def duplicateInhibitor : Clause Construction (Decision Data) where
  id := "zwp_keyboard_shortcuts_inhibit_manager_v1.inhibit_shortcuts.already_inhibited"
  xml := anchor managerInterface "request/inhibit_shortcuts"
    "If shortcuts are already inhibited for the specified seat and surface, a protocol error \"already_inhibited\" is raised by the compositor."
  phase := .state
  guard := Guard.ofBool (fun c => c.world.data.hasPair c.pair)
  effect c := err c.manager managerInterface
    Wire.zwp_keyboard_shortcuts_inhibit_manager_v1.Enum_error.already_inhibited.value

def createInhibitor : Clause Construction (Decision Data) where
  id := "zwp_keyboard_shortcuts_inhibit_manager_v1.inhibit_shortcuts.associate"
  xml := anchor managerInterface "request/inhibit_shortcuts"
    "Create a new keyboard shortcuts inhibitor object associated with the given surface for the given seat."
  phase := .state
  guard := Guard.ofBool (fun c => !c.world.data.hasPair c.pair)
  effect c :=
    if free : c.world.data.hasPair c.pair = false then
      let data := c.world.data.associate c.inhibitor c.pair c.objectFree free
      .accept ((c.world.put c.inhibitor (.foreign inhibitorInterface)).withData data)
    else badObject

def destroyManager : Clause (World Data × Id) (Decision Data) where
  id := "zwp_keyboard_shortcuts_inhibit_manager_v1.destroy.retire_manager"
  xml := anchor managerInterface "request/destroy" "Destroy the keyboard shortcuts inhibitor manager."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

def destroyInhibitor : Clause (World Data × Id) (Decision Data) where
  id := "zwp_keyboard_shortcuts_inhibitor_v1.destroy.detach"
  xml := anchor inhibitorInterface "request/destroy"
    "Remove the keyboard shortcuts inhibitor from the associated wl_surface."
  phase := .effect
  guard := Guard.ofBool (fun c => (c.1.data.pairOf c.2).isSome)
  effect c := .accept ((c.1.kill c.2).withData (c.1.data.detach c.2))

def rules : Rules Data Op := fun s id object action =>
  match object, action with
  | .foreign "zwp_keyboard_shortcuts_inhibit_manager_v1", .protocol (.inhibit fresh surface seatBinding) =>
    match s.world.seatKey seatBinding with
    | none => some badObject
    | some seat =>
      if (s.world.surface surface).isNone || !s.world.fresh fresh then some badObject
      else if free : s.world.data.associations.any (·.1 == fresh) = false then
        let context : Construction := ⟨s.world, id, fresh, ⟨surface, seat⟩, free⟩
        match Clause.active [duplicateInhibitor, createInhibitor] .state [] context with
        | [clause] => some (Decision.ofClause clause context)
        | _ => some (.gap {name := "keyboardShortcutsInhibit.constructorOverlap"})
      else some badObject
  | .foreign "zwp_keyboard_shortcuts_inhibit_manager_v1", .core .destroy =>
    some (Decision.ofClause destroyManager (s.world, id))
  | .foreign "zwp_keyboard_shortcuts_inhibitor_v1", .core .destroy =>
    let context := (s.world, id)
    if destroyInhibitor.test context then some (Decision.ofClause destroyInhibitor context)
    else some badObject
  | _, _ => none

abbrev Notice := Wire.zwp_keyboard_shortcuts_inhibitor_v1.Event

structure Observation where
  world : World Data
  inhibitor : Id
  notice : Notice

def Observation.liveAssociation (c : Observation) : Bool :=
  c.world.liveRecipient ⟨c.inhibitor, inhibitorInterface, "", []⟩ &&
    (c.world.data.pairOf c.inhibitor).any (fun pair => (c.world.surface pair.surface).isSome)

def Observation.isActive (c : Observation) : Bool :=
  match c.notice with
  | .active => true
  | .inactive => false

-- Both decisions are available to the compositor. A request alone never
-- installs authorization, and the latest notification is not focus evidence.
def grant : Clause Observation (World Data) where
  id := "zwp_keyboard_shortcuts_inhibitor_v1.active.grant"
  xml := anchor inhibitorInterface "event/active"
    "The compositor sends this event every time compositor shortcuts are inhibited on behalf of the surface."
  phase := .effect
  guard := Guard.ofBool (fun c => c.isActive && c.liveAssociation)
  effect c := c.world.withData (c.world.data.authorize c.inhibitor .granted)

def withdraw : Clause Observation (World Data) where
  id := "zwp_keyboard_shortcuts_inhibitor_v1.inactive.withdraw"
  xml := anchor inhibitorInterface "event/inactive"
    "This event indicates that the shortcuts inhibitor is inactive, normal shortcuts processing is restored by the compositor."
  phase := .effect
  guard := Guard.ofBool (fun c => !c.isActive && c.liveAssociation)
  effect c := c.world.withData (c.world.data.authorize c.inhibitor .withdrawn)

def noticeClause : Notice → Clause Observation (World Data)
  | .active => grant
  | .inactive => withdraw

def observationClause (c : Observation) : Option (Clause Observation (World Data)) :=
  let clause := noticeClause c.notice
  if clause.test c then some clause else none

def observeNotice (c : Observation) : Option (World Data) :=
  (observationClause c).map (·.effect c)

-- Relevance changes silently on unmap, destruction and loss of focus.
-- This query records only what is effective in the observed core projection.
def confirmedEffective (s : State Data) (inhibitor : Id) : Bool :=
  s.world.liveRecipient ⟨inhibitor, inhibitorInterface, "", []⟩ &&
    s.world.data.authorization inhibitor == some .granted &&
    (s.world.data.pairOf inhibitor).any (fun pair =>
      s.world.focusable pair.surface &&
        s.input.focused pair.seat .keyboard == some pair.surface)

end Wayland.KeyboardShortcutsInhibit
