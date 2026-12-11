import Wayland.Core
import Wayland.Wire.TearingControl

namespace Wayland.TearingControl

def managerInterface := "wp_tearing_control_manager_v1"
def controlInterface := "wp_tearing_control_v1"
def interfaces : List String := [managerInterface, controlInterface]

def vsync : Nat := Wire.wp_tearing_control_v1.Enum_presentation_hint.vsync.value.toNat
def async : Nat := Wire.wp_tearing_control_v1.Enum_presentation_hint.async.value.toNat

structure Data where
  associations : List (Id × Id) := []
  uniqueControls : (associations.map Prod.fst).Nodup := by simp
  uniqueSurfaces : (associations.map Prod.snd).Nodup := by simp

def Data.surfaceOf (data : Data) (control : Id) : Option Id :=
  data.associations.lookup control

def Data.hasControl (data : Data) (control : Id) : Bool :=
  data.associations.any (·.1 == control)

def Data.hasSurface (data : Data) (surface : Id) : Bool :=
  data.associations.any (·.2 == surface)

private theorem absentFromProjection {entries : List (Id × Id)} {project : Id × Id → Id}
    {key : Id} (unused : entries.any (fun pair => project pair == key) = false) :
    key ∉ entries.map project := by
  intro present
  obtain ⟨entry, member, value⟩ := List.mem_map.mp present
  have used : entries.any (fun pair => project pair == key) = true :=
    List.any_eq_true.mpr ⟨entry, member, by simp [value]⟩
  simp [unused] at used

def Data.associate (data : Data) (control surface : Id)
    (controlFree : data.hasControl control = false) (surfaceFree : data.hasSurface surface = false) :
    Data :=
  { associations := (control, surface) :: data.associations
    uniqueControls := List.nodup_cons.mpr ⟨absentFromProjection controlFree, data.uniqueControls⟩
    uniqueSurfaces := List.nodup_cons.mpr ⟨absentFromProjection surfaceFree, data.uniqueSurfaces⟩ }

def Data.detach (data : Data) (control : Id) : Data :=
  let kept := data.associations.filter (·.1 != control)
  let sub := List.filter_sublist (p := fun entry : Id × Id => entry.1 != control) (l := data.associations)
  ⟨kept, data.uniqueControls.sublist (sub.map Prod.fst), data.uniqueSurfaces.sublist (sub.map Prod.snd)⟩

inductive Op where
  | getControl (control surface : Id)
  | setHint (value : Nat)
  deriving Repr

abbrev TWorld := World Data
abbrev TState := State Data
abbrev TDecision := Decision Data

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/tearing-control/tearing-control-v1.xml", iface, element, quote⟩

structure Construction where
  world : TWorld
  manager : Id
  control : Id
  surface : Id
  controlFree : world.data.hasControl control = false

def duplicate : Clause Construction TDecision where
  id := "wp_tearing_control_manager_v1.get_tearing_control.tearing_control_exists"
  xml := anchor managerInterface "request/get_tearing_control"
    "If the given wl_surface already has a wp_tearing_control_v1 object associated, the tearing_control_exists protocol error is raised."
  phase := .state
  guard := Guard.ofBool fun c => c.world.data.hasSurface c.surface
  effect c := err c.manager managerInterface Wire.wp_tearing_control_manager_v1.Enum_error.tearing_control_exists.value

def associate : Clause Construction TDecision where
  id := "wp_tearing_control_manager_v1.get_tearing_control.associate"
  xml := anchor managerInterface "request/get_tearing_control"
    "Instantiate an interface extension for the given wl_surface to request asynchronous page flips for presentation."
  phase := .state
  guard := Guard.ofBool fun c => !c.world.data.hasSurface c.surface
  effect c :=
    if free : c.world.data.hasSurface c.surface = false then
      .accept ((c.world.put c.control (.foreign controlInterface)).withData
        (c.world.data.associate c.control c.surface c.controlFree free))
    else badObject

def destroyManager : Clause (TWorld × Id) TDecision where
  id := "wp_tearing_control_manager_v1.destroy.keep_children"
  xml := anchor managerInterface "request/destroy"
    "Other objects, including wp_tearing_control_v1 objects created by this factory, are not affected by this request."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (world, manager) => .accept (world.kill manager)

