import Lean.Data.Json
import Wayland.Wire.Core
import Wayland.Clauses

namespace Wayland

-- IDs denote incarnations. Reusing a wire number creates a different ID.
abbrev Id := Nat
abbrev Serial := Nat
abbrev Role := String

structure RoleReservation where
  allowed : List Role
  deriving Repr

structure PopupLink where
  surface : Id
  usesNullParent : Bool
  initialCommitted : Bool := false
  externalParent : Option Id := none
  deriving Repr

inductive SelectionKind where
  | clipboard | primary
  deriving BEq, DecidableEq, Repr

inductive BufferFormat where
  | shm (format : Nat)
  | singlePixelRgba
  deriving BEq, DecidableEq, Repr

structure RegionRect where
  x : Int
  y : Int
  width : Int
  height : Int
  deriving Repr

def RegionRect.contains (r : RegionRect) (x y : Int) : Bool :=
  r.x <= x && x < r.x + r.width && r.y <= y && y < r.y + r.height

structure RegionEdit where
  rectangle : RegionRect
  add : Bool
  deriving Repr

abbrev Region := List RegionEdit -- newest rectangle first

def regionContains (edits : Region) (x y : Int) : Bool :=
  ((edits.find? (fun edit => edit.rectangle.contains x y)).map (·.add)).getD false

inductive SurfaceProperty.Kind where
  | inputRegion | opaqueRegion
  | bufferScale | bufferTransform | alphaMultiplier | contentType | presentationHint
  | colorAlpha | colorCoefficients | chromaLocation
  deriving BEq, DecidableEq, Repr

inductive SurfaceProperty where
  | inputRegion (value : Option Region) -- none is infinite, some [] is empty
  | opaqueRegion (value : Region)
  | bufferScale (value : Nat)
  | bufferTransform (value : Nat)
  | alphaMultiplier (value : Nat)
  | contentType (value : Nat)
  | presentationHint (value : Nat)
  | colorAlpha (value : Option Nat)
  | colorCoefficients (value : Option (Nat × Nat))
  | chromaLocation (value : Option Nat)
  deriving Repr

def SurfaceProperty.kind : SurfaceProperty → SurfaceProperty.Kind
  | .inputRegion _ => .inputRegion
  | .opaqueRegion _ => .opaqueRegion
  | .bufferScale _ => .bufferScale
  | .bufferTransform _ => .bufferTransform
  | .alphaMultiplier _ => .alphaMultiplier
  | .contentType _ => .contentType
  | .presentationHint _ => .presentationHint
  | .colorAlpha _ => .colorAlpha
  | .colorCoefficients _ => .colorCoefficients
  | .chromaLocation _ => .chromaLocation

def applySurfaceProperties (current pending : List SurfaceProperty) : List SurfaceProperty :=
  pending ++ current.filter (fun old => !pending.any (·.kind == old.kind))

structure Surface where
  version : Nat
  roleObject : Option Id := none
  roleReservation : Option RoleReservation := none
  pendingBuffer : Option Bool := none -- none = no attach, some false = null
  buffer : Bool := false
  mapped : Bool := false
  pendingBufferId : Option Id := none
  bufferId : Option Id := none
  pendingProperties : List SurfaceProperty := []
  properties : List SurfaceProperty := []
  deriving Repr

def Surface.setPendingProperty (s : Surface) (property : SurfaceProperty) : Surface :=
  {s with pendingProperties := applySurfaceProperties s.pendingProperties [property]}

def Surface.property (s : Surface) (kind : SurfaceProperty.Kind) : Option SurfaceProperty :=
  s.properties.find? (·.kind == kind)

-- These are surface-local shapes before clipping to the surface extent.
def Surface.inputRegion (s : Surface) : Option Region :=
  match s.property .inputRegion with
  | some (.inputRegion region) => region
  | _ => none

def Surface.opaqueRegion (s : Surface) : Region :=
  match s.property .opaqueRegion with
  | some (.opaqueRegion region) => region
  | _ => []

def Surface.bufferScale (s : Surface) : Nat :=
  match s.property .bufferScale with
  | some (.bufferScale scale) => scale
  | _ => 1

def Surface.bufferTransform (s : Surface) : Nat :=
  match s.property .bufferTransform with
  | some (.bufferTransform transform) => transform
  | _ => 0 -- “A newly created surface has its buffer transformation set to normal.”

-- wayland.xml wl_surface.attach: “The new size of the surface is calculated based on the buffer
-- size transformed by the inverse buffer_transform and the inverse buffer_scale.”
-- set_buffer_transform: “if the transform value includes 90 or 270 degree rotation,
-- the width of the buffer will become the surface height and the height of the buffer
-- will become the surface width.” This is before viewporter and subsurface composition.
def Surface.localExtent (s : Surface) (width height : Nat) : Option (Nat × Nat) := do
  let scale := s.bufferScale
  guard (scale > 0 && width % scale == 0 && height % scale == 0)
  if [1, 3, 5, 7].contains s.bufferTransform then return (height / scale, width / scale)
  return (width / scale, height / scale)

