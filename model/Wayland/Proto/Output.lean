import Wayland.Core
import Wayland.Wire.Output

namespace Wayland.Output

def outputIface := "wl_output"
def managerIface := "zxdg_output_manager_v1"
def logicalIface := "zxdg_output_v1"
def interfaces := [outputIface, managerIface, logicalIface]

abbrev Point := Int × Int

inductive GlobalRef where
  | registry (name epoch : Nat)
  | binding (object : Id)
  deriving DecidableEq, BEq, Repr

structure Batch (α : Type) where
  pending : α
  published : α
  deriving Repr

def Batch.record (b : Batch α) (batched : Bool) (update : α → α) : Batch α :=
  let pending := update b.pending
  {pending, published := if batched then b.published else pending}

def Batch.publish (b : Batch α) : Batch α :=
  {b with published := b.pending}

structure Geometry where
  position : Point
  physicalSize : Point
  subpixel : Int
  make : String
  model : String
  transform : Int
  deriving Repr

structure Mode where
  size : Point
  refresh : Int
  deriving Repr

structure CoreProperties where
  geometry : Option Geometry := none
  currentMode : Option Mode := none
  scale : Int := 1
  nameReported : Bool := false
  name : Option String := none
  description : Option String := none
  deriving Repr

structure LogicalProperties where
  position : Option Point := none
  size : Option Point := none
  nameReported : Bool := false
  name : Option String := none
  descriptionReported : Bool := false
  description : Option String := none
  deriving Repr

structure Binding where
  version : Nat
  globalRef : GlobalRef
  batch : Batch CoreProperties := ⟨{}, {}⟩
  deriving Repr

structure Logical where
  version : Nat
  source : Id
  globalRef : GlobalRef
  batch : Batch LogicalProperties := ⟨{}, {}⟩
  deriving Repr

structure Data where
  outputs : List (Id × Binding) := []
  managers : List (Id × Nat) := []
  logical : List (Id × Logical) := []
  epochs : List (Nat × Nat) := []
  coreNames : List (GlobalRef × String) := []
  logicalNames : List (GlobalRef × String) := []
  logicalDescriptions : List (GlobalRef × String) := []

abbrev OutputWorld := World Data
abbrev OutputState := State Data

def store [BEq κ] (xs : List (κ × α)) (key : κ) (value : α) : List (κ × α) :=
  (key, value) :: xs.filter (fun (k, _) => k != key)

def Data.epoch (d : Data) (name : Nat) : Nat :=
  (d.epochs.lookup name).getD 0

def Data.present (d : Data) : GlobalRef → Bool
  | .registry name epoch => d.epoch name == epoch
  | .binding _ => true

def learnGlobal (w : OutputWorld) (id : Id) (name : Nat) : OutputWorld :=
  match w.data.outputs.lookup id with
  | none => w
  | some binding =>
    let globalRef := GlobalRef.registry name (w.data.epoch name)
    w.withData {w.data with outputs := store w.data.outputs id {binding with globalRef}}

def removeGlobal (w : OutputWorld) (name : Nat) : OutputWorld :=
  w.withData {w.data with epochs := store w.data.epochs name (w.data.epoch name + 1)}

def Data.nameAllowed (d : Data) (names : List (GlobalRef × String))
    (globalRef : GlobalRef) (name : String) : Bool :=
  match globalRef with
  | .binding _ => true
  | .registry _ _ =>
    (names.lookup globalRef).all (· == name) &&
      names.all fun (other, chosen) =>
        match other with
        | .binding _ => true
        | .registry _ _ => other == globalRef || !d.present other ||
            !d.present globalRef || chosen != name

