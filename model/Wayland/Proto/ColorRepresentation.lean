import Wayland.Core
import Wayland.Wire.ColorRepresentation
import Wayland.Wire.ShmBuffer

namespace Wayland.ColorRepresentation

def managerInterface := "wp_color_representation_manager_v1"
def surfaceInterface := "wp_color_representation_surface_v1"
def interfaces : List String := [managerInterface, surfaceInterface]

open Wire.wp_color_representation_surface_v1 (Enum_alpha_mode Enum_coefficients Enum_range
  Enum_chroma_location)

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/color-representation/color-representation-v1.xml", iface, element, quote⟩

structure Capabilities where
  alphaModes : List Nat := []
  coefficientsAndRanges : List (Nat × Nat) := []
  complete : Bool := false
  deriving Repr

structure Association where
  surface : Id
  manager : Id
  deriving Repr

structure Data where
  managers : List (Id × Capabilities) := []
  associations : List (Id × Association) := []
  checkedSurfaces : List Id := []
  distinctObjects : (associations.map Prod.fst).Nodup := by simp
  distinctSurfaces : (associations.map (·.2.surface)).Nodup := by simp

abbrev ColorWorld := World Data
abbrev ColorState := State Data
abbrev ColorDecision := Decision Data

def Data.capabilities (d : Data) (manager : Id) : Option Capabilities :=
  d.managers.lookup manager

def Data.withCapabilities (d : Data) (manager : Id) (caps : Capabilities) : Data :=
  {d with managers := (manager, caps) :: d.managers.filter (·.1 != manager)}

def Data.hasObject (d : Data) (object : Id) : Bool :=
  d.associations.any (·.1 == object)

def Data.hasSurface (d : Data) (surface : Id) : Bool :=
  d.associations.any (·.2.surface == surface)

private theorem absentProjection {entries : List (Id × Association)} {project : Id × Association → Id}
    {key : Id} (absent : entries.any (fun row => project row == key) = false) :
    key ∉ entries.map project := by
  intro present
  obtain ⟨row, member, same⟩ := List.mem_map.mp present
  have found : entries.any (fun row => project row == key) = true :=
    List.any_eq_true.mpr ⟨row, member, by simp [same]⟩
  simp [absent] at found

def Data.associate (d : Data) (object : Id) (child : Association)
    (objectFree : d.hasObject object = false) (surfaceFree : d.hasSurface child.surface = false) : Data :=
  {d with
    associations := (object, child) :: d.associations
    distinctObjects := List.nodup_cons.mpr ⟨absentProjection objectFree, d.distinctObjects⟩
    distinctSurfaces := List.nodup_cons.mpr ⟨absentProjection surfaceFree, d.distinctSurfaces⟩}

def Data.detach (d : Data) (object : Id) : Data :=
  let keep := fun row : Id × Association => row.1 != object
  let sub := List.filter_sublist (p := keep) (l := d.associations)
  {d with
    associations := d.associations.filter keep
    distinctObjects := d.distinctObjects.sublist (sub.map Prod.fst)
    distinctSurfaces := d.distinctSurfaces.sublist (sub.map (·.2.surface))}

inductive Setting where
  | alpha (mode : Nat)
  | coefficients (matrix range : Nat)
  | chroma (loc : Nat)
  deriving Repr

def validAlpha (mode : Nat) : Bool :=
  mode ≤ Enum_alpha_mode.straight.value.toNat

def validCoefficients (matrix range : Nat) : Bool :=
  Enum_coefficients.identity.value.toNat ≤ matrix && matrix ≤ Enum_coefficients.ictcp.value.toNat &&
  Enum_range.full.value.toNat ≤ range && range ≤ Enum_range.limited.value.toNat

def validChroma (loc : Nat) : Bool :=
  Enum_chroma_location.type_0.value.toNat ≤ loc && loc ≤ Enum_chroma_location.type_5.value.toNat

def Setting.supported (setting : Setting) (caps : Capabilities) : Option Bool :=
  match setting with
  | .alpha mode =>
    if !validAlpha mode then some false
    else if caps.alphaModes.contains mode then some true
    else if caps.complete then some false else none
  | .coefficients matrix range =>
    if !validCoefficients matrix range then some false
    else if caps.coefficientsAndRanges.contains (matrix, range) then some true
    else if caps.complete then some false else none
  | .chroma loc => some (validChroma loc)