def Surface.commit (s : Surface) : Surface :=
  {s with
    pendingBuffer := none
    buffer := s.pendingBuffer.getD s.buffer
    bufferId := if s.pendingBuffer.isSome then s.pendingBufferId else s.bufferId
    pendingBufferId := none
    properties := applySurfaceProperties s.properties s.pendingProperties
    pendingProperties := []}

theorem pendingProperty_preservesCurrent (s : Surface) (entry : SurfaceProperty) :
    (s.setPendingProperty entry).properties = s.properties := rfl

theorem commit_appliesLastProperty (s : Surface) (entry : SurfaceProperty) :
    (s.setPendingProperty entry).commit.property entry.kind = some entry := by
  cases entry <;> rfl

theorem commit_lastTransform (s : Surface) (first last : Nat) :
    ((s.setPendingProperty (.bufferTransform first)).setPendingProperty
      (.bufferTransform last)).commit.bufferTransform = last := rfl

theorem scaleAndRotate :
    let s : Surface := {version := 6}
    let scaled := s.setPendingProperty (.bufferScale 2)
    (scaled.setPendingProperty (.bufferTransform 5)).commit.localExtent 128 64 = some (32, 64) := rfl

#print axioms commit_lastTransform
#print axioms scaleAndRotate
#print axioms pendingProperty_preservesCurrent
#print axioms commit_appliesLastProperty

inductive Object where
  | compositor (version : Nat)
  | seat (key : Id)
  | surface (s : Surface)
  | foreign (iface : String)
  deriving Repr

def Object.iface : Object → String
  | .compositor _ => "wl_compositor"
  | .seat _ => "wl_seat"
  | .surface _ => "wl_surface"
  | .foreign iface => iface

structure World (σ : Type) where
  live : List (Id × Object) := []
  dead : List Id := []
  data : σ
  popups : List (Id × PopupLink) := []
  selections : (Id × SelectionKind) → Option Id := fun _ => none
  bufferExtents : List (Id × (Nat × Nat)) := []
  bufferFormats : List (Id × BufferFormat) := []
  outputGlobals : List (Id × Nat) := []
  removedOutputs : List Id := []
  regions : List (Id × Region) := []

def World.get (w : World σ) (id : Id) : Option Object := w.live.lookup id

def World.displayId (w : World σ) : Id :=
  ((w.live.find? (fun entry => entry.2.iface == "wl_display")).map Prod.fst).getD 1

def World.put (w : World σ) (id : Id) (obj : Object) : World σ :=
  {w with live := (id, obj) :: w.live.filter (fun entry => entry.1 != id)}

def World.kill (w : World σ) (id : Id) : World σ :=
  {w with
    live := w.live.filter (fun entry => entry.1 != id)
    dead := id :: w.dead
    popups := w.popups.filter (·.1 != id)
    selections := fun key => (w.selections key).filter (· != id)
    regions := w.regions.filter (·.1 != id)}

def World.region (w : World σ) (id : Id) : Option Region := w.regions.lookup id

def World.putRegion (w : World σ) (id : Id) (value : Region) : World σ :=
  {w with regions := (id, value) :: w.regions.filter (·.1 != id)}

def World.fresh (w : World σ) (id : Id) : Bool :=
  id != 0 && !(w.get id).isSome && !w.dead.contains id

def World.surface (w : World σ) (id : Id) : Option Surface := do
  let .surface s ← w.get id | none
  return s

def World.roleOf (w : World σ) (surface : Id) : Option Id :=
  (w.surface surface).bind (·.roleObject)

def World.setRoleObject (w : World σ) (surface : Id) (roleObject : Option Id) : World σ :=
  match w.surface surface with
  | some s => w.put surface (.surface {s with roleObject})
  | none => w

def World.setRoleReservation (w : World σ) (surface : Id)
    (roleReservation : Option RoleReservation) : World σ :=
  match w.surface surface with
  | some s => w.put surface (.surface {s with roleReservation})
  | none => w

def World.seatKey (w : World σ) (id : Id) : Option Id := do
  let .seat key ← w.get id | none
  return key

def World.popup (w : World σ) (popup : Id) : Option PopupLink := w.popups.lookup popup

def World.putPopup (w : World σ) (popup : Id) (link : PopupLink) : World σ :=
  {w with popups := (popup, link) :: w.popups.filter (·.1 != popup)}

def World.selection (w : World σ) (seat : Id) (kind : SelectionKind) : Option Id :=
  w.selections (seat, kind)

-- An attached buffer can retain its pixel extent after its proxy retires.
-- A reused wire number has a different incarnation key.
def World.bufferExtent (w : World σ) (buffer : Id) : Option (Nat × Nat) :=
  w.bufferExtents.lookup buffer

