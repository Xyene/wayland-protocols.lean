import Wayland.Core
import Wayland.Wire.AlphaModifier

namespace Wayland.AlphaModifier

def managerInterface := "wp_alpha_modifier_v1"
def modifierInterface := "wp_alpha_modifier_surface_v1"
def interfaces : List String := [managerInterface, modifierInterface]
def defaultMultiplier : Nat := 4294967295

structure Data where
  associations : List (Id × Id) := []
  distinctObjects : (associations.map Prod.fst).Nodup := by simp
  distinctSurfaces : (associations.map Prod.snd).Nodup := by simp

def Data.surfaceOf (d : Data) (object : Id) : Option Id :=
  d.associations.lookup object

def Data.hasObject (d : Data) (object : Id) : Bool :=
  d.associations.any (·.1 == object)

def Data.hasSurface (d : Data) (surface : Id) : Bool :=
  d.associations.any (·.2 == surface)

private theorem notInProjection {entries : List (Id × Id)} {project : Id × Id → Id}
    {key : Id} (unused : entries.any (fun p => project p == key) = false) :
    key ∉ entries.map project := by
  intro present
  obtain ⟨p, contained, projected⟩ := List.mem_map.mp present
  have used : entries.any (fun p => project p == key) = true :=
    List.any_eq_true.mpr ⟨p, contained, by simp [projected]⟩
  simp [unused] at used

def Data.associate (d : Data) (object surface : Id)
    (objectFree : d.hasObject object = false) (surfaceFree : d.hasSurface surface = false) : Data where
  associations := (object, surface) :: d.associations
  distinctObjects := List.nodup_cons.mpr ⟨notInProjection objectFree, d.distinctObjects⟩
  distinctSurfaces := List.nodup_cons.mpr ⟨notInProjection surfaceFree, d.distinctSurfaces⟩

def Data.detach (d : Data) (object : Id) : Data :=
  let remaining := d.associations.filter (·.1 != object)
  let sub := List.filter_sublist (p := fun entry : Id × Id => entry.1 != object) (l := d.associations)
  ⟨remaining, d.distinctObjects.sublist (sub.map Prod.fst), d.distinctSurfaces.sublist (sub.map Prod.snd)⟩

inductive Op where
  | getSurface (object surface : Id)
  | setMultiplier (factor : UInt32)
  deriving Repr

abbrev AWorld := World Data
abbrev AState := State Data
abbrev ADecision := Decision Data

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/alpha-modifier/alpha-modifier-v1.xml", iface, element, quote⟩

structure Construction where
  world : AWorld
  manager : Id
  object : Id
  surface : Id
  objectFree : world.data.hasObject object = false

def duplicate : Clause Construction ADecision where
  id := "wp_alpha_modifier_v1.get_surface.already_constructed"
  xml := anchor managerInterface "request/get_surface"
    "If there is already such an object associated with the wl_surface, the already_constructed error will be raised."
  phase := .state
  guard := Guard.ofBool fun c => c.world.data.hasSurface c.surface
  effect c := err c.manager managerInterface Wire.wp_alpha_modifier_v1.Enum_error.already_constructed.value

def create : Clause Construction ADecision where
  id := "wp_alpha_modifier_v1.get_surface.associate"
  xml := anchor managerInterface "request/get_surface"
    "Create a new alpha modifier surface object associated with the given wl_surface."
  phase := .state
  guard := Guard.ofBool fun c => !c.world.data.hasSurface c.surface
  effect c :=
    if free : c.world.data.hasSurface c.surface = false then
      let data := c.world.data.associate c.object c.surface c.objectFree free
      .accept ((c.world.put c.object (.foreign modifierInterface)).withData data)
    else badObject

def destroyManager : Clause (AWorld × Id) ADecision where
  id := "wp_alpha_modifier_v1.destroy.keep_children"
  xml := anchor managerInterface "request/destroy" "This doesn't destroy objects created with the manager."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, manager) => .accept (w.kill manager)

