import Wayland.Core
import Wayland.Wire.IdleInhibit

namespace Wayland.IdleInhibit

def managerInterface := "zwp_idle_inhibit_manager_v1"
def inhibitorInterface := "zwp_idle_inhibitor_v1"
def interfaces := [managerInterface, inhibitorInterface]

structure Data where
  surfaces : List (Id × Id) := []

abbrev InhibitWorld := World Data
abbrev InhibitState := State Data

inductive Op where
  | create (inhibitor surface : Id)
  deriving Repr, BEq

private def anchor (interface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml",
    interface, element, quote⟩

structure Binding where
  world : InhibitWorld
  manager : Id
  version : Nat

def bindManager : Clause Binding (Decision Data) where
  id := "zwp_idle_inhibit_manager_v1.bind.manager"
  xml := anchor managerInterface "description"
    "The client binds the idle manager globally, then creates idle-inhibitor objects for each surface."
  phase := .receiver
  guard := Guard.ofDecidable (fun c => c.version = Wire.zwp_idle_inhibit_manager_v1.version)
  effect c := .accept (c.world.put c.manager (.foreign managerInterface))

structure Construction where
  world : InhibitWorld
  inhibitor : Id
  surface : Id

def createInhibitor : Clause Construction (Decision Data) where
  id := "zwp_idle_inhibit_manager_v1.create_inhibitor.associate"
  xml := anchor managerInterface "request/create_inhibitor"
    "Create a new inhibitor object associated with the given surface."
  phase := .arguments
  guard := Guard.ofBool (fun c => c.world.fresh c.inhibitor && (c.world.surface c.surface).isSome)
  effect c :=
    .accept ((c.world.put c.inhibitor (.foreign inhibitorInterface)).withData
      {surfaces := (c.inhibitor, c.surface) :: c.world.data.surfaces.filter (·.1 != c.inhibitor)})

def destroyManager : Clause (InhibitWorld × Id) (Decision Data) where
  id := "zwp_idle_inhibit_manager_v1.destroy.retire_manager"
  xml := anchor managerInterface "request/destroy" "Destroy the inhibit manager."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

def destroyInhibitor : Clause (InhibitWorld × Id) (Decision Data) where
  id := "zwp_idle_inhibitor_v1.destroy.remove_effect"
  xml := anchor inhibitorInterface "request/destroy"
    "Remove the inhibitor effect from the associated wl_surface."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData
    {surfaces := c.1.data.surfaces.filter (·.1 != c.2)})

def rules : Rules Data Op := fun s id obj action =>
  if obj.iface == managerInterface then
    match action with
    | .core (.bind _ version) =>
      let binding : Binding := ⟨s.world, id, version⟩
      some (if bindManager.test binding then Decision.ofClause bindManager binding
        else .gap {name := "idleInhibit.unsupportedBindVersion"})
    | .core .destroy => some (Decision.ofClause destroyManager (s.world, id))
    | .protocol (.create inhibitor surface) =>
      let construction : Construction := ⟨s.world, inhibitor, surface⟩
      some (if createInhibitor.test construction then Decision.ofClause createInhibitor construction
        else badObject)
    | _ => some badMethod
  else if obj.iface == inhibitorInterface then
    match action with
    | .core .destroy => some (Decision.ofClause destroyInhibitor (s.world, id))
    | _ => some badMethod
  else none

def step := Wayland.step rules

def associatedSurface (w : InhibitWorld) (inhibitor : Id) : Option Id := do
  let obj ← w.get inhibitor
  if obj.iface == inhibitorInterface then w.data.surfaces.lookup inhibitor else none

def surfaceLive (w : InhibitWorld) (inhibitor : Id) : Bool :=
  (associatedSurface w inhibitor).any fun surface => (w.surface surface).isSome

def surfaceRetired (w : InhibitWorld) (inhibitor : Id) : Bool :=
  (associatedSurface w inhibitor).isSome && !surfaceLive w inhibitor

-- These facts describe the compositor's environment. The create request and
-- roundtrips do not themselves observe visibility or an idle cycle.
structure Environment where
  visible : Id → Id → Bool
  alreadyIdle : Id → Bool
  deidledSinceCreation : Id → Bool

structure Inhibition where
  world : InhibitWorld
  inhibitor : Id
  output : Id
  environment : Environment

def Inhibition.visible (c : Inhibition) : Bool :=
  (associatedSurface c.world c.inhibitor).any fun surface => c.environment.visible surface c.output

def Inhibition.waitsForDeidle (c : Inhibition) : Bool :=
  c.environment.alreadyIdle c.inhibitor && !c.environment.deidledSinceCreation c.inhibitor

def surfaceDestroyed : Clause Inhibition Bool where
  id := "zwp_idle_inhibitor_v1.effect.destroyed_surface"
  xml := anchor inhibitorInterface "description"
    "If the surface is destroyed, unmapped, becomes occluded, loses visibility, or otherwise becomes not visually relevant for the user, the idle inhibitor will not be honored by the compositor; if the surface subsequently regains visibility the inhibitor takes effect once again."
  phase := .state
  guard := Guard.ofBool (fun c => surfaceRetired c.world c.inhibitor)
  effect _ := false

def surfaceHidden : Clause Inhibition Bool where
  id := "zwp_idle_inhibitor_v1.effect.hidden_surface"
  xml := surfaceDestroyed.xml
  phase := .state
  guard := Guard.ofBool (fun c => surfaceLive c.world c.inhibitor && !c.visible)
  effect _ := false

def establishedWhileIdle : Clause Inhibition Bool where
  id := "zwp_idle_inhibitor_v1.effect.preexisting_idle_cycle"
  xml := anchor inhibitorInterface "description"
    "Likewise, the inhibitor isn't honored if the system was already idled at the time the inhibitor was established, although if the system later de-idles and re-idles the inhibitor will take effect."
  phase := .state
  guard := Guard.ofBool (fun c => surfaceLive c.world c.inhibitor && c.waitsForDeidle)
  effect _ := false

def eligibleInhibits : Clause Inhibition Bool where
  id := "zwp_idle_inhibitor_v1.effect.honor_visible_surface"
  xml := anchor inhibitorInterface "description"
    "An idle inhibitor prevents the output that the associated surface is visible on from being set to a state where it is not visually usable due to lack of user interaction (e.g. blanked, dimmed, locked, set to power save, etc.)"
  phase := .state
  guard := Guard.ofBool (fun c => surfaceLive c.world c.inhibitor && c.visible && !c.waitsForDeidle)
  effect _ := true

def inhibitionClauses := [surfaceDestroyed, surfaceHidden, establishedWhileIdle, eligibleInhibits]

def inhibitsIdle (c : Inhibition) : Bool :=
  (Clause.effects inhibitionClauses .state c).contains true

def outputInhibited (w : InhibitWorld) (output : Id) (environment : Environment) : Bool :=
  w.data.surfaces.any fun entry => inhibitsIdle ⟨w, entry.1, output, environment⟩

end Wayland.IdleInhibit
