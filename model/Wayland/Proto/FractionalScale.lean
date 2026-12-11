import Wayland.Core
import Wayland.Wire.SurfaceTiming

namespace Wayland.FractionalScale

def managerInterface := "wp_fractional_scale_manager_v1"
def scaleInterface := "wp_fractional_scale_v1"

def interfaces : List String := [managerInterface, scaleInterface]

-- A scale is an add-on, independent of the surface's role and its manager's
-- lifetime. The recommendation is stored as an exact numerator over 120.
structure Data where
  associations : List (Id × Id) := [] -- scale object, surface
  distinctObjects : (associations.map Prod.fst).Nodup := by simp
  distinctSurfaces : (associations.map Prod.snd).Nodup := by simp
  preferredNumerator : Id → Option Nat := fun _ => none

def scaleDenominator : Nat := 120

def Data.preferredRatio (data : Data) (object : Id) : Option (Nat × Nat) :=
  (data.preferredNumerator object).map (·, scaleDenominator)

def Data.surfaceOf (data : Data) (object : Id) : Option Id :=
  data.associations.lookup object

def Data.hasSurface (data : Data) (surface : Id) : Bool :=
  data.associations.any (·.2 == surface)

def Data.hasObject (data : Data) (object : Id) : Bool :=
  data.associations.any (·.1 == object)

private theorem absentFromProjection {entries : List (Id × Id)} {project : Id × Id → Id}
    {key : Id} (unused : entries.any (fun p => project p == key) = false) :
    key ∉ entries.map project := by
  intro present
  obtain ⟨p, contained, projected⟩ := List.mem_map.mp present
  have used : entries.any (fun p => project p == key) = true :=
    List.any_eq_true.mpr ⟨p, contained, by simp [projected]⟩
  simp only [unused] at used
  contradiction

def Data.associate (data : Data) (object surface : Id)
    (objectFree : data.hasObject object = false) (surfaceFree : data.hasSurface surface = false) :
    Data :=
  { data with
    associations := (object, surface) :: data.associations
    distinctObjects := List.nodup_cons.mpr ⟨absentFromProjection objectFree, data.distinctObjects⟩
    distinctSurfaces := List.nodup_cons.mpr ⟨absentFromProjection surfaceFree, data.distinctSurfaces⟩
    preferredNumerator := fun id => if id = object then none else data.preferredNumerator id }

def Data.detach (data : Data) (object : Id) : Data :=
  let kept := data.associations.filter (·.1 != object)
  let sub := List.filter_sublist (p := fun entry : Id × Id => entry.1 != object) (l := data.associations)
  { associations := kept
    distinctObjects := data.distinctObjects.sublist (sub.map Prod.fst)
    distinctSurfaces := data.distinctSurfaces.sublist (sub.map Prod.snd)
    preferredNumerator := fun id => if id = object then none else data.preferredNumerator id }

inductive Op where
  | get (object surface : Id)
  deriving Repr, BEq

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/fractional-scale/fractional-scale-v1.xml", iface, element, quote⟩

structure Construction where
  world : World Data
  manager : Id
  object : Id
  surface : Id
  objectFree : world.data.hasObject object = false

def duplicateScale : Clause Construction (Decision Data) where
  id := "wp_fractional_scale_manager_v1.get_fractional_scale.fractional_scale_exists"
  xml := anchor managerInterface "request/get_fractional_scale"
    "If the given wl_surface already has a wp_fractional_scale_v1 object associated, the fractional_scale_exists protocol error is raised."
  phase := .state
  guard := Guard.ofBool (fun c => c.world.data.hasSurface c.surface)
  effect c := err c.manager managerInterface
    Wire.wp_fractional_scale_manager_v1.Enum_error.fractional_scale_exists.value

def createScale : Clause Construction (Decision Data) where
  id := "wp_fractional_scale_manager_v1.get_fractional_scale.associate"
  xml := anchor managerInterface "request/get_fractional_scale"
    "Create an add-on object for the wl_surface to let the compositor request fractional scales."
  phase := .state
  guard := Guard.ofBool (fun c => !c.world.data.hasSurface c.surface)
  effect c :=
    if surfaceFree : c.world.data.hasSurface c.surface = false then
      let data := c.world.data.associate c.object c.surface c.objectFree surfaceFree
      .accept ((c.world.put c.object (.foreign scaleInterface)).withData data)
    else badObject

def destroyManager : Clause (World Data × Id) (Decision Data) where
  id := "wp_fractional_scale_manager_v1.destroy.keep_children"
  xml := anchor managerInterface "request/destroy"
    "This does not affect any other objects, wp_fractional_scale_v1 objects included."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

def destroyScale : Clause (World Data × Id) (Decision Data) where
  id := "wp_fractional_scale_v1.destroy.detach"
  xml := anchor scaleInterface "request/destroy"
    "Destroy the fractional scale object. When this object is destroyed, preferred_scale events will no longer be sent."
  phase := .effect
  guard := Guard.ofBool (fun c => (c.1.data.surfaceOf c.2).isSome)
  effect c := .accept ((c.1.kill c.2).withData (c.1.data.detach c.2))

def rules : Rules Data Op := fun s id object action =>
  match object, action with
  | .foreign "wp_fractional_scale_manager_v1", .protocol (.get fresh surface) =>
    if (s.world.surface surface).isNone || !s.world.fresh fresh then some badObject
    else if free : s.world.data.hasObject fresh = false then
      let context : Construction := ⟨s.world, id, fresh, surface, free⟩
      let enabled := Clause.active [duplicateScale, createScale] .state [] context
      enabled.head?.map (Decision.ofClause · context)
    else some badObject
  | .foreign "wp_fractional_scale_manager_v1", .core .destroy =>
    some (Decision.ofClause destroyManager (s.world, id))
  | .foreign "wp_fractional_scale_v1", .core .destroy =>
    let context := (s.world, id)
    if destroyScale.test context then some (Decision.ofClause destroyScale context)
    else some badObject
  | _, _ => none

structure Preference where
  world : World Data
  object : Id
  numerator : Nat

def preferredScale : Clause Preference (World Data) where
  id := "wp_fractional_scale_v1.preferred_scale.suggestion"
  xml := anchor scaleInterface "event/preferred_scale"
    "The sent scale is the numerator of a fraction with a denominator of 120."
  phase := .effect
  guard := Guard.ofBool fun c =>
    c.world.liveRecipient ⟨c.object, scaleInterface, "preferred_scale", []⟩ &&
      (c.world.data.surfaceOf c.object).any (fun surface => (c.world.surface surface).isSome)
  effect c :=
    let data := c.world.data
    c.world.withData {data with preferredNumerator := fun id =>
      if id = c.object then some c.numerator else data.preferredNumerator id}

def observePreferred (context : Preference) : Option (World Data) :=
  if preferredScale.test context then some (preferredScale.effect context) else none

end Wayland.FractionalScale