def World.setBufferExtent (w : World σ) (buffer : Id) (size : Nat × Nat) : World σ :=
  {w with bufferExtents := (buffer, size) :: w.bufferExtents.filter (·.1 != buffer)}

def World.bufferFormat (w : World σ) (buffer : Id) : Option BufferFormat :=
  w.bufferFormats.lookup buffer

def World.setBufferFormat (w : World σ) (buffer : Id) (format : BufferFormat) : World σ :=
  {w with bufferFormats := (buffer, format) :: w.bufferFormats.filter (·.1 != buffer)}

theorem bufferFormat_recorded (w : World σ) (buffer : Id) (format : BufferFormat) :
    (w.setBufferFormat buffer format).bufferFormat buffer = some format := by
  simp [World.setBufferFormat, World.bufferFormat]

theorem bufferFormat_survivesRetirement (w : World σ) (buffer : Id) :
    (w.kill buffer).bufferFormat buffer = w.bufferFormat buffer := rfl

#print axioms bufferFormat_recorded
#print axioms bufferFormat_survivesRetirement

theorem bufferExtent_recorded (w : World σ) (buffer : Id) (size : Nat × Nat) :
    (w.setBufferExtent buffer size).bufferExtent buffer = some size := by
  simp [World.setBufferExtent, World.bufferExtent]

theorem bufferExtent_survivesRetirement (w : World σ) (buffer : Id) :
    (w.kill buffer).bufferExtent buffer = w.bufferExtent buffer := rfl

#print axioms bufferExtent_recorded
#print axioms bufferExtent_survivesRetirement

def World.associateOutput (w : World σ) (output : Id) (global : Nat) : World σ :=
  {w with outputGlobals := (output, global) :: w.outputGlobals.filter (·.1 != output)}

def World.removeOutputGlobal (w : World σ) (global : Nat) : World σ :=
  let retired := (w.outputGlobals.filter (·.2 == global)).map Prod.fst
  {w with removedOutputs := retired ++ w.removedOutputs}

def World.outputRemoved (w : World σ) (output : Id) : Bool :=
  w.removedOutputs.contains output

theorem observedOutputRemoval_marks (bound : (output, global) ∈ (w : World σ).outputGlobals) :
    (w.removeOutputGlobal global).outputRemoved output = true := by
  apply List.contains_iff_mem.mpr
  apply List.mem_append_left
  exact List.mem_map.mpr ⟨(output, global), List.mem_filter.mpr ⟨bound, by simp⟩, rfl⟩

#print axioms observedOutputRemoval_marks

def World.withData (w : World σ) (data : τ) : World τ :=
  {w with data}

inductive InputKind where
  | pointer | keyboard | touch
  deriving Repr, BEq, DecidableEq

inductive SerialKind where
  | pointerEnter | pointerLeave | pointerPress | pointerRelease
  | keyboardEnter | keyboardLeave | keyPress | keyRelease | modifiers
  | touchDown | touchUp
  deriving Repr, BEq, DecidableEq

structure SerialEvidence where
  seat : Id
  serial : Serial
  kind : SerialKind
  deriving Repr

structure InputSerial where
  seat : Id
  serial : Serial
  kind : InputKind
  surface : Option Id
  contact : Option Int := none
  deriving Repr

structure PointerGrab where
  firstPress : InputSerial
  buttons : List Nat
  deriving Repr

structure InputState where
  presses : List InputSerial := []
  serials : List SerialEvidence := []
  focus : List ((Id × InputKind) × Id) := []
  contacts : List ((Id × Int) × Id) := []
  pointerGrabs : List (Id × PointerGrab) := []

def InputState.sawPress (s : InputState) (seat : Id) (serial : Serial) : Bool :=
  s.presses.any fun p => p.seat == seat && p.serial == serial

def InputState.serialIs (s : InputState) (seat : Id) (serial : Serial)
    (kinds : List SerialKind) : Bool :=
  s.serials.any fun ev => ev.seat == seat && ev.serial == serial && kinds.contains ev.kind

def InputState.serialKnown (s : InputState) (serial : Serial) : Bool :=
  s.serials.any fun ev => ev.serial == serial

def InputState.focused (s : InputState) (seat : Id) (kind : InputKind) : Option Id :=
  s.focus.lookup (seat, kind)

def World.focusable (w : World σ) (id : Id) : Bool :=
  !w.dead.contains id && (w.surface id).any (·.mapped)

def InputState.retainFocus (s : InputState) (w : World σ) : InputState :=
  {s with focus := s.focus.filter (fun entry => w.focusable entry.2)}

def InputState.touchSurface (s : InputState) (seat : Id) (contact : Int) : Option Id :=
  s.contacts.lookup (seat, contact)

def InputState.pointerGrab (s : InputState) (seat : Id) : Option InputSerial :=
  (s.pointerGrabs.lookup seat).map (·.firstPress)

