import Wayland.Core
import Wayland.Wire.SurfaceTiming

namespace Wayland.Viewporter

def manager := "wp_viewporter"
def viewport := "wp_viewport"

-- Wire fixed-point values are signed 24.8 integers.
structure SourceRect where
  x : Int
  y : Int
  width : Int
  height : Int
  deriving Repr, BEq, DecidableEq

structure Size where
  width : Int
  height : Int
  deriving Repr, BEq, DecidableEq

def SourceRect.unset (r : SourceRect) : Bool :=
  r == ⟨-256, -256, -256, -256⟩

def SourceRect.valid (r : SourceRect) : Bool :=
  r.unset || (r.x >= 0 && r.y >= 0 && r.width > 0 && r.height > 0)

def SourceRect.fractional (r : SourceRect) : Bool :=
  r.width % 256 != 0 || r.height % 256 != 0

def Size.unset (d : Size) : Bool := d == ⟨-1, -1⟩
def Size.valid (d : Size) : Bool := d.unset || (d.width > 0 && d.height > 0)

structure Crop where
  source : Option SourceRect := none
  destination : Option Size := none
  deriving Repr, BEq, DecidableEq

structure SurfaceCrop where
  owner : Option Id := none
  pending : Crop := {}
  current : Crop := {}
  deriving Repr, BEq, DecidableEq

structure BufferTransform where
  scale : Int := 1
  transform : Int := 0
  deriving Repr, BEq

-- Buffer attachment identities come from the shared surface. Dimensions and
-- transform come from accepted shared requests at the recorded boundary.
structure Data where
  surfaces : List (Id × SurfaceCrop) := []
  sizes : List (Id × Size) := []
  transforms : List (Id × BufferTransform) := []

def store (xs : List (Id × α)) (key : Id) (value : α) : List (Id × α) :=
  (key, value) :: xs.filter (·.1 != key)

def Data.crop (d : Data) (surface : Id) : SurfaceCrop :=
  (d.surfaces.lookup surface).getD {}

def Data.transform (d : Data) (surface : Id) : BufferTransform :=
  (d.transforms.lookup surface).getD {}

def Data.target (d : Data) (resource : Id) : Option Id :=
  (d.surfaces.find? (·.2.owner == some resource)).map Prod.fst

def Data.updateCrop (d : Data) (surface : Id) (f : SurfaceCrop → SurfaceCrop) : Data :=
  {d with surfaces := store d.surfaces surface (f (d.crop surface))}

def SurfaceCrop.setSource (c : SurfaceCrop) (r : SourceRect) : SurfaceCrop :=
  {c with pending := {c.pending with source := if r.unset then none else some r}}

def SurfaceCrop.setDestination (c : SurfaceCrop) (size : Size) : SurfaceCrop :=
  {c with pending := {c.pending with destination := if size.unset then none else some size}}

def SurfaceCrop.remove (c : SurfaceCrop) : SurfaceCrop :=
  {c with owner := none, pending := {}}

def SurfaceCrop.apply (c : SurfaceCrop) : SurfaceCrop :=
  {c with current := c.pending}

inductive Op where
  | getViewport (resource surface : Id)
  | setSource (r : SourceRect)
  | setDestination (size : Size)
  deriving Repr

def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/stable/viewporter/viewporter.xml", iface, element, quote⟩

private def vpFault (id : Id) (error : Wire.wp_viewport.Enum_error) : Fault :=
  ⟨id, viewport, error.value.toNat⟩

structure Constructor where
  world : World Data
  manager : Id
  resource : Id
  surface : Id

def viewportExists : Clause Constructor Fault where
  id := "wp_viewporter.get_viewport.viewport_exists"
  xml := anchor manager "request/get_viewport"
    "If the given wl_surface already has a wp_viewport object associated, the viewport_exists protocol error is raised."
  phase := .state
  guard := Guard.ofBool fun c => (c.world.data.crop c.surface).owner.isSome
  effect c := ⟨c.manager, manager, Wire.wp_viewporter.Enum_error.viewport_exists.value.toNat⟩

def createViewport : Clause Constructor (Decision Data) where
  id := "wp_viewporter.get_viewport.create"
  xml := anchor manager "request/get_viewport"
    "Instantiate an interface extension for the given wl_surface to crop and scale its content."
  phase := .effect
  guard := Guard.ofBool fun c => !viewportExists.test c
  effect c :=
    let w := c.world.put c.resource (.foreign viewport)
    .accept (w.withData (w.data.updateCrop c.surface fun s => {s with owner := some c.resource}))