def Setting.property : Setting → SurfaceProperty
  | .alpha mode => .colorAlpha (some mode)
  | .coefficients matrix range => .colorCoefficients (some (matrix, range))
  | .chroma loc => .chromaLocation (some loc)

inductive Op where
  | getSurface (object surface : Id)
  | set (setting : Setting)
  deriving Repr

inductive Notices where
  | alpha (mode : Nat)
  | coefficients (matrix range : Nat)
  | done
  deriving Repr

structure NoticeContext where
  world : ColorWorld
  manager : Id
  caps : Capabilities
  notice : Notices

def advertisedAlpha : Clause NoticeContext ColorWorld where
  id := "wp_color_representation_manager_v1.supported_alpha_mode.once"
  xml := anchor managerInterface "event/supported_alpha_mode"
    "When this object is created, it shall immediately send this event once for each alpha mode the compositor supports."
  phase := .effect
  guard := Guard.ofBool fun c => match c.notice with
    | .alpha mode => !c.caps.complete && validAlpha mode && !c.caps.alphaModes.contains mode
    | _ => false
  effect c := match c.notice with
    | .alpha mode => c.world.withData
      (c.world.data.withCapabilities c.manager {c.caps with alphaModes := mode :: c.caps.alphaModes})
    | _ => c.world

def advertisedCoefficients : Clause NoticeContext ColorWorld where
  id := "wp_color_representation_manager_v1.supported_coefficients_and_ranges.once"
  xml := anchor managerInterface "event/supported_coefficients_and_ranges"
    "When this object is created, it shall immediately send this event once for each matrix coefficient and color range combination the compositor supports."
  phase := .effect
  guard := Guard.ofBool fun c => match c.notice with
    | .coefficients matrix range => !c.caps.complete && validCoefficients matrix range &&
        !c.caps.coefficientsAndRanges.contains (matrix, range)
    | _ => false
  effect c := match c.notice with
    | .coefficients matrix range => c.world.withData
      (c.world.data.withCapabilities c.manager
        {c.caps with coefficientsAndRanges := (matrix, range) :: c.caps.coefficientsAndRanges})
    | _ => c.world

def done : Clause NoticeContext ColorWorld where
  id := "wp_color_representation_manager_v1.done.seal"
  xml := anchor managerInterface "event/done" "This event is sent when all supported features have been sent."
  phase := .effect
  guard := Guard.ofBool fun c => match c.notice with
    | .done => !c.caps.complete
    | _ => false
  effect c := c.world.withData (c.world.data.withCapabilities c.manager {c.caps with complete := true})

def selectNotice (c : NoticeContext) : Option (Clause NoticeContext ColorWorld) :=
  (Clause.active [advertisedAlpha, advertisedCoefficients, done] .effect [] c).head?

def observe (w : ColorWorld) (manager : Id) (notice : Notices) : Option (ColorWorld × String) := do
  if !(w.get manager).any (·.iface == managerInterface) then none else do
    let caps ← w.data.capabilities manager
    let context := ⟨w, manager, caps, notice⟩
    let selected ← selectNotice context
    return (selected.effect context, selected.id)

abbrev Binding := ColorWorld × Id × Nat

def bindManager : Clause Binding ColorDecision where
  id := "wp_color_representation_manager_v1.bind.initialize"
  xml := anchor managerInterface "description"
    "A singleton global interface used for getting color representation extensions for wl_surface."
  phase := .receiver
  guard := Guard.ofDecidable fun (_, _, version) => version = Wire.wp_color_representation_manager_v1.version
  effect := fun (w, manager, _) =>
    let next := (w.put manager (.foreign managerInterface)).withData (w.data.withCapabilities manager {})
    .accept next [{messages := [⟨manager, managerInterface, "done", []⟩]}]

def unsupportedBind : Clause Binding ColorDecision where
  id := "wp_color_representation_manager_v1.bind.unsupported_version"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "event/global",
    "The event notifies the client that a global object with the given name is now available, and it implements the given version of the given interface."⟩
  phase := .receiver
  guard := Guard.ofBool fun c => !bindManager.test c
  effect := fun (_, _, version) =>
    if version = 0 then .gap {name := "colorRepresentation.zeroBindVersion"}
    else .gap {name := "colorRepresentation.unsupportedBindVersion", requiresError := true}