def InputState.pointerButton (s : InputState) (seat : Id) (button : Nat)
    (press : Option InputSerial) : InputState :=
  let old := s.pointerGrabs.lookup seat
  let remaining := s.pointerGrabs.filter (·.1 != seat)
  let next : Option PointerGrab := match press, old with
    | some firstPress, none => some {firstPress, buttons := [button]}
    | some _, some grab =>
      some (if grab.buttons.contains button then grab else {grab with buttons := button :: grab.buttons})
    | none, some grab =>
      let buttons := grab.buttons.filter (· != button)
      if buttons.isEmpty then none else some {grab with buttons}
    | none, none => none
  {s with pointerGrabs := next.elim remaining (fun grab => (seat, grab) :: remaining)}

structure State (σ : Type) where
  world : World σ
  roles : Id → Option Role := fun _ => none
  input : InputState := {}

def initial (data : σ) : State σ := {world := {data}}

def State.roleConflicts (s : State σ) (surface : Id) (role : Role) : Bool :=
  (s.roles surface).any (· != role)

def State.withData (s : State σ) (data : τ) : State τ :=
  ⟨s.world.withData data, s.roles, s.input⟩

inductive CoreOp where
  | bind (obj : Object) (version : Nat)
  | getRegistry (newId : Id)
  | createSurface (newId : Id)
  | createRegion (newId : Id) | editRegion (edit : RegionEdit)
  | setInputRegion (region : Option Id) | setOpaqueRegion (region : Option Id)
  | attach (nonNull : Bool) (x y : Int) | commit
  | offset (x y : Int)
  | scale (value : Int) | transform (value : Int)
  | foreignRole (surface : Id) (resource : Option Id) (iface : String)
  | destroy | inert
  deriving Repr

inductive Action (α : Type) where
  | core (op : CoreOp)
  | protocol (op : α)
  deriving Repr

structure Request (α : Type) where
  object : Id
  interface : String
  action : Action α
  deriving Repr

structure GapReason where
  name : String
  requiresError : Bool := false
  deriving Repr

structure MessagePattern where
  object : Id
  interface : String
  name : String
  arguments : List (Nat × Lean.Json) := []

structure Event where
  messages : List MessagePattern
  coalesce : Option String := none
  description : String := ""

-- The data device and the selection extension source descriptions require
-- “cancelled” when a source is replaced. A dead resource cannot receive it.
def selectionCancelled (source : Id) (iface : String) : Event :=
  {messages := [{object := source, interface := iface, name := "cancelled"}],
   description := "previous selection source cancelled"}

def World.select (w : World σ) (seat : Id) (kind : SelectionKind)
    (source : Option Id) : World σ × List Event :=
  let previous := w.selection seat kind
  let events := if previous == source then [] else
    (do
      let old ← previous
      let obj ← w.get old
      return selectionCancelled old obj.iface).toList
  ({w with selections := fun key => if key = (seat, kind) then source else w.selections key}, events)

structure Fault where
  object : Id
  interface : String
  code : Nat
  deriving Repr, BEq

inductive Outcome (σ : Type) where
  | ok (next : State σ) (required : List Event)
  | protocolError (fault : Fault)
  | unspecified (reason : GapReason)

inductive Decision (σ : Type) where
  | accept (w : World σ) (events : List Event := []) (give : Option (Id × Role) := none)
      (clauses : List String := [])
  | reject (fault : Fault) (clauses : List String := [])
  | gap (reason : GapReason) (clauses : List String := [])

def Decision.clauses : Decision σ → List String
  | .accept _ _ _ clauses | .reject _ clauses | .gap _ clauses => clauses

def Decision.withClauses (d : Decision σ) (extra : List String) : Decision σ :=
  match d with
  | .accept w events give clauses => .accept w events give (extra ++ clauses)
  | .reject fault clauses => .reject fault (extra ++ clauses)
  | .gap reason clauses => .gap reason (extra ++ clauses)

def Decision.ofClause (c : Clause Context (Decision σ)) (context : Context) : Decision σ :=
  (c.effect context).withClauses [c.id]

def Decision.withData (d : Decision σ) (f : σ → τ) : Decision τ :=
  match d with
  | .accept w events give clauses => .accept (w.withData (f w.data)) events give clauses
  | .reject fault clauses => .reject fault clauses
  | .gap reason clauses => .gap reason clauses

def err (id : Id) (iface : String) (code : Int) : Decision σ :=
  .reject ⟨id, iface, code.toNat⟩

-- wl_display.error: “object_id: object where the error occurred”. A stale
-- incarnation has no live wire recipient; normalize that error to display.
def badObject : Decision σ := err 1 "wl_display" 0
def badMethod : Decision σ := err 1 "wl_display" 1

def surfaceError (id : Id) (e : Wire.wl_surface.Enum_error) : Decision σ :=
  err id "wl_surface" e.value

def resolveFaults (overlap : String) (faults : List Fault) : Option (Decision σ) :=
  match faults with
  | [] => none
  | fault :: rest =>
    if rest.all (· == fault) then some (.reject fault)
    else some (.gap {name := overlap, requiresError := true})