def destroyManager : Clause (World Data × Id) (Decision Data) where
  id := "wp_viewporter.destroy.retire"
  xml := anchor manager "request/destroy"
    "This does not affect any other objects, wp_viewport objects included."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect c := .accept (c.1.kill c.2)

structure Setter (α : Type) where
  world : World Data
  resource : Id
  surface : Id
  value : α

def noSurface : Clause (Setter α) Fault where
  id := "wp_viewport.set.no_surface"
  xml := anchor viewport "description"
    "If the wl_surface associated with the wp_viewport is destroyed, all wp_viewport requests except 'destroy' raise the protocol error no_surface."
  phase := .state
  guard := Guard.ofBool fun c => c.world.dead.contains c.surface
  effect c := vpFault c.resource .no_surface

def badSource : Clause (Setter SourceRect) Fault where
  id := "wp_viewport.set_source.bad_value"
  xml := anchor viewport "request/set_source"
    "Any other set of values where width or height are zero or negative, or x or y are negative, raise the bad_value protocol error."
  phase := .state
  guard := Guard.ofBool fun c => !c.value.valid
  effect c := vpFault c.resource .bad_value

def badDestination : Clause (Setter Size) Fault where
  id := "wp_viewport.set_destination.bad_value"
  xml := anchor viewport "request/set_destination"
    "Any other pair of values for width and height that contains zero or negative values raises the bad_value protocol error."
  phase := .state
  guard := Guard.ofBool fun c => !c.value.valid
  effect c := vpFault c.resource .bad_value

def setSource : Clause (Setter SourceRect) (Decision Data) where
  id := "wp_viewport.set_source.pending"
  xml := anchor viewport "request/set_source"
    "Set the source rectangle of the associated wl_surface."
  phase := .effect
  guard := Guard.ofBool fun c => !noSurface.test c && !badSource.test c && !c.value.unset
  effect c := .accept (c.world.withData
    (c.world.data.updateCrop c.surface (·.setSource c.value)))

def unsetSource : Clause (Setter SourceRect) (Decision Data) where
  id := "wp_viewport.set_source.unset"
  xml := anchor viewport "request/set_source"
    "If all of x, y, width and height are -1.0, the source rectangle is unset instead."
  phase := .effect
  guard := Guard.ofBool fun c => !noSurface.test c && c.value.unset
  effect c := .accept (c.world.withData
    (c.world.data.updateCrop c.surface fun crop => {crop with pending := {crop.pending with source := none}}))

def setDestination : Clause (Setter Size) (Decision Data) where
  id := "wp_viewport.set_destination.pending"
  xml := anchor viewport "request/set_destination"
    "Set the destination size of the associated wl_surface."
  phase := .effect
  guard := Guard.ofBool fun c => !noSurface.test c && !badDestination.test c && !c.value.unset
  effect c := .accept (c.world.withData
    (c.world.data.updateCrop c.surface (·.setDestination c.value)))

def unsetDestination : Clause (Setter Size) (Decision Data) where
  id := "wp_viewport.set_destination.unset"
  xml := anchor viewport "request/set_destination"
    "If width is -1 and height is -1, the destination size is unset instead."
  phase := .effect
  guard := Guard.ofBool fun c => !noSurface.test c && c.value.unset
  effect c := .accept (c.world.withData
    (c.world.data.updateCrop c.surface fun crop => {crop with pending := {crop.pending with destination := none}}))

def destroyViewport : Clause (Setter Unit) (Decision Data) where
  id := "wp_viewport.destroy.remove_on_commit"
  xml := anchor viewport "request/destroy"
    "The associated wl_surface's crop and scale state is removed. The change is applied on the next wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect c := .accept ((c.world.kill c.resource).withData
    (c.world.data.updateCrop c.surface SurfaceCrop.remove))

def rules : Rules Data Op := fun s id obj action => do
  let w := s.world
  match obj, action with
  | .foreign "wp_viewporter", .protocol (.getViewport resource surface) =>
    if !w.fresh resource || (w.surface surface).isNone then return badObject
    let c : Constructor := ⟨w, id, resource, surface⟩
    return (resolveClauseFaults "viewporter.constructor" [viewportExists] .state c).getD
      (Decision.ofClause createViewport c)
  | .foreign "wp_viewporter", .core .destroy =>
    return Decision.ofClause destroyManager (w, id)
  | .foreign "wp_viewport", action =>
    let surface ← w.data.target id
    match action with
    | .protocol (.setSource rect) =>
      let c : Setter SourceRect := ⟨w, id, surface, rect⟩
      let update := if unsetSource.test c then unsetSource else setSource
      return (resolveClauseFaults "viewporter.sourcePrecedence" [noSurface, badSource] .state c).getD
        (Decision.ofClause update c)
    | .protocol (.setDestination size) =>
      let c : Setter Size := ⟨w, id, surface, size⟩
      let update := if unsetDestination.test c then unsetDestination else setDestination
      return (resolveClauseFaults "viewporter.destinationPrecedence" [noSurface, badDestination] .state c).getD
        (Decision.ofClause update c)
    | .core .destroy => return Decision.ofClause destroyViewport ⟨w, id, surface, ()⟩
    | _ => none
  | _, _ => none