def destroyManager : Clause (ColorWorld × Id) ColorDecision where
  id := "wp_color_representation_manager_v1.destroy.keep_children"
  xml := anchor managerInterface "request/destroy"
    "Destroy the wp_color_representation_manager_v1 object. This does not affect any other objects in any way."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, manager) => .accept (w.kill manager)

structure Construction where
  world : ColorWorld
  manager : Id
  object : Id
  surface : Id
  objectFree : world.data.hasObject object = false

def duplicate : Clause Construction ColorDecision where
  id := "wp_color_representation_manager_v1.get_surface.surface_exists"
  xml := anchor managerInterface "request/get_surface"
    "If a wp_color_representation_surface_v1 object already exists for the given wl_surface, the protocol error surface_exists is raised."
  phase := .state
  guard := Guard.ofBool fun c => c.world.data.hasSurface c.surface
  effect c := err c.manager managerInterface Wire.wp_color_representation_manager_v1.Enum_error.surface_exists.value

def create : Clause Construction ColorDecision where
  id := "wp_color_representation_manager_v1.get_surface.associate"
  xml := anchor managerInterface "request/get_surface"
    "This creates a new color wp_color_representation_surface_v1 object for the given wl_surface."
  phase := .state
  guard := Guard.ofBool fun c => !c.world.data.hasSurface c.surface
  effect c :=
    if unused : c.world.data.hasSurface c.surface = false then
      let data := c.world.data.associate c.object ⟨c.surface, c.manager⟩ c.objectFree unused
      .accept ((c.world.put c.object (.foreign surfaceInterface)).withData data)
    else badObject

def unset (surface : Surface) : Surface :=
  let alpha := surface.setPendingProperty (.colorAlpha none)
  let coefficients := alpha.setPendingProperty (.colorCoefficients none)
  coefficients.setPendingProperty (.chromaLocation none)

def destroySurface : Clause (ColorWorld × Id × Association) ColorDecision where
  id := "wp_color_representation_surface_v1.destroy.reset_pending"
  xml := anchor surfaceInterface "request/destroy"
    "Destroying this object unsets all the color representation metadata from the surface."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id, association) =>
    let cleared := (w.surface association.surface).elim w
      (fun surface => w.put association.surface (.surface (unset surface)))
    .accept ((cleared.kill id).withData (cleared.data.detach id))

structure SetContext where
  world : ColorWorld
  object : Id
  association : Association
  setting : Setting
  support : Option Bool

def inertFault : Clause SetContext Fault where
  id := "wp_color_representation_surface_v1.set.inert"
  xml := anchor surfaceInterface "request/set_alpha_mode"
    "If this protocol object is inert, the protocol error inert is raised."
  phase := .state
  guard := Guard.ofBool fun c => (c.world.surface c.association.surface).isNone
  effect c := ⟨c.object, surfaceInterface, Wire.wp_color_representation_surface_v1.Enum_error.inert.value.toNat⟩

def alphaFault : Clause SetContext Fault where
  id := "wp_color_representation_surface_v1.set_alpha_mode.alpha_mode"
  xml := anchor surfaceInterface "request/set_alpha_mode"
    "Only alpha modes advertised by the compositor are allowed to be used as argument for this request. The \"alpha_mode\" protocol error is raised otherwise."
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .alpha _ => c.support == some false
    | _ => false
  effect c := ⟨c.object, surfaceInterface, Wire.wp_color_representation_surface_v1.Enum_error.alpha_mode.value.toNat⟩

def coefficientsFault : Clause SetContext Fault where
  id := "wp_color_representation_surface_v1.set_coefficients_and_range.coefficients"
  xml := anchor surfaceInterface "request/set_coefficients_and_range"
    "Only combinations advertised by the compositor are allowed to be used as argument for this request. The \"coefficients\" protocol error is raised otherwise."
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .coefficients .. => c.support == some false
    | _ => false
  effect c := ⟨c.object, surfaceInterface, Wire.wp_color_representation_surface_v1.Enum_error.coefficients.value.toNat⟩