def resolveClauseFaults (overlap : String) (clauses : List (Clause Context Fault))
    (phase : Phase) (context : Context) : Option (Decision σ) :=
  let active := Clause.active clauses phase [] context
  (resolveFaults overlap (active.map (·.effect context))).map
    (·.withClauses (active.map (·.id)))

private def surfaceAnchor (element quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", "wl_surface", element, quote⟩

structure SurfaceAttach where
  object : Id
  version : Nat
  x : Int
  y : Int

def attachOffsetClause : Clause SurfaceAttach Fault where
  id := "wl_surface.attach.invalid_offset"
  xml := surfaceAnchor "request/attach"
    "When the bound wl_surface version is 5 or higher, passing any non-zero x or y is a protocol violation, and will result in an 'invalid_offset' error being raised."
  phase := .arguments
  guard := Guard.ofDecidable (fun a => a.version ≥ 5 ∧ (a.x ≠ 0 ∨ a.y ≠ 0))
  effect a := ⟨a.object, "wl_surface", Wire.wl_surface.Enum_error.invalid_offset.value.toNat⟩

def attachError (id : Id) (s : Surface) (x y : Int) : Option (Decision σ) :=
  resolveClauseFaults "wl_surface.attach.overlap" [attachOffsetClause] .arguments ⟨id, s.version, x, y⟩

private def invalidScale : Clause (Id × Int) Fault where
  id := "wl_surface.set_buffer_scale.invalid_scale"
  xml := surfaceAnchor "request/set_buffer_scale"
    "If scale is not greater than 0 the invalid_scale protocol error is raised."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2 ≤ 0)
  effect c := ⟨c.1, "wl_surface", Wire.wl_surface.Enum_error.invalid_scale.value.toNat⟩

private def invalidTransform : Clause (Id × Int) Fault where
  id := "wl_surface.set_buffer_transform.invalid_transform"
  xml := surfaceAnchor "request/set_buffer_transform"
    "If transform is not one of the values from the wl_output.transform enum the invalid_transform protocol error is raised."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2 < 0 ∨ c.2 > 7)
  effect c := ⟨c.1, "wl_surface", Wire.wl_surface.Enum_error.invalid_transform.value.toNat⟩

private def pendingScale : Clause (World σ × Id × Surface × Nat) (Decision σ) where
  id := "wl_surface.set_buffer_scale.pending"
  xml := surfaceAnchor "request/set_buffer_scale" "wl_surface.set_buffer_scale changes the pending buffer scale."
  phase := .effect
  guard := Guard.ofDecidable fun (_, _, _, scale) => 0 < scale
  effect := fun (w, id, surface, scale) =>
    .accept (w.put id (.surface (surface.setPendingProperty (.bufferScale scale))))

private def pendingTransform : Clause (World σ × Id × Surface × Nat) (Decision σ) where
  id := "wl_surface.set_buffer_transform.pending"
  xml := surfaceAnchor "request/set_buffer_transform"
    "wl_surface.set_buffer_transform changes the pending buffer transformation."
  phase := .effect
  guard := Guard.ofDecidable fun (_, _, _, transform) => transform ≤ 7
  effect := fun (w, id, surface, transform) =>
    .accept (w.put id (.surface (surface.setPendingProperty (.bufferTransform transform))))

def invalidCommitSize : Clause (Id × Nat × (Nat × Nat)) (Decision σ) where
  id := "wl_surface.commit.invalid_size"
  xml := surfaceAnchor "request/attach"
    "This means that at commit time the supplied buffer size must be an integer multiple of the buffer_scale. If that's not the case, an invalid_size error is sent."
  phase := .state
  guard := Guard.ofDecidable fun (_, scale, width, height) => width % scale ≠ 0 ∨ height % scale ≠ 0
  effect c := surfaceError c.1 .invalid_size

def commitSizeFault (w : World σ) (id : Id) (surface : Surface) : Option (Decision σ) := do
  if surface.pendingBuffer != some true then none else do
    let buffer ← surface.pendingBufferId
    if w.dead.contains buffer then none else do
      let extent ← w.bufferExtent buffer
      let context := (id, surface.commit.bufferScale, extent)
      let clause : Clause _ (Decision σ) := invalidCommitSize
      if clause.test context then some (Decision.ofClause clause context) else none

theorem pendingScaleInvalidSize_example :
    let w := ({data := ()} : World Unit).setBufferExtent 4 (300, 199)
    let surface : Surface := {version := 6, pendingBuffer := some true, pendingBufferId := some 4}
    (commitSizeFault w 3 (surface.setPendingProperty (.bufferScale 100))).map Decision.clauses =
      some ["wl_surface.commit.invalid_size"] := rfl

#print axioms pendingScaleInvalidSize_example