inductive Bounds where
  | noBuffer
  | known (size : Size)
  | unknown
  | invalidCoreSize
  deriving Repr, BEq

def BufferTransform.bounds (transform : BufferTransform) (size : Size) : Bounds :=
  let swap := [1, 3, 5, 7].contains transform.transform
  let width := if swap then size.height else size.width
  let height := if swap then size.width else size.height
  let scale := transform.scale
  if width % scale != 0 || height % scale != 0 then .invalidCoreSize
  else .known ⟨width / scale, height / scale⟩

def Data.bounds (d : Data) (surface : Id) (next : Surface) : Bounds :=
  if !next.buffer then .noBuffer
  else match next.bufferId.bind (fun id => d.sizes.lookup id) with
  | none => .unknown
  | some size => (d.transform surface).bounds size

def SourceRect.outside (rect : SourceRect) (size : Size) : Bool :=
  rect.x + rect.width > size.width * 256 || rect.y + rect.height > size.height * 256

-- An absent extent covers a null buffer, unknown geometry, or a state
-- that fails the commit preconditions.
def Crop.surfaceSize (crop : Crop) (bounds : Bounds) : Option Size := do
  match bounds with
  | .noBuffer | .invalidCoreSize => none
  | .known _ | .unknown =>
    if let some destination := crop.destination then return destination
    if let some source := crop.source then
      if source.fractional then none else some ⟨source.width / 256, source.height / 256⟩
    else
      match bounds with
      | .known size => some size
      | _ => none

structure Commit where
  resource : Id
  crop : Crop
  bounds : Bounds
  deriving Repr

def badSize : Clause Commit Fault where
  id := "wp_viewport.commit.bad_size"
  xml := anchor viewport "description"
    "If src_width or src_height are not integers and destination size is not set, the bad_size protocol error is raised when the surface state is applied."
  phase := .state
  guard := Guard.ofBool fun c => c.crop.destination.isNone && c.crop.source.any SourceRect.fractional
  effect c := vpFault c.resource .bad_size

def outOfBuffer : Clause Commit Fault where
  id := "wp_viewport.commit.out_of_buffer"
  xml := anchor viewport "description"
    "Otherwise, if the source rectangle is partially or completely outside of the non-NULL wl_buffer, then the out_of_buffer protocol error is raised when the surface state is applied."
  phase := .state
  guard := Guard.ofBool fun c =>
    match c.bounds with
    | .known size => c.crop.source.any (·.outside size)
    | _ => false
  effect c := vpFault c.resource .out_of_buffer

def commitFault (c : Commit) : Option (Decision Data) :=
  match c.bounds with
  | .unknown | .invalidCoreSize =>
    if c.crop.source.isNone then none
    else if badSize.test c then
      some (.gap {name := "viewporter.commitUncertainPrecedence", requiresError := true} [badSize.id])
    else some (.gap {name := "viewporter.bufferGeometry"})
  | _ =>
    resolveClauseFaults "viewporter.commitPrecedence" [badSize, outOfBuffer] .state c

def applyCrop : Clause SurfaceCrop SurfaceCrop where
  id := "wp_viewport.commit.apply"
  xml := anchor viewport "description"
    "This state is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := SurfaceCrop.apply

def usesSubsurface (w : World Data) (surface : Id) : Bool :=
  ((w.roleOf surface).bind w.get).any (·.iface == "wl_subsurface")

def beforeCommit (s : State Data) (id : Id) : Option (Decision Data) := do
  let wl ← s.world.surface id
  let crop := s.world.data.crop id
  if usesSubsurface s.world id && (crop.pending != {} || crop.current != {}) then
    return .gap {name := "viewporter.subsurfaceApplication"}
  let vp ← crop.owner
  commitFault ⟨vp, crop.pending, s.world.data.bounds id wl.commit⟩

def afterCommit (d : Data) (surface : Id) : Data :=
  if (d.surfaces.lookup surface).isSome then d.updateCrop surface applyCrop.effect
  else d

end Wayland.Viewporter