def currentHint (surface : Surface) : Nat :=
  match surface.property .presentationHint with
  | some (.presentationHint value) => value
  | _ => vsync

def pendingHint (surface : Surface) : Option Nat :=
  match surface.pendingProperties.find? (·.kind == .presentationHint) with
  | some (.presentationHint value) => some value
  | _ => none

def setPending (world : TWorld) (surface : Id) (value : Nat) : TWorld :=
  match world.surface surface with
  | some wl => world.put surface (.surface (wl.setPendingProperty (.presentationHint value)))
  | none => world

structure HintRequest where
  world : TWorld
  surface : Id
  value : Nat

def knownHint (value : Nat) : Bool :=
  value == vsync || value == async

def stageHint : Clause HintRequest TDecision where
  id := "wp_tearing_control_v1.set_presentation_hint.pending"
  xml := anchor controlInterface "request/set_presentation_hint"
    "Set the presentation hint for the associated wl_surface. This state is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isSome && knownHint c.value
  effect c := .accept (setPending c.world c.surface c.value)

def unknownHint : Clause HintRequest TDecision where
  id := "wp_tearing_control_v1.set_presentation_hint.unknown_hint"
  xml := anchor controlInterface "enum/presentation_hint"
    "This enum provides information for if submitted frames from the client may be presented with tearing."
  phase := .state
  guard := Guard.ofBool fun c => !knownHint c.value
  effect _ := .gap {name := "tearingControl.unknownHint"}

def inertHint : Clause HintRequest TDecision where
  id := "wp_tearing_control_v1.set_presentation_hint.inert"
  xml := anchor controlInterface "description"
    "If the associated wl_surface is destroyed, this object becomes inert and should be destroyed."
  phase := .state
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isNone
  effect _ := .gap {name := "tearingControl.inertHint"}

def decideHint (c : HintRequest) : TDecision :=
  match Clause.active [unknownHint, inertHint] .state [] c with
  | [gap] => Decision.ofClause gap c
  | [] => if stageHint.test c then Decision.ofClause stageHint c else badMethod
  | gaps => .gap {name := "tearingControl.inertUnknownHint"} (gaps.map (·.id))

structure Destruction where
  world : TWorld
  control : Id
  surface : Id

private def retire (world : TWorld) (control : Id) : TWorld :=
  (world.kill control).withData (world.data.detach control)

def resetHint : Clause Destruction TDecision where
  id := "wp_tearing_control_v1.destroy.reset_pending"
  xml := anchor controlInterface "request/destroy"
    "Destroy this surface tearing object and revert the presentation hint to vsync. The change will be applied on the next wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isSome
  effect c := .accept (retire (setPending c.world c.surface vsync) c.control)

def destroyInert : Clause Destruction TDecision where
  id := "wp_tearing_control_v1.destroy.inert"
  xml := anchor controlInterface "description"
    "If the associated wl_surface is destroyed, this object becomes inert and should be destroyed."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isNone
  effect c := .accept (retire c.world c.control)

def rules : Rules Data Op := fun s id object action =>
  let world := s.world
  match object, action with
  | .foreign "wp_tearing_control_manager_v1", .protocol (.getControl control surface) =>
    if (world.surface surface).isNone || !world.fresh control then some badObject
    else if free : world.data.hasControl control = false then
      let context : Construction := ⟨world, id, control, surface, free⟩
      (Clause.active [duplicate, associate] .state [] context).head?.map (Decision.ofClause · context)
    else some badObject
  | .foreign "wp_tearing_control_manager_v1", .core .destroy =>
    some (Decision.ofClause destroyManager (world, id))
  | .foreign "wp_tearing_control_v1", .core .destroy =>
    some <| match world.data.surfaceOf id with
    | none => badObject
    | some surface =>
      let context : Destruction := ⟨world, id, surface⟩
      ((Clause.active [resetHint, destroyInert] .effect [] context).head?.map
        (Decision.ofClause · context)).getD badObject
  | .foreign "wp_tearing_control_v1", .protocol (.setHint value) =>
    some <| match world.data.surfaceOf id with
    | none => badObject
    | some surface => decideHint ⟨world, surface, value⟩
  | _, _ => none

end Wayland.TearingControl
