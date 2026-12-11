import Wayland.Core
import Wayland.Wire.ContentType

namespace Wayland.ContentType

def managerInterface := "wp_content_type_manager_v1"
def contentInterface := "wp_content_type_v1"
def interfaces : List String := [managerInterface, contentInterface]

structure Data where
  associations : List (Id × Id) := []
  uniqueObjects : (associations.map Prod.fst).Nodup := by simp
  uniqueSurfaces : (associations.map Prod.snd).Nodup := by simp

def Data.surfaceOf (d : Data) (object : Id) : Option Id :=
  d.associations.lookup object

def Data.hasSurface (d : Data) (surface : Id) : Bool :=
  (d.associations.map Prod.snd).contains surface

def Data.associate (d : Data) (object surface : Id)
    (newObject : object ∉ d.associations.map Prod.fst)
    (newSurface : d.hasSurface surface = false) : Data where
  associations := (object, surface) :: d.associations
  uniqueObjects := List.nodup_cons.mpr ⟨newObject, d.uniqueObjects⟩
  uniqueSurfaces := List.nodup_cons.mpr ⟨by
    intro present
    rw [Data.hasSurface, List.contains_iff_mem.mpr present] at newSurface
    exact Bool.noConfusion newSurface, d.uniqueSurfaces⟩

def Data.detach (d : Data) (object : Id) : Data :=
  let remaining := d.associations.filter (·.1 != object)
  let sub := List.filter_sublist (p := fun pair : Id × Id => pair.1 != object) (l := d.associations)
  ⟨remaining, d.uniqueObjects.sublist (sub.map Prod.fst), d.uniqueSurfaces.sublist (sub.map Prod.snd)⟩

inductive Op where
  | getContentType (object surface : Id)
  | setContentType (value : UInt32)
  deriving Repr

abbrev CWorld := World Data
abbrev CState := State Data
abbrev CDecision := Decision Data

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/content-type/content-type-v1.xml", iface, element, quote⟩

structure Binding where
  world : CWorld
  manager : Id
  version : Nat

def bindManager : Clause Binding CDecision where
  id := "wp_content_type_manager_v1.bind.manager"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "request/bind",
    "Binds a new, client-created object to the server using the specified name as the identifier."⟩
  phase := .receiver
  guard := Guard.ofDecidable fun c => c.version = Wire.wp_content_type_manager_v1.version
  effect c := .accept (c.world.put c.manager (.foreign managerInterface))

def unsupportedBind : Clause Binding CDecision where
  id := "wp_content_type_manager_v1.bind.unsupported_version"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "event/global",
    "The event notifies the client that a global object with the given name is now available, and it implements the given version of the given interface."⟩
  phase := .receiver
  guard := Guard.ofDecidable fun c => c.version ≠ Wire.wp_content_type_manager_v1.version
  effect c := if c.version = 0 then .gap {name := "contentType.zeroBindVersion"}
    else .gap {name := "contentType.unsupportedBindVersion", requiresError := true}

structure Construction where
  world : CWorld
  manager : Id
  object : Id
  surface : Id
  newObject : object ∉ world.data.associations.map Prod.fst

def duplicate : Clause Construction CDecision where
  id := "wp_content_type_manager_v1.get_surface_content_type.already_constructed"
  xml := anchor managerInterface "request/get_surface_content_type"
    "Creating a wp_content_type_v1 from a wl_surface which already has one attached is a client error: already_constructed."
  phase := .state
  guard := Guard.ofBool fun c => c.world.data.hasSurface c.surface
  effect c := err c.manager managerInterface Wire.wp_content_type_manager_v1.Enum_error.already_constructed.value

def construct : Clause Construction CDecision where
  id := "wp_content_type_manager_v1.get_surface_content_type.associate"
  xml := anchor managerInterface "request/get_surface_content_type"
    "Create a new content type object associated with the given surface."
  phase := .state
  guard := Guard.ofBool fun c => !c.world.data.hasSurface c.surface
  effect c :=
    if unused : c.world.data.hasSurface c.surface = false then
      let data := c.world.data.associate c.object c.surface c.newObject unused
      .accept ((c.world.put c.object (.foreign contentInterface)).withData data)
    else badObject

def destroyManager : Clause (CWorld × Id) CDecision where
  id := "wp_content_type_manager_v1.destroy.keep_children"
  xml := anchor managerInterface "request/destroy" "This doesn't destroy objects created with the manager."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept (w.kill id)

def defaultContentType : Nat := Wire.wp_content_type_v1.Enum_type.none.value.toNat