def chromaFault : Clause SetContext Fault where
  id := "wp_color_representation_surface_v1.set_chroma_location.chroma_location"
  xml := anchor surfaceInterface "request/set_chroma_location"
    "An invalid chroma location enum value raises the \"chroma_location\" protocol error."
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .chroma _ => c.support == some false
    | _ => false
  effect c := ⟨c.object, surfaceInterface, Wire.wp_color_representation_surface_v1.Enum_error.chroma_location.value.toNat⟩

private def stage (c : SetContext) : ColorDecision :=
  match c.world.surface c.association.surface with
  | none => badObject
  | some wl =>
    let world := c.world.put c.association.surface (.surface (wl.setPendingProperty c.setting.property))
    match c.setting with
    | .alpha _ => .accept world
    | _ =>
      let previous := world.data.checkedSurfaces
      let checkedSurfaces := if previous.contains c.association.surface then previous
        else c.association.surface :: previous
      .accept (world.withData {world.data with checkedSurfaces})

private def liveAndSupported (c : SetContext) : Bool :=
  (c.world.surface c.association.surface).isSome && c.support == some true

def pendingAlpha : Clause SetContext ColorDecision where
  id := "wp_color_representation_surface_v1.set_alpha_mode.pending"
  xml := anchor surfaceInterface "request/set_alpha_mode" "Alpha mode is double buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool fun c => liveAndSupported c && match c.setting with
    | .alpha _ => true
    | _ => false
  effect := stage

def pendingCoefficients : Clause SetContext ColorDecision where
  id := "wp_color_representation_surface_v1.set_coefficients_and_range.pending"
  xml := anchor surfaceInterface "request/set_coefficients_and_range"
    "The coefficients-range combination is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool fun c => liveAndSupported c && match c.setting with
    | .coefficients .. => true
    | _ => false
  effect := stage

def pendingChroma : Clause SetContext ColorDecision where
  id := "wp_color_representation_surface_v1.set_chroma_location.pending"
  xml := anchor surfaceInterface "request/set_chroma_location"
    "The chroma location type is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofBool fun c => liveAndSupported c && match c.setting with
    | .chroma _ => true
    | _ => false
  effect := stage

def setContext (w : ColorWorld) (object : Id) (association : Association) (setting : Setting) : SetContext :=
  let caps := (w.data.capabilities association.manager).getD {}
  ⟨w, object, association, setting, setting.supported caps⟩

def decideSet (c : SetContext) : ColorDecision :=
  if c.support.isNone then
    if inertFault.test c then
      .gap {name := "colorRepresentation.inertWithUnknownSupport", requiresError := true} [inertFault.id]
    else .gap {name := "colorRepresentation.unobservedCapabilities"}
  else
    (resolveClauseFaults "colorRepresentation.inertAndUnsupported"
      [inertFault, alphaFault, coefficientsFault, chromaFault] .state c).getD
      (((Clause.active [pendingAlpha, pendingCoefficients, pendingChroma] .effect [] c).head?.map
        (Decision.ofClause · c)).getD badMethod)

def rules : Rules Data Op := fun s object receiver action => do
  let w := s.world
  match receiver, action with
  | .foreign "wp_color_representation_manager_v1", .core (.bind _ version) =>
    let c := (w, object, version)
    let selected := if bindManager.test c then bindManager else unsupportedBind
    pure (Decision.ofClause selected c)
  | .foreign "wp_color_representation_manager_v1", .core .destroy =>
    pure (Decision.ofClause destroyManager (w, object))
  | .foreign "wp_color_representation_manager_v1", .protocol (.getSurface child surface) =>
    if (w.surface surface).isNone || !w.fresh child then pure badObject
    else if unused : w.data.hasObject child = false then
      let c : Construction := ⟨w, object, child, surface, unused⟩
      let selected := if duplicate.test c then duplicate else create
      pure (Decision.ofClause selected c)
    else pure badObject
  | .foreign "wp_color_representation_surface_v1", .protocol (.set setting) =>
    let association ← w.data.associations.lookup object
    pure (decideSet (setContext w object association setting))
  | .foreign "wp_color_representation_surface_v1", .core .destroy =>
    let association ← w.data.associations.lookup object
    pure (Decision.ofClause destroySurface (w, object, association))
  | _, _ => none

inductive PixelFamily where
  | rgb
  | ycbcr420
  deriving BEq, Repr