inductive ModifierRequest where
  | destroy
  | setMultiplier (factor : UInt32)
  deriving DecidableEq

structure ModifierContext where
  world : AWorld
  object : Id
  surface : Id
  request : ModifierRequest

def noSurface : Clause ModifierContext ADecision where
  id := "wp_alpha_modifier_surface_v1.request.no_surface"
  xml := anchor modifierInterface "description"
    "Once the wl_surface is destroyed, all request on this object will raise the no_surface error."
  phase := .state
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isNone
  effect c := err c.object modifierInterface Wire.wp_alpha_modifier_surface_v1.Enum_error.no_surface.value

def effectiveMultiplier (wl : Surface) : Nat :=
  match wl.properties.find? (fun entry => entry.kind == .alphaMultiplier) with
  | some (.alphaMultiplier value) => value
  | _ => defaultMultiplier

def pendingMultiplier (wl : Surface) : Option Nat :=
  match wl.pendingProperties.find? (fun entry => entry.kind == .alphaMultiplier) with
  | some (.alphaMultiplier value) => some value
  | _ => none

def setPending (w : AWorld) (surface : Id) (value : Nat) : AWorld :=
  match w.surface surface with
  | some wl => w.put surface (.surface (wl.setPendingProperty (.alphaMultiplier value)))
  | none => w

def setMultiplier : Clause ModifierContext ADecision where
  id := "wp_alpha_modifier_surface_v1.set_multiplier.pending"
  xml := anchor modifierInterface "request/set_multiplier"
    "The alpha multiplier is double-buffered state, see wl_surface.commit for details."
  phase := .effect
  guard := Guard.ofBool fun c =>
    (c.world.surface c.surface).isSome && (match c.request with | .setMultiplier _ => true | _ => false)
  effect c := match c.request with
    | .setMultiplier factor => .accept (setPending c.world c.surface factor.toNat)
    | .destroy => badMethod

def destroyModifier : Clause ModifierContext ADecision where
  id := "wp_alpha_modifier_surface_v1.destroy.reset_pending"
  xml := anchor modifierInterface "request/destroy"
    "This destroys the object, and is equivalent to set_multiplier with a value of UINT32_MAX, with the same double-buffered semantics as set_multiplier."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isSome && c.request == .destroy
  effect c :=
    let w := (setPending c.world c.surface defaultMultiplier).kill c.object
    .accept (w.withData (w.data.detach c.object))

private def decideModifier (w : AWorld) (object : Id) (op : ModifierRequest) : ADecision :=
  match w.data.surfaceOf object with
  | none => badObject
  | some surface =>
    let c : ModifierContext := ⟨w, object, surface, op⟩
    if noSurface.test c then Decision.ofClause noSurface c
    else ((Clause.active [setMultiplier, destroyModifier] .effect [] c).head?.map
      (Decision.ofClause · c)).getD badMethod

def rules : Rules Data Op := fun s id object action =>
  match object, action with
  | .foreign "wp_alpha_modifier_v1", .protocol (.getSurface object surface) =>
    if (s.world.surface surface).isNone || !s.world.fresh object then some badObject
    else if free : s.world.data.hasObject object = false then
      let c : Construction := ⟨s.world, id, object, surface, free⟩
      (Clause.active [duplicate, create] .state [] c).head?.map (Decision.ofClause · c)
    else some badObject
  | .foreign "wp_alpha_modifier_v1", .core .destroy =>
    some (Decision.ofClause destroyManager (s.world, id))
  | .foreign "wp_alpha_modifier_surface_v1", .core .destroy =>
    some (decideModifier s.world id .destroy)
  | .foreign "wp_alpha_modifier_surface_v1", .protocol (.setMultiplier value) =>
    some (decideModifier s.world id (.setMultiplier value))
  | _, _ => none

end Wayland.AlphaModifier