def currentContentType (wl : Surface) : Nat :=
  match wl.property .contentType with
  | some (.contentType value) => value
  | _ => defaultContentType

def pendingContentType (wl : Surface) : Option Nat :=
  match wl.pendingProperties.find? (·.kind == .contentType) with
  | some (.contentType value) => some value
  | _ => none

inductive ChildRequest where
  | destroy
  | setType (value : UInt32)

structure ChildContext where
  world : CWorld
  object : Id
  surface : Id
  request : ChildRequest

def ChildContext.setValue (c : ChildContext) : Option UInt32 :=
  match c.request with
  | .setType value => some value
  | .destroy => none

open Wire.wp_content_type_v1 in
def knownType (value : UInt32) : Bool :=
  ([Enum_type.none, .photo, .video, .game] : List Enum_type).any (·.value.toNat == value.toNat)

def stage (w : CWorld) (surface : Id) (value : Nat) : CWorld :=
  match w.surface surface with
  | some wl => w.put surface (.surface (wl.setPendingProperty (.contentType value)))
  | none => w

private def retire (w : CWorld) (object : Id) : CWorld :=
  (w.kill object).withData (w.data.detach object)

def stageType : Clause ChildContext CDecision where
  id := "wp_content_type_v1.set_content_type.pending"
  xml := anchor contentInterface "request/set_content_type"
    "The content type is double-buffered state, see wl_surface.commit for details."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isSome && c.setValue.any knownType
  effect c := c.setValue.elim badMethod (fun value => .accept (stage c.world c.surface value.toNat))

def unknownType : Clause ChildContext CDecision where
  id := "wp_content_type_v1.set_content_type.unlisted_type"
  xml := anchor contentInterface "enum/type" "These values describe the available content types for a surface."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isSome && c.setValue.any (!knownType ·)
  effect _ := .gap {name := "contentType.unlistedType"}

def resetType : Clause ChildContext CDecision where
  id := "wp_content_type_v1.destroy.reset_pending"
  xml := anchor contentInterface "request/destroy"
    "This is equivalent to setting the content type to none, including double buffering semantics."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isSome && c.setValue.isNone
  effect c := .accept (retire (stage c.world c.surface defaultContentType) c.object)

def ignoreInert : Clause ChildContext CDecision where
  id := "wp_content_type_v1.set_content_type.inert"
  xml := anchor contentInterface "description" "When the associated surface gets destroyed, this object becomes inert"
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isNone && c.setValue.isSome
  effect c := .accept c.world

def destroyInert : Clause ChildContext CDecision where
  id := "wp_content_type_v1.destroy.inert"
  xml := anchor contentInterface "description"
    "When the associated surface gets destroyed, this object becomes inert and the client should destroy it."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.surface c.surface).isNone && c.setValue.isNone
  effect c := .accept (retire c.world c.object)

def childClauses : List (Clause ChildContext CDecision) :=
  [stageType, unknownType, resetType, ignoreInert, destroyInert]

private def decideChild (w : CWorld) (object : Id) (request : ChildRequest) : CDecision :=
  match w.data.surfaceOf object with
  | none => badObject
  | some surface =>
    let c : ChildContext := ⟨w, object, surface, request⟩
    ((Clause.active childClauses .effect [] c).head?.map (Decision.ofClause · c)).getD badMethod

def rules : Rules Data Op := fun s id receiver action =>
  match receiver, action with
  | .foreign "wp_content_type_manager_v1", .core (.bind _ version) =>
    let c : Binding := ⟨s.world, id, version⟩
    (Clause.active [bindManager, unsupportedBind] .receiver [] c).head?.map (Decision.ofClause · c)
  | .foreign "wp_content_type_manager_v1", .protocol (.getContentType object surface) =>
    if (s.world.surface surface).isNone || !s.world.fresh object then some badObject
    else if fresh : object ∉ s.world.data.associations.map Prod.fst then
      let c : Construction := ⟨s.world, id, object, surface, fresh⟩
      (Clause.active [duplicate, construct] .state [] c).head?.map (Decision.ofClause · c)
    else some badObject
  | .foreign "wp_content_type_manager_v1", .core .destroy =>
    some (Decision.ofClause destroyManager (s.world, id))
  | .foreign "wp_content_type_v1", .core .destroy => some (decideChild s.world id .destroy)
  | .foreign "wp_content_type_v1", .protocol (.setContentType value) =>
    some (decideChild s.world id (.setType value))
  | _, _ => none

end Wayland.ContentType