private def destroyWithRole : Clause (Id × Surface) Fault where
  id := "wl_surface.destroy.defunct_role_object"
  xml := surfaceAnchor "description"
    "When a client wants to destroy a wl_surface, they must destroy this role object before the wl_surface, otherwise a defunct_role_object error is sent."
  phase := .state
  guard := Guard.ofBool (fun c => c.2.roleObject.isSome)
  effect c := ⟨c.1, "wl_surface", Wire.wl_surface.Enum_error.defunct_role_object.value.toNat⟩

def createRegistry : Clause (World σ × Id) (Decision σ) where
  id := "wl_display.get_registry.create"
  xml := ⟨"wayland/wayland.xml", "wl_display", "request/get_registry",
    "This request creates a registry object that allows the client to list and bind the global objects available from the compositor."⟩
  phase := .effect
  guard := Guard.ofBool fun (w, registry) => w.fresh registry
  effect := fun (w, registry) => .accept (w.put registry (.foreign "wl_registry"))

def createRegionClause : Clause (World σ × Id) (Decision σ) where
  id := "wl_compositor.create_region.create"
  xml := ⟨"wayland/wayland.xml", "wl_compositor", "request/create_region",
    "Ask the compositor to create a new region."⟩
  phase := .effect
  guard := Guard.ofBool fun (w, id) => w.fresh id
  effect := fun (w, id) => .accept ((w.put id (.foreign "wl_region")).putRegion id [])

private def regionEditFits (e : RegionEdit) : Bool := 0 ≤ e.rectangle.width && 0 ≤ e.rectangle.height

def addRegionClause : Clause (World σ × Id × Region × RegionEdit) (Decision σ) where
  id := "wl_region.add.union"
  xml := ⟨"wayland/wayland.xml", "wl_region", "request/add", "Add the specified rectangle to the region."⟩
  phase := .effect
  guard := Guard.ofBool fun (_, _, _, edit) => edit.add && regionEditFits edit
  effect := fun (w, id, region, edit) => .accept (w.putRegion id (edit :: region))

def subtractRegionClause : Clause (World σ × Id × Region × RegionEdit) (Decision σ) where
  id := "wl_region.subtract.difference"
  xml := ⟨"wayland/wayland.xml", "wl_region", "request/subtract", "Subtract the specified rectangle from the region."⟩
  phase := .effect
  guard := Guard.ofBool fun (_, _, _, edit) => !edit.add && regionEditFits edit
  effect := fun (w, id, region, edit) => .accept (w.putRegion id (edit :: region))

def destroyRegionClause : Clause (World σ × Id) (Decision σ) where
  id := "wl_region.destroy.invalidate_id"
  xml := ⟨"wayland/wayland.xml", "wl_region", "request/destroy", "Destroy the region.  This will invalidate the object ID."⟩
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id) => .accept (w.kill id)

def stageInputRegion : Clause (World σ × Id × Surface × Option Region) (Decision σ) where
  id := "wl_surface.set_input_region.copy_pending"
  xml := ⟨"wayland/wayland.xml", "wl_surface", "request/set_input_region",
    "Setting the pending input region has copy semantics, and the wl_region object can be destroyed immediately. A NULL wl_region causes the input region to be set to infinite."⟩
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id, surface, region) => .accept (w.put id (.surface (surface.setPendingProperty (.inputRegion region))))

def stageOpaqueRegion : Clause (World σ × Id × Surface × Option Region) (Decision σ) where
  id := "wl_surface.set_opaque_region.copy_pending"
  xml := ⟨"wayland/wayland.xml", "wl_surface", "request/set_opaque_region",
    "Setting the pending opaque region has copy semantics, and the wl_region object can be destroyed immediately. A NULL wl_region causes the pending opaque region to be set to empty."⟩
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id, surface, region) => .accept (w.put id (.surface (surface.setPendingProperty (.opaqueRegion (region.getD [])))))

private def regionArgument (w : World σ) : Option Id → Option (Option Region)
  | none => some none
  | some id => (w.region id).map some