open Wire.wl_shm (Enum_format)

def BufferFormat.family : BufferFormat → Option PixelFamily
  | .singlePixelRgba => some .rgb
  | .shm format =>
    let rgb := [Enum_format.argb8888, Enum_format.xrgb8888, Enum_format.rgb565, Enum_format.bgr565]
    let ycbcr420 := [Enum_format.nv12, Enum_format.nv21, Enum_format.yuv420, Enum_format.yvu420]
    if rgb.any (·.value.toNat == format) then some .rgb
    else if ycbcr420.any (·.value.toNat == format) then some .ycbcr420
    else none

def isRgbMatrix (matrix : Nat) : Bool :=
  matrix == Enum_coefficients.identity.value.toNat

def effectiveAlphaMode (surface : Surface) : Nat :=
  let mode := (surface.property .colorAlpha).bind fun
    | .colorAlpha value => value
    | _ => none
  mode.getD Enum_alpha_mode.premultiplied_electrical.value.toNat

def coefficientsOf (surface : Surface) : Option (Nat × Nat) := do
  let .colorCoefficients value ← surface.property .colorCoefficients | none
  value

def chromaOf (surface : Surface) : Option Nat := do
  let .chromaLocation value ← surface.property .chromaLocation | none
  value

structure CommitContext where
  object : Id
  matrixCompatible : Option Bool
  chromaCompatible : Option Bool

def matrixPixelFault : Clause CommitContext Fault where
  id := "wp_color_representation_surface_v1.commit.matrix_pixel_format"
  xml := anchor surfaceInterface "request/set_coefficients_and_range"
    "A call to wl_surface.commit verifies that the pixel format and the coefficients-range combination in the committed surface contents are compatible, if contents exist. The \"pixel_format\" protocol error is raised otherwise."
  phase := .state
  guard := Guard.ofBool fun c => c.matrixCompatible == some false
  effect c := ⟨c.object, surfaceInterface, Wire.wp_color_representation_surface_v1.Enum_error.pixel_format.value.toNat⟩

def chromaPixelFault : Clause CommitContext Fault where
  id := "wp_color_representation_surface_v1.commit.chroma_pixel_format"
  xml := anchor surfaceInterface "request/set_chroma_location"
    "A call to wl_surface.commit verifies that the pixel format and chroma location type in the committed surface contents are compatible, if contents exist. The \"pixel_format\" protocol error is raised otherwise."
  phase := .state
  guard := Guard.ofBool fun c => c.chromaCompatible == some false
  effect c := ⟨c.object, surfaceInterface, Wire.wp_color_representation_surface_v1.Enum_error.pixel_format.value.toNat⟩

def pixelFaults (context : CommitContext) : Option ColorDecision :=
  resolveClauseFaults "colorRepresentation.commitOverlap" [matrixPixelFault, chromaPixelFault] .state context

def commitConstraint (s : ColorState) (surface : Id) : Option ColorDecision := do
  let original ← s.world.surface surface
  let child := original.roleObject.any fun id => (s.world.get id).any (·.iface == "wl_subsurface")
  if child && s.world.data.checkedSurfaces.contains surface then
    return .gap {name := "colorRepresentation.subsurfaceCommitState"}
  let content := original.commit
  if !content.buffer then none else do
    let matrix := coefficientsOf content
    let chroma := chromaOf content
    if matrix.isNone && chroma.isNone then none else do
      let some family := (content.bufferId.bind s.world.bufferFormat).bind BufferFormat.family
        | return .gap {name := "colorRepresentation.pixelFormatEvidence"}
      let matrixCompatible := some (matrix.all fun (value, _) => isRgbMatrix value == (family == .rgb))
      let chromaCompatible := if chroma.isNone || family == .ycbcr420 then some true else none
      let recipient := s.world.data.associations.find? (·.2.surface == surface)
      if let some (object, _) := recipient then
        if let some fault := pixelFaults ⟨object, matrixCompatible, chromaCompatible⟩ then return fault
      else if matrixCompatible == some false then
        return .gap {name := "colorRepresentation.pixelFormatRecipient", requiresError := true}
      if chromaCompatible.isNone then return .gap {name := "colorRepresentation.chromaOnRgb"}
      none

end Wayland.ColorRepresentation