private def coreAnchor (element quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", outputIface, element, quote⟩

private def xdgAnchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/xdg-output/xdg-output-unstable-v1.xml", iface, element, quote⟩

structure BindContext where
  world : OutputWorld
  object : Id
  version : Nat

def bindOutput : Clause BindContext (Decision Data) where
  id := "wl_output.bind.create"
  xml := coreAnchor "description" "This object is published as global during start up, or when a monitor is hotplugged."
  phase := .receiver
  guard := Guard.ofDecidable (fun c => 0 < c.version ∧ c.version ≤ Wire.wl_output.version)
  effect c :=
    let w := c.world.put c.object (.foreign outputIface)
    .accept (w.withData {w.data with outputs := store w.data.outputs c.object ⟨c.version, .binding c.object, ⟨{}, {}⟩⟩})

def bindManager : Clause BindContext (Decision Data) where
  id := "zxdg_output_manager_v1.bind.create"
  xml := xdgAnchor managerIface "description" "A global factory interface for xdg_output objects."
  phase := .receiver
  guard := Guard.ofDecidable (fun c => 0 < c.version ∧ c.version ≤ Wire.zxdg_output_manager_v1.version)
  effect c :=
    let w := c.world.put c.object (.foreign managerIface)
    .accept (w.withData {w.data with managers := store w.data.managers c.object c.version})

structure Retirement where
  world : OutputWorld
  object : Id

def releaseOutput : Clause Retirement (Decision Data) where
  id := "wl_output.release.retire"
  xml := coreAnchor "request/release" "Using this request a client can tell the server that it is not going to use the output object anymore."
  phase := .state
  guard := Guard.ofBool (fun c => (c.world.data.outputs.lookup c.object).any (fun b => b.version ≥ 3))
  effect c :=
    let w := c.world.kill c.object
    .accept (w.withData {w.data with outputs := w.data.outputs.filter (fun (id, _) => id != c.object)})

def destroyManager : Clause Retirement (Decision Data) where
  id := "zxdg_output_manager_v1.destroy.retire"
  xml := xdgAnchor managerIface "request/destroy" "Any objects already created through this instance are not affected."
  phase := .state
  guard := Guard.ofBool (fun c => (c.world.data.managers.lookup c.object).isSome)
  effect c :=
    let w := c.world.kill c.object
    .accept (w.withData {w.data with managers := w.data.managers.filter (fun (id, _) => id != c.object)})

def destroyLogical : Clause Retirement (Decision Data) where
  id := "zxdg_output_v1.destroy.retire"
  xml := xdgAnchor logicalIface "request/destroy" "Using this request a client can tell the server that it is not going to use the xdg_output object anymore."
  phase := .state
  guard := Guard.ofBool (fun c => (c.world.data.logical.lookup c.object).isSome)
  effect c :=
    let w := c.world.kill c.object
    .accept (w.withData {w.data with logical := w.data.logical.filter (fun (id, _) => id != c.object)})

structure Construction where
  world : OutputWorld
  source : Id
  binding : Binding
  newId : Id
  version : Nat

def createLogical : Clause Construction (Decision Data) where
  id := "zxdg_output_manager_v1.get_xdg_output.create"
  xml := xdgAnchor managerIface "request/get_xdg_output" "This creates a new xdg_output object for the given wl_output."
  phase := .state
  guard := Guard.ofBool fun c =>
    c.world.fresh c.newId && c.world.liveRecipient ⟨c.source, outputIface, "get_xdg_output", []⟩ &&
    c.world.data.present c.binding.globalRef
  effect c :=
    let w := c.world.put c.newId (.foreign logicalIface)
    let child : Logical := ⟨c.version, c.source, c.binding.globalRef, ⟨{}, {}⟩⟩
    .accept (w.withData {w.data with logical := store w.data.logical c.newId child})

inductive Op where
  | getLogical (newId output : Id)
  deriving Repr

def rules : Rules Data Op := fun s id object action => do
  let .foreign iface := object | none
  let w := s.world
  if iface == outputIface then
    match action with
    | .core (.bind _ version) =>
      let c := ⟨w, id, version⟩
      return if bindOutput.test c then Decision.ofClause bindOutput c
        else .gap {name := "output.unknownBindVersion"}
    | .core .destroy =>
      let c := ⟨w, id⟩
      return if releaseOutput.test c then Decision.ofClause releaseOutput c else badMethod
    | _ => none
  else if iface == managerIface then
    match action with
    | .core (.bind _ version) =>
      let c := ⟨w, id, version⟩
      return if bindManager.test c then Decision.ofClause bindManager c
        else .gap {name := "output.unknownManagerVersion"}
    | .core .destroy =>
      let c := ⟨w, id⟩
      return if destroyManager.test c then Decision.ofClause destroyManager c else badObject
    | .protocol (.getLogical newId source) =>
      let some version := w.data.managers.lookup id | return badObject
      let some binding := w.data.outputs.lookup source | return badObject
      let c := ⟨w, source, binding, newId, version⟩
      return if createLogical.test c then Decision.ofClause createLogical c
        else if !w.data.present binding.globalRef then .gap {name := "output.constructorAfterRemoval"}
        else badObject
    | _ => none
  else if iface == logicalIface then
    match action with
    | .core .destroy =>
      let c := ⟨w, id⟩
      return if destroyLogical.test c then Decision.ofClause destroyLogical c else badObject
    | _ => none
  else none

structure CoreSeen where
  world : OutputWorld
  object : Id
  binding : Binding
  event : Wire.wl_output.Event
  exactString : Bool

structure LogicalSeen where
  world : OutputWorld
  object : Id
  binding : Logical
  event : Wire.zxdg_output_v1.Event
  exactString : Bool

def updateCore (c : CoreSeen) (update : CoreProperties → CoreProperties) : OutputWorld :=
  let next := {c.binding with batch := c.binding.batch.record (c.binding.version ≥ 2) update}
  c.world.withData {c.world.data with outputs := store c.world.data.outputs c.object next}

def updateLogical (c : LogicalSeen) (update : LogicalProperties → LogicalProperties) : OutputWorld :=
  let next := {c.binding with batch := c.binding.batch.record true update}
  c.world.withData {c.world.data with logical := store c.world.data.logical c.object next}

def coreGeometry : Clause CoreSeen OutputWorld where
  id := "wl_output.geometry.stage"
  xml := coreAnchor "event/geometry" "The geometry event will be followed by a done event (starting from version 2)."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .geometry .. => true
    | _ => false
  effect c := match c.event with
    | .geometry x y w h subpixel make model transform =>
      let geometry : Geometry :=
        ⟨(x.toInt, y.toInt), (w.toInt, h.toInt), subpixel.toInt, make, model, transform.toInt⟩
      updateCore c fun fields => {fields with geometry := some geometry}
    | _ => c.world

def coreMode : Clause CoreSeen OutputWorld where
  id := "wl_output.mode.stage_current"
  xml := coreAnchor "event/mode" "In other words, the current mode is always the last mode that was received with the current flag set."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .mode .. => true
    | _ => false
  effect c := match c.event with
    | .mode flags width height refresh =>
      if flags.toNat % 2 = Wire.wl_output.Enum_mode.current.value.toNat then
        updateCore c fun fields => {fields with currentMode := some ⟨(width.toInt, height.toInt), refresh.toInt⟩}
      else c.world
    | _ => c.world

def coreScale : Clause CoreSeen OutputWorld where
  id := "wl_output.scale.stage_positive"
  xml := coreAnchor "event/scale" "The compositor will emit a non-zero, positive value for scale."
  phase := .state
  guard := Guard.ofBool fun c => match c.event with
    | .scale factor => c.binding.version ≥ 2 && factor.toInt > 0
    | _ => false
  effect c := match c.event with
    | .scale factor => updateCore c fun fields => {fields with scale := factor.toInt}
    | _ => c.world

def coreName : Clause CoreSeen OutputWorld where
  id := "wl_output.name.stage_once"
  xml := coreAnchor "event/name" "This event is only sent once per output object, and the name does not change over the lifetime of the wl_output global."
  phase := .state
  guard := Guard.ofBool fun c => match c.event with
    | .name name =>
      c.binding.version ≥ 4 && !c.binding.batch.pending.nameReported &&
      (!c.exactString || c.world.data.nameAllowed c.world.data.coreNames c.binding.globalRef name)
    | _ => false
  effect c := match c.event with
    | .name name =>
      let exact := if c.exactString then some name else none
      let next := updateCore c fun fields => {fields with nameReported := true, name := exact}
      if c.exactString then
        next.withData {next.data with coreNames := store next.data.coreNames c.binding.globalRef name}
      else next
    | _ => c.world

def coreDescription : Clause CoreSeen OutputWorld where
  id := "wl_output.description.stage"
  xml := coreAnchor "event/description" "The description event will be followed by a done event."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .description _ => c.binding.version ≥ 4
    | _ => false
  effect c := match c.event with
    | .description value => updateCore c fun fields =>
      {fields with description := if c.exactString then some value else none}
    | _ => c.world

def Logical.complete (l : Logical) : Bool :=
  l.batch.pending.position.isSome && l.batch.pending.size.isSome &&
    (l.version < 2 || l.batch.pending.nameReported)

def publishV3 (parent : Id) (child : Logical) : Logical :=
  if child.source == parent && child.version ≥ 3 && child.complete then
    {child with batch := child.batch.publish}
  else child

def publishCore (c : CoreSeen) : OutputWorld :=
  c.world.withData {c.world.data with
    outputs := store c.world.data.outputs c.object {c.binding with batch := c.binding.batch.publish}
    logical := c.world.data.logical.map (fun (id, child) => (id, publishV3 c.object child))}

def coreDone : Clause CoreSeen OutputWorld where
  id := "wl_output.done.publish"
  xml := coreAnchor "event/done" "This allows changes to the output properties to be seen as atomic, even if they happen via multiple events."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .done =>
      c.binding.version ≥ 2 && c.binding.batch.pending.geometry.isSome &&
        c.binding.batch.pending.currentMode.isSome &&
        (c.binding.version < 4 || c.binding.batch.pending.nameReported)
    | _ => false
  effect := publishCore

def logicalPosition : Clause LogicalSeen OutputWorld where
  id := "zxdg_output_v1.logical_position.stage"
  xml := xdgAnchor logicalIface "event/logical_position" "The position event describes the location of the wl_output within the global compositor space."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .logical_position .. => true
    | _ => false
  effect c := match c.event with
    | .logical_position x y =>
      updateLogical c fun fields => {fields with position := some (x.toInt, y.toInt)}
    | _ => c.world

def logicalSize : Clause LogicalSeen OutputWorld where
  id := "zxdg_output_v1.logical_size.stage"
  xml := xdgAnchor logicalIface "event/logical_size" "The logical_size event describes the size of the output in the global compositor space."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .logical_size .. => true
    | _ => false
  effect c := match c.event with
    | .logical_size width height =>
      updateLogical c fun fields => {fields with size := some (width.toInt, height.toInt)}
    | _ => c.world

def logicalName : Clause LogicalSeen OutputWorld where
  id := "zxdg_output_v1.name.stage_once"
  xml := xdgAnchor logicalIface "event/name" "This event is only sent once per xdg_output, and the name does not change over the lifetime of the wl_output global."
  phase := .state
  guard := Guard.ofBool fun c => match c.event with
    | .name name =>
      c.binding.version ≥ 2 && !c.binding.batch.pending.nameReported &&
        (!c.exactString || (name.toList.all (fun ch => ch.isAlphanum || ch == '-')
          && c.world.data.nameAllowed c.world.data.logicalNames c.binding.globalRef name))
    | _ => false
  effect c := match c.event with
    | .name name =>
      let exact := if c.exactString then some name else none
      let next := updateLogical c fun fields => {fields with nameReported := true, name := exact}
      if c.exactString then
        next.withData {next.data with logicalNames := store next.data.logicalNames c.binding.globalRef name}
      else next
    | _ => c.world

def logicalDescription : Clause LogicalSeen OutputWorld where
  id := "zxdg_output_v1.description.stage"
  xml := xdgAnchor logicalIface "event/description" "For objects of version 2 and lower, this event is only sent once per xdg_output, and the description does not change over the lifetime of the wl_output global."
  phase := .state
  guard := Guard.ofBool fun c => match c.event with
    | .description description => c.binding.version ≥ 2 &&
        (c.binding.version ≥ 3 || (!c.binding.batch.pending.descriptionReported &&
          (!c.exactString || (c.world.data.logicalDescriptions.lookup c.binding.globalRef).all (· == description))))
    | _ => false
  effect c := match c.event with
    | .description value =>
      let exact := if c.exactString then some value else none
      let next := updateLogical c fun fields =>
        {fields with descriptionReported := true, description := exact}
      if c.binding.version < 3 && c.exactString then
        let descriptions := store next.data.logicalDescriptions c.binding.globalRef value
        next.withData {next.data with logicalDescriptions := descriptions}
      else next
    | _ => c.world

def publishLegacy (c : LogicalSeen) : OutputWorld :=
  let next := {c.binding with batch := c.binding.batch.publish}
  c.world.withData {c.world.data with logical := store c.world.data.logical c.object next}

def logicalDone : Clause LogicalSeen OutputWorld where
  id := "zxdg_output_v1.done.publish_legacy"
  xml := xdgAnchor logicalIface "event/done" "This allows changes to the xdg_output properties to be seen as atomic, even if they happen via multiple events."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .done => c.binding.version < 3 && c.binding.complete
    | _ => false
  effect := publishLegacy

def deprecatedDone : Clause LogicalSeen OutputWorld where
  id := "zxdg_output_v1.done.accept_deprecated"
  xml := xdgAnchor logicalIface "event/done" "Compositors are not required to send it anymore and must send wl_output.done instead."
  phase := .effect
  guard := Guard.ofBool fun c => match c.event with
    | .done => c.binding.version ≥ 3
    | _ => false
  effect c := c.world

def publishLogicalV3 : Clause (Id × Logical) Logical where
  id := "zxdg_output_v1.wl_output_done.publish"
  xml := xdgAnchor logicalIface "description"
    "For objects version 3 onwards, after all xdg_output properties have been sent (when the object is created and when properties are updated), a wl_output.done event is sent."
  phase := .effect
  guard := Guard.ofBool fun (parent, child) =>
    child.source == parent && child.version ≥ 3 && child.complete
  effect := fun (parent, child) => publishV3 parent child

def globalRemoved : Clause (OutputWorld × Nat) OutputWorld where
  id := "wl_registry.global_remove.output_incarnations"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "event/global_remove",
    "The object remains valid and requests to the object will be ignored until the client destroys it, to avoid races between the global going away and a client sending a request to it."⟩
  phase := .effect
  guard := Guard.ofBool fun (w, name) =>
    w.data.outputs.any fun (_, binding) => binding.globalRef == .registry name (w.data.epoch name)
  effect := fun (w, name) => removeGlobal w name

def coreClauses := [coreGeometry, coreMode, coreScale, coreName, coreDescription, coreDone]
def logicalClauses := [logicalPosition, logicalSize, logicalName, logicalDescription, logicalDone, deprecatedDone]

end Wayland.Output