def coreDecision (s : State σ) (id : Id) (obj : Object) (op : CoreOp) : Decision σ := Id.run do
  let w := s.world
  match obj, op with
  | .foreign "wl_display", .getRegistry registry =>
    return if createRegistry.test (w, registry) then Decision.ofClause createRegistry (w, registry) else badObject
  | .compositor v, .createSurface n =>
    -- “create a new surface”
    return if w.fresh n then .accept (w.put n (.surface {version := v})) else badObject
  | .compositor _, .createRegion n =>
    return if createRegionClause.test (w, n) then Decision.ofClause createRegionClause (w, n) else badObject
  | .foreign "wl_region", .editRegion edit =>
    let some old := w.region id | return badObject
    let ctx := (w, id, old, edit)
    if addRegionClause.test ctx then return Decision.ofClause addRegionClause ctx
    if subtractRegionClause.test ctx then return Decision.ofClause subtractRegionClause ctx
    -- add/subtract specify a “rectangle width” and “rectangle height” but
    -- do not specify a disposition for negative extents.
    return .gap {name := "wl_region.negativeExtent"}
  | .foreign "wl_region", .destroy => return Decision.ofClause destroyRegionClause (w, id)
  | .surface wl, .setInputRegion region =>
    let some copy := regionArgument w region | return badObject
    return Decision.ofClause stageInputRegion (w, id, wl, copy)
  | .surface wl, .setOpaqueRegion region =>
    let some copy := regionArgument w region | return badObject
    return Decision.ofClause stageOpaqueRegion (w, id, wl, copy)
  | .surface wl, .attach b x y =>
    if let some fault := attachError id wl x y then return fault
    -- “wl_surface.attach assigns the given wl_buffer as the pending wl_buffer”
    return .accept (w.put id (.surface {wl with pendingBuffer := some b, pendingBufferId := none}))
  | .surface wl, .commit =>
    -- “wl_surface.commit makes the pending wl_buffer the new surface contents”
    return (commitSizeFault w id wl).getD (.accept (w.put id (.surface wl.commit)))
  | .surface wl, .scale v =>
    if let some fault := resolveClauseFaults "wl_surface.set_buffer_scale.overlap" [invalidScale] .arguments (id, v) then
      return fault
    return Decision.ofClause pendingScale (w, id, wl, v.toNat)
  | .surface wl, .transform v =>
    if let some fault := resolveClauseFaults "wl_surface.set_buffer_transform.overlap" [invalidTransform] .arguments (id, v) then
      return fault
    return Decision.ofClause pendingTransform (w, id, wl, v.toNat)
  | .surface wl, .offset _ _ =>
    -- <request name="offset" since="5">. Rendered offsets are projected out.
    return if wl.version < 5 then badMethod else .accept w
  | .surface wl, .destroy =>
    return (resolveClauseFaults "wl_surface.destroy.overlap" [destroyWithRole] .state (id, wl)).getD (.accept (w.kill id))
  | .foreign _, .foreignRole sid rid iface =>
    -- Boundary projection: “Surface roles are given by requests in other interfaces”.
    if (w.surface sid).isNone then return badObject
    if s.roleConflicts sid iface then return badMethod
    if rid.any (!w.fresh ·) then return badObject
    let w := w.setRoleObject sid rid
    let w := rid.elim w (fun r => w.put r (.foreign iface))
    return .accept w [] (some (sid, iface))
  | .foreign _, .destroy =>
    -- “Destroying the role object does not remove the role from the wl_surface”.
    let clear (entry : Id × Object) : Id × Object := match entry with
      | (i, .surface wl) =>
        (i, .surface (if wl.roleObject == some id then {wl with roleObject := none} else wl))
      | other => other
    return .accept ({w with live := w.live.map clear}.kill id)
  | .seat _, .destroy =>
    -- “Using this request a client can tell the server that it is not going
    -- to use the seat object anymore.”
    return .accept (w.kill id)
  | _, .inert => return .accept w -- explicitly projected-out state/side effects
  | _, _ => return badMethod

abbrev Rules (σ α : Type) := State σ → Id → Object → Action α → Option (Decision σ)

def remember (roles : Id → Option Role) (give : Option (Id × Role)) (id : Id) : Option Role :=
  (roles id).or (give.bind fun (surface, role) => if id == surface then some role else none)

def resolve (s : State σ) : Decision σ → Outcome σ
  | .accept w ev role _ =>
    .ok {s with
      world := w
      roles := remember s.roles role
      input := s.input.retainFocus w} ev
  | .reject error _ => .protocolError error
  | .gap reason _ => .unspecified reason

def World.liveRecipient (w : World σ) (m : MessagePattern) : Bool :=
  !w.dead.contains m.object && (w.get m.object).any (·.iface == m.interface)

private def checkDecision (s : State σ) : Decision σ → Decision σ
  | .accept w events give clauses =>
    if events.any (fun e => e.messages.any (!w.liveRecipient ·)) then
      .gap {name := "core.eventWithoutLiveRecipient"}
    else if give.any (fun (surface, role) => s.roleConflicts surface role) then
      -- “Once a role is assigned, the surface can never take another role.”
      .gap {name := "core.incompatibleRole", requiresError := true}
    else if give.any (fun (surface, role) =>
        ((s.world.surface surface).bind (·.roleReservation)).any (!·.allowed.contains role)) then
      -- xdg_surface: “may not be assigned any role not based on xdg_surface”.
      .gap {name := "core.roleReserved"}
    else .accept w events give clauses
  | other => other

