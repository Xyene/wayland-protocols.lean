import Wayland.Core
import Wayland.Wire.Fixes

namespace Wayland.Fixes

open Wire

def interface := "wl_fixes"
def registryInterface := "wl_registry"
def displayInterface := "wl_display"

structure Data where
  versions : List (Id × Nat) := []
  removals : List Nat := []
  acknowledged : List Nat := []

abbrev FWorld := World Data
abbrev FState := State Data

inductive Op where
  | destroyRegistry (registry : Option Id) (notice : Option (Id × Nat))
  | acknowledge (registry : Option Id) (name : Nat) (availableForAck : Bool)
  deriving Repr

private def xml (iface element quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", iface, element, quote⟩

structure Binding where
  world : FWorld
  object : Id
  version : Nat

def bindFixes : Clause Binding (Decision Data) where
  id := "wl_fixes.bind.version"
  xml := xml interface "description"
    "This global fixes problems with other core-protocol interfaces that cannot be fixed in these interfaces themselves."
  phase := .receiver
  guard := Guard.ofDecidable fun c => 0 < c.version ∧ c.version ≤ wl_fixes.version
  effect c := .accept ((c.world.put c.object (.foreign interface)).withData
    {c.world.data with versions := (c.object, c.version) :: c.world.data.versions})

def bindVersionUnsupported : Clause (Nat × Nat) (Decision Data) where
  id := "wl_fixes.bind.unsupported_version"
  xml := xml registryInterface "event/global"
    "The event notifies the client that a global object with the given name is now available, and it implements the given version of the given interface."
  phase := .receiver
  guard := Guard.ofDecidable fun (version, offered) => version = 0 ∨ offered < version
  effect _ := .gap {name := "fixes.unsupportedBindVersion", requiresError := true}

def destroyFixes : Clause (FWorld × Id) (Decision Data) where
  id := "wl_fixes.destroy.retire"
  xml := xml interface "request/destroy/description@summary" "destroys this object"
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept ((w.kill id).withData
    {w.data with versions := w.data.versions.filter (·.1 != id)})

def liveRegistry (w : FWorld) (registry : Option Id) : Bool :=
  registry.any fun id => (w.get id).any (·.iface == registryInterface)

structure RegistryArgument where
  world : FWorld
  registry : Option Id

def invalidRegistry : Clause RegistryArgument (Decision Data) where
  id := "wl_fixes.registry.invalid_argument"
  xml := xml displayInterface "enum/error/entry/invalid_method"
    "method doesn't exist on the specified interface or malformed request"
  phase := .arguments
  guard := Guard.ofBool fun c => !liveRegistry c.world c.registry
  effect c := err c.world.displayId displayInterface (if c.registry.any c.world.dead.contains then 0 else 1)

structure RegistryDestruction where
  world : FWorld
  registry : Id
  notice : Option (Id × Nat)

def deleteNotice (receiver wireId : Nat) : Event :=
  {messages := [⟨receiver, displayInterface, "delete_id", [(0, Lean.toJson wireId)]⟩],
   description := "destroyed registry wire ID can be reclaimed"}

def destroyRegistry : Clause RegistryDestruction (Decision Data) where
  id := "wl_fixes.destroy_registry.retire_registry"
  xml := xml interface "request/destroy_registry" "This request destroys a wl_registry object."
  phase := .effect
  guard := Guard.ofBool fun c => liveRegistry c.world (some c.registry)
  effect c :=
    let owed := c.notice.toList.map fun (display, wireId) => deleteNotice display wireId
    .accept (c.world.kill c.registry) owed

structure Acknowledgment where
  world : FWorld
  fixes : Id
  registry : Option Id
  name : Nat
  availableForAck : Bool

def ackSupported (c : Acknowledgment) : Bool :=
  (c.world.data.versions.lookup c.fixes).any (· ≥ 2)

def ackBeforeVersion : Clause Acknowledgment (Decision Data) where
  id := "wl_fixes.ack_global_remove.version"
  xml := xml displayInterface "enum/error/entry/invalid_method"
    "method doesn't exist on the specified interface or malformed request"
  phase := .receiver
  guard := Guard.ofBool fun c => !ackSupported c
  effect c := err c.world.displayId displayInterface 1

def earlyAck : Clause Acknowledgment (Decision Data) where
  id := "wl_fixes.ack_global_remove.without_notice"
  xml := xml interface "request/ack_global_remove"
    "The client must call the wl_fixes.ack_global_remove() request in response to a wl_registry.global_remove() event even if it did not bind the corresponding global."
  phase := .state
  guard := Guard.ofBool fun c => c.availableForAck && !c.world.data.removals.contains c.name
  effect _ := .gap {name := "fixes.ackBeforeObservedRemoval"}

def invalidAck : Clause Acknowledgment (Decision Data) where
  id := "wl_fixes.ack_global_remove.invalid_ack_remove"
  xml := xml interface "request/ack_global_remove"
    "If no global with the specified name exists or the global is not removed, the wl_fixes.invalid_ack_remove protocol error will be posted."
  phase := .state
  guard := Guard.ofBool fun c => !c.availableForAck
  effect c := err c.fixes interface wl_fixes.Enum_error.invalid_ack_remove.value

def acceptAck : Clause Acknowledgment (Decision Data) where
  id := "wl_fixes.ack_global_remove.acknowledge"
  xml := xml interface "request/ack_global_remove" "Acknowledge the removal of the specified global."
  phase := .state
  guard := Guard.ofBool fun c => c.availableForAck && c.world.data.removals.contains c.name
  effect c := .accept (c.world.withData {c.world.data with
    acknowledged := c.name :: c.world.data.acknowledged.filter (· != c.name)})

def removal : Clause (FWorld × Nat) FWorld where
  id := "wl_registry.global_remove.fixes_acknowledgment"
  xml := xml registryInterface "event/global_remove"
    "This event notifies the client that the global identified by name is no longer available."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, name) => w.withData {w.data with
    removals := name :: w.data.removals.filter (· != name)}

def acknowledge (c : Acknowledgment) : Decision Data :=
  let argument : RegistryArgument := ⟨c.world, c.registry⟩
  if ackBeforeVersion.test c then Decision.ofClause ackBeforeVersion c
  else if invalidRegistry.test argument then Decision.ofClause invalidRegistry argument
  else if invalidAck.test c then Decision.ofClause invalidAck c
  else if earlyAck.test c then Decision.ofClause earlyAck c
  else Decision.ofClause acceptAck c

def rules : Rules Data Op := fun s id obj action =>
  if obj.iface != interface then none else
  let w := s.world
  some <| match action with
  | .core (.bind _ version) =>
    let binding : Binding := ⟨w, id, version⟩
    if bindFixes.test binding then Decision.ofClause bindFixes binding
    else Decision.ofClause bindVersionUnsupported (version, wl_fixes.version)
  | .core .destroy => Decision.ofClause destroyFixes (w, id)
  | .protocol (.destroyRegistry registry notice) =>
    let argument : RegistryArgument := ⟨w, registry⟩
    if invalidRegistry.test argument then Decision.ofClause invalidRegistry argument
    else match registry with
      | some registry => Decision.ofClause destroyRegistry ⟨w, registry, notice⟩
      | none => badMethod
  | .protocol (.acknowledge registry name available) => acknowledge ⟨w, id, registry, name, available⟩
  | _ => badMethod

def step := Wayland.step rules

end Wayland.Fixes