private def routeRequest (rules : Rules σ α) (s : State σ) (r : Request α) : Decision σ := Id.run do
  -- “Deletes the surface and invalidates its object ID”; display.invalid_object:
  -- “server couldn't find object”. The guard precedes all protocol dispatch.
  if s.world.dead.contains r.object then return badObject
  if let .core (.bind obj _) := r.action then
    -- wl_registry.bind: “Binds a new, client-created object to the server using
    -- the specified name as the identifier.” Also used for opaque prerequisites.
    if !s.world.fresh r.object || obj.iface != r.interface then return badObject
    match obj with
    | .surface _ => return badMethod
    | _ => return (rules s r.object obj r.action).getD (.accept (s.world.put r.object obj))
  let some obj := s.world.get r.object | return badObject
  if obj.iface != r.interface then return badObject
  if let some decision := rules s r.object obj r.action then return decision
  return match r.action with
    | .core op => coreDecision s r.object obj op
    | .protocol _ => badMethod

def decideRequest (rules : Rules σ α) (s : State σ) (r : Request α) : Decision σ :=
  checkDecision s (routeRequest rules s r)

theorem acceptedDecision_guards (h : decideRequest rules s r = .accept w events give clauses) :
    (∀ e ∈ events, ∀ m ∈ e.messages, w.liveRecipient m = true) ∧
    (∀ surface role, give = some (surface, role) → s.roleConflicts surface role = false) := by
  unfold decideRequest at h
  generalize routeRequest rules s r = decision at h
  cases decision with
  | reject => cases h
  | gap => cases h
  | accept proposed outputs roleClaim tags =>
    simp only [checkDecision] at h
    split at h
    · contradiction
    rename_i safeEvents
    split at h
    · contradiction
    rename_i safeRoles
    split at h
    · contradiction
    cases h
    constructor
    · intro e he m hm
      cases live : w.liveRecipient m with
      | true => rfl
      | false =>
        exact (safeEvents (List.any_eq_true.mpr
          ⟨e, he, List.any_eq_true.mpr ⟨m, hm, by simp [live]⟩⟩)).elim
    · intro surface role claimed
      subst give
      simpa using safeRoles

def step (rules : Rules σ α) (s : State σ) (r : Request α) : Outcome σ :=
  resolve s (decideRequest rules s r)

theorem stepKeepsRole {id : Id} (h : step rules s r = .ok next events)
    (old : s.roles id = some role) : next.roles id = some role := by
  unfold step at h
  cases hd : decideRequest rules s r <;> simp [resolve, hd] at h
  rcases h with ⟨rfl, _⟩
  simp [remember, old]

theorem stepRejectsDead (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step rules s r ≠ .ok next events := by
  intro next events h
  simp only [step, decideRequest, routeRequest, dead, ite_true, Id.run, pure,
    checkDecision, resolve, badObject, err] at h
  cases h

theorem stepRequiresLiveRecipients (accepted : step rules s r = .ok next events) :
    ∀ e ∈ events, ∀ m ∈ e.messages, next.world.liveRecipient m = true := by
  unfold step at accepted
  cases h : decideRequest rules s r <;> simp [h, resolve] at accepted
  obtain ⟨rfl, rfl⟩ := accepted
  exact (acceptedDecision_guards h).1

theorem grantedRole_compatible
    (accepted : decideRequest rules s r = .accept w events (some (surface, role)) clauses)
    (prior : s.roles surface = some old) : old = role := by
  have compatible := (acceptedDecision_guards accepted).2 surface role rfl
  simpa [State.roleConflicts, prior] using compatible

theorem select_owns (w : World σ) (seat : Id) (kind : SelectionKind) (source : Option Id) :
    (w.select seat kind source).1.selection seat kind = source := by
  simp [World.select, World.selection]

theorem select_frames (w : World σ) (source : Option Id)
    (other : (otherSeat, otherKind) ≠ (seat, kind)) :
    (w.select seat kind source).1.selection otherSeat otherKind = w.selection otherSeat otherKind := by
  simp [World.select, World.selection, other]

theorem select_cancels_previous (w : World σ)
    (prior : w.selection seat kind = some previous) (live : w.get previous = some object)
    (different : source ≠ some previous) :
    w.select seat kind source =
      ((w.select seat kind source).1, [selectionCancelled previous object.iface]) := by
  unfold World.select
  simp [prior, live, Ne.symm different]

theorem select_retains_without_cancel (w : World σ) (prior : w.selection seat kind = source) :
    (w.select seat kind source).2 = [] := by
  simp [World.select, prior]

theorem select_shared_projection (w : World σ) (data : τ) :
    (w.withData data).select seat kind source =
      (((w.select seat kind source).1).withData data, (w.select seat kind source).2) := rfl

theorem kill_clears_selection {w : World σ} (owns : w.selection seat kind = some source) :
    (w.kill source).selection seat kind = none := by
  change (w.selection seat kind).filter (· != source) = none
  simp [owns]

#print axioms acceptedDecision_guards
#print axioms grantedRole_compatible
#print axioms stepRequiresLiveRecipients
#print axioms select_owns
#print axioms select_frames
#print axioms select_cancels_previous
#print axioms select_retains_without_cancel
#print axioms select_shared_projection
#print axioms kill_clears_selection
#print axioms stepKeepsRole
#print axioms stepRejectsDead

end Wayland
