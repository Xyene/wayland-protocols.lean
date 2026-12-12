import Wayland.Core
import Wayland.Wire.LayerShell

namespace Wayland.LayerShell

open Wire

abbrev managerIface := "zwlr_layer_shell_v1"
abbrev surfaceIface := "zwlr_layer_surface_v1"

structure Settings where
  layer : Nat
  width : Nat := 0
  height : Nat := 0
  anchor : Nat := 0
  exclusiveZone : Int := 0
  margins : Int × Int × Int × Int := (0, 0, 0, 0)
  keyboardInteractivity : Nat := 0
  exclusiveEdge : Option Nat := none
  deriving Repr, BEq

def Settings.validSize (settings : Settings) : Bool :=
  (settings.width != 0 || (settings.anchor &&& 12) == 12) &&
    (settings.height != 0 || (settings.anchor &&& 3) == 3)

def Settings.edgeIsAnchored (settings : Settings) (edge : Nat) : Bool :=
  [1, 2, 4, 8].contains edge && (settings.anchor &&& edge) == edge

-- A positive zone without a unique anchored edge is treated like zero.
-- The region's geometry and policy are deliberately server-selected.
def Settings.effectiveExclusiveZone (settings : Settings) : Int :=
  if settings.exclusiveZone <= 0 then settings.exclusiveZone
  else
    let applies := match settings.exclusiveEdge with
      | some edge => settings.edgeIsAnchored edge
      | none => [1, 2, 4, 8, 7, 11, 13, 14].contains settings.anchor
    if applies then settings.exclusiveZone else 0

inductive Phase where
  | fresh | configuring | configured | mapped | closed
  deriving Repr, BEq, DecidableEq

instance : LawfulBEq Phase where
  rfl {a} := by cases a <;> rfl
  eq_of_beq {a b} := by cases a <;> cases b <;> decide

structure LayerSurface where
  surface : Id
  version : Nat
  output : Option Id
  namespaceName : String
  initialLayer : Nat
  pending : Settings
  current : Settings
  phase : Phase := .fresh
  configures : List Serial := []
  respondingTo : Option Serial := none
  deriving Repr

def LayerSurface.reset (l : LayerSurface) : LayerSurface :=
  {l with
    pending := {layer := l.initialLayer}
    current := {layer := l.initialLayer}
    phase := .fresh
    configures := []
    respondingTo := none}

def LayerSurface.commit (l : LayerSurface) (buffer : Bool) : LayerSurface :=
  if l.phase == .closed then l
  else if l.phase == .mapped && !buffer then l.reset
  else
    let phase :=
      if l.phase == .fresh then .configuring
      else if l.phase == .configured && buffer then .mapped
      else l.phase
    {l with current := l.pending, phase, respondingTo := none}

structure Data where
  managers : List (Id × Nat) := []
  surfaces : List (Id × LayerSurface) := []
  deriving Repr

def findLayer (w : World Data) (id : Id) : Option LayerSurface :=
  w.data.surfaces.lookup id

def putLayer (w : World Data) (id : Id) (l : LayerSurface) : World Data :=
  w.withData {w.data with surfaces := (id, l) :: w.data.surfaces.filter (·.1 != id)}

def dropLayer (w : World Data) (id : Id) : World Data :=
  w.withData {w.data with surfaces := w.data.surfaces.filter (·.1 != id)}

inductive Op where
  | getLayerSurface (newId surface : Id) (output : Option Id) (layer : Nat)
      (namespaceName : String) (version : Nat)
  | setSize (width height : Nat)
  | setAnchor (anchor : Nat)
  | setExclusiveZone (zone : Int)
  | setMargin (top right bottom left : Int)
  | setKeyboardInteractivity (mode : Nat)
  | getPopup (popup : Id)
  | ackConfigure (serial : Serial)
  | setLayer (layer : Nat)
  | setExclusiveEdge (edge : Nat)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/wlr-layer-shell-unstable-v1.xml", iface, element, quote⟩

private def managerFault (id : Id) (code : zwlr_layer_shell_v1.Enum_error) : Fault :=
  ⟨id, managerIface, code.value.toNat⟩

private def surfaceFault (id : Id) (code : zwlr_layer_surface_v1.Enum_error) : Fault :=
  ⟨id, surfaceIface, code.value.toNat⟩

private def gap (name : String) (requiresError := false) : Decision Data :=
  .gap {name := "layerShell." ++ name, requiresError}

def whenEnabled (clause : Clause Context (Decision Data)) (context : Context) :
    Option (Decision Data) :=
  if clause.test context then some (Decision.ofClause clause context) else none

private def configureEvent (id : Id) : Event :=
  {messages := [⟨id, surfaceIface, "configure", []⟩],
   description := s!"layer_surface.configure {id}"}

structure Construction where
  state : State Data
  manager : Id
  newId : Id
  surface : Id
  wl : Surface
  output : Option Id
  layer : Nat
  namespaceName : String
  version : Nat

def incompatibleRole : Clause Construction Fault where
  id := "zwlr_layer_shell_v1.get_layer_surface.role"
  xml := anchor managerIface "request/get_layer_surface"
    "This assigns the role of layer_surface, or raises a protocol error if another role is already assigned."
  phase := .state
  guard := Guard.ofBool (fun c => c.state.roleConflicts c.surface surfaceIface)
  effect c := managerFault c.manager .role

def bufferedSurface : Clause Construction Fault where
  id := "zwlr_layer_shell_v1.get_layer_surface.already_constructed"
  xml := anchor managerIface "request/get_layer_surface"
    "Creating a layer surface from a wl_surface which has a buffer attached or committed is a client error"
  phase := .state
  guard := Guard.ofBool (fun c => c.wl.pendingBuffer == some true || c.wl.buffer)
  effect c := managerFault c.manager .already_constructed

def invalidInitialLayer : Clause Construction Fault where
  id := "zwlr_layer_shell_v1.get_layer_surface.invalid_layer"
  xml := anchor managerIface "enum/error/entry/invalid_layer" "layer value is invalid"
  phase := .state
  guard := Guard.ofDecidable (fun c => c.layer > 3)
  effect c := managerFault c.manager .invalid_layer

def duplicateLayer : Clause Construction (Decision Data) where
  id := "zwlr_layer_shell_v1.get_layer_surface.duplicate"
  xml := ⟨"wayland/wayland.xml", "wl_surface", "description",
    "Giving the current role again is allowed, unless explicitly forbidden by the relevant interface specification."⟩
  phase := .state
  guard := Guard.ofBool (fun c => c.wl.roleObject.isSome &&
    !c.state.roleConflicts c.surface surfaceIface)
  effect _ := gap "duplicateLayerResource"

def constructionFaults (context : Construction) : Option (Decision Data) :=
  let faults := resolveClauseFaults "layerShell.constructorPrecedence"
    [incompatibleRole, bufferedSurface, invalidInitialLayer] .state context
  match whenEnabled duplicateLayer context, faults with
  | some duplicate, some rejection =>
    some ((gap "constructorPrecedence" true).withClauses (duplicate.clauses ++ rejection.clauses))
  | some duplicate, none => some duplicate
  | none, _ => faults

private def makeLayer : Clause Construction (Decision Data) where
  id := "zwlr_layer_shell_v1.get_layer_surface.assign_role"
  xml := anchor managerIface "request/get_layer_surface"
    "Create a layer surface for an existing surface."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let settings : Settings := {layer := c.layer}
    let w := c.state.world.put c.newId (.foreign surfaceIface)
    let next := putLayer (w.setRoleObject c.surface (some c.newId)) c.newId {
      surface := c.surface
      version := c.version
      output := c.output
      namespaceName := c.namespaceName
      initialLayer := c.layer
      pending := settings
      current := settings}
    .accept next [] (some (c.surface, surfaceIface))

def createLayer (s : State Data) (id n surface : Id) (output : Option Id)
    (layer : Nat) (namespaceName : String) (version : Nat) : Decision Data := Id.run do
  let w := s.world
  let some wl := w.surface surface | return badObject
  if !w.fresh n then return badObject
  if output.any (fun out => (w.get out).map Object.iface != some "wl_output") then return badObject
  let context : Construction := ⟨s, id, n, surface, wl, output, layer, namespaceName, version⟩
  if let some fault := constructionFaults context then return fault
  return Decision.ofClause makeLayer context

structure RequestContext where
  world : World Data
  id : Id
  layer : LayerSurface

private def RequestContext.update (c : RequestContext) (f : Settings → Settings) : Decision Data :=
  .accept (putLayer c.world c.id {c.layer with pending := f c.layer.pending})

def ignoreClosed : Clause RequestContext (Decision Data) where
  id := "zwlr_layer_surface_v1.closed.ignore_changes"
  xml := anchor surfaceIface "event/closed" "Further changes to the surface will be ignored."
  phase := .state
  guard := Guard.ofDecidable (fun c => c.layer.phase = .closed)
  effect c := .accept c.world

private def setSizeClause : Clause (RequestContext × Nat × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_size.pending"
  xml := anchor surfaceIface "request/set_size" "Size is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := c.1.update fun p => {p with width := c.2.1, height := c.2.2}

private def invalidAnchor : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_anchor.invalid_anchor"
  xml := anchor surfaceIface "enum/error/entry/invalid_anchor" "anchor bitfield is invalid"
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2 > 15)
  effect c := .reject (surfaceFault c.1.id .invalid_anchor)

private def setAnchorClause : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_anchor.pending"
  xml := anchor surfaceIface "request/set_anchor" "Anchor is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.2 ≤ 15)
  effect c := c.1.update fun p => {p with anchor := c.2}

private def setZoneClause : Clause (RequestContext × Int) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_exclusive_zone.pending"
  xml := anchor surfaceIface "request/set_exclusive_zone" "Exclusive zone is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := c.1.update fun p => {p with exclusiveZone := c.2}

private def setMarginClause : Clause (RequestContext × (Int × Int × Int × Int)) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_margin.pending"
  xml := anchor surfaceIface "request/set_margin" "Margin is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := c.1.update fun p => {p with margins := c.2}

def invalidInteractivity : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_keyboard_interactivity.invalid_mode"
  xml := anchor surfaceIface "enum/error/entry/invalid_keyboard_interactivity" "keyboard interactivity is invalid"
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2 > 2)
  effect c := .reject (surfaceFault c.1.id .invalid_keyboard_interactivity)

def unavailableInteractivity : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_keyboard_interactivity.legacy_mode"
  xml := anchor surfaceIface "enum/keyboard_interactivity/entry/on_demand" "since=\"4\""
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2 = 2 ∧ c.1.layer.version < 4)
  effect _ := gap "legacyKeyboardMode"

private def setInteractivityClause : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_keyboard_interactivity.pending"
  xml := anchor surfaceIface "request/set_keyboard_interactivity"
    "Keyboard interactivity is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.2 ≤ 2 ∧ (c.2 = 2 → c.1.layer.version ≥ 4))
  effect c := c.1.update fun p => {p with keyboardInteractivity := c.2}

structure Parenting where
  context : RequestContext
  popup : Id
  link : PopupLink

def invalidPopupParent : Clause Parenting (Decision Data) where
  id := "zwlr_layer_surface_v1.get_popup.invalid_parent"
  xml := anchor surfaceIface "request/get_popup"
    "This popup should have been created via xdg_surface::get_popup with the parent set to NULL, and this request must be invoked before committing the popup's initial state."
  phase := .state
  guard := Guard.ofBool (fun c => !c.link.usesNullParent ||
    c.link.externalParent.isSome || c.link.initialCommitted)
  effect _ := gap "invalidPopupParent"

def assignPopupParent : Clause Parenting (Decision Data) where
  id := "zwlr_layer_surface_v1.get_popup.assign_parent"
  xml := anchor surfaceIface "request/get_popup" "This assigns an xdg_popup's parent to this layer_surface."
  phase := .effect
  guard := Guard.ofBool (fun c => !invalidPopupParent.test c)
  effect c := .accept (c.context.world.putPopup c.popup
    {c.link with externalParent := some c.context.layer.surface})

def unknownSerial : Clause (RequestContext × Serial) (Decision Data) where
  id := "zwlr_layer_surface_v1.ack_configure.unknown_serial"
  xml := anchor surfaceIface "request/ack_configure" "passing along the serial of the configure event"
  phase := .state
  guard := Guard.ofBool (fun c => !c.1.layer.configures.contains c.2)
  effect _ := gap "unknownConfigureSerial"

def duplicateSerial : Clause (RequestContext × Serial) (Decision Data) where
  id := "zwlr_layer_surface_v1.ack_configure.duplicate_serial"
  xml := anchor surfaceIface "request/ack_configure"
    "A client may send multiple ack_configure requests before committing, but only the last request sent before a commit indicates which configure event the client really is responding to."
  phase := .state
  guard := Guard.ofBool (fun c => c.1.layer.configures.contains c.2 &&
    c.1.layer.respondingTo == some c.2)
  effect _ := gap "duplicateConfigureSerial"

private def ackClause : Clause (RequestContext × Serial) (Decision Data) where
  id := "zwlr_layer_surface_v1.ack_configure.respond"
  xml := anchor surfaceIface "request/ack_configure"
    "only the last request sent before a commit indicates which configure event the client really is responding to"
  phase := .effect
  guard := Guard.ofBool (fun c => !(unknownSerial.test c || duplicateSerial.test c))
  effect c :=
    let l := c.1.layer
    let phase := if l.phase == .configuring then .configured else l.phase
    .accept (putLayer c.1.world c.1.id {l with phase, respondingTo := some c.2})

private def unboundLayerVersion : Clause RequestContext (Decision Data) where
  id := "zwlr_layer_surface_v1.set_layer.since"
  xml := anchor surfaceIface "request/set_layer" "since=\"2\""
  phase := .receiver
  guard := Guard.ofDecidable (fun c => c.layer.version < 2)
  effect _ := badMethod

private def invalidLayerUpdate : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_layer.invalid_layer"
  xml := anchor managerIface "enum/error/entry/invalid_layer" "layer value is invalid"
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2 > 3)
  effect _ := gap "invalidSetLayer" true

private def setLayerClause : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_layer.pending"
  xml := anchor surfaceIface "request/set_layer" "Layer is double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.1.layer.version ≥ 2 ∧ c.2 ≤ 3)
  effect c := c.1.update fun p => {p with layer := c.2}

private def unboundExclusiveEdgeVersion : Clause RequestContext (Decision Data) where
  id := "zwlr_layer_surface_v1.set_exclusive_edge.since"
  xml := anchor surfaceIface "request/set_exclusive_edge" "since=\"5\""
  phase := .receiver
  guard := Guard.ofDecidable (fun c => c.layer.version < 5)
  effect _ := badMethod

def automaticEdge : Clause Nat (Decision Data) where
  id := "zwlr_layer_surface_v1.set_exclusive_edge.automatic"
  xml := anchor surfaceIface "request/set_exclusive_edge"
    "The exclusive edge will be automatically deduced from anchor points when possible"
  phase := .arguments
  guard := Guard.ofDecidable (· = 0)
  effect _ := gap "automaticExclusiveEdge"

def edgeBitfield : Clause Nat (Decision Data) where
  id := "zwlr_layer_surface_v1.set_exclusive_edge.bitfield"
  xml := anchor surfaceIface "request/set_exclusive_edge"
    "The edge must be one the surface is anchored to, otherwise the invalid_exclusive_edge protocol error will be raised."
  phase := .arguments
  guard := Guard.ofBool (fun edge => edge != 0 && ![1, 2, 4, 8].contains edge)
  effect _ := gap "exclusiveEdgeBitfield"

private def setEdgeClause : Clause (RequestContext × Nat) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_exclusive_edge.pending"
  xml := anchor surfaceIface "description"
    "will be applied at the time wl_surface.commit of the corresponding wl_surface is called"
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.layer.version ≥ 5 && [1, 2, 4, 8].contains c.2)
  effect c := c.1.update fun p => {p with exclusiveEdge := some c.2}

def closedInvalidAnchor : Clause (RequestContext × Op) (Decision Data) where
  id := "zwlr_layer_surface_v1.set_anchor.invalid_while_closed"
  xml := anchor surfaceIface "event/closed" "Further changes to the surface will be ignored."
  phase := .state
  guard := Guard.ofBool (fun c => c.1.layer.phase == .closed &&
    match c.2 with
    | .setAnchor value => invalidAnchor.test (c.1, value)
    | _ => false)
  effect _ := gap "invalidAnchorAfterClosed"

-- The closed event leaves every malformed change equally open, not only anchors.
def closedMalformedChange : Clause (RequestContext × Op) (Decision Data) where
  id := "zwlr_layer_surface_v1.closed.malformed_change"
  xml := anchor surfaceIface "event/closed" "Further changes to the surface will be ignored."
  phase := .state
  guard := Guard.ofBool (fun c => c.1.layer.phase == .closed &&
    match c.2 with
    | .setKeyboardInteractivity mode => invalidInteractivity.test (c.1, mode)
    | .setLayer layer => invalidLayerUpdate.test (c.1, layer)
    | .setExclusiveEdge edge => edgeBitfield.test edge
    | _ => false)
  effect _ := gap "malformedChangeAfterClosed"

def layerRequest (w : World Data) (id : Id) (l : LayerSurface) (op : Op) : Decision Data := Id.run do
  let context : RequestContext := ⟨w, id, l⟩
  if let some unresolved := whenEnabled closedInvalidAnchor (context, op) then return unresolved
  if let some unresolved := whenEnabled closedMalformedChange (context, op) then return unresolved
  if let some ignored := whenEnabled ignoreClosed context then return ignored
  match op with
  | .setSize width height => return Decision.ofClause setSizeClause (context, width, height)
  | .setAnchor value =>
    let c := (context, value)
    return (whenEnabled invalidAnchor c).getD (Decision.ofClause setAnchorClause c)
  | .setExclusiveZone zone => return Decision.ofClause setZoneClause (context, zone)
  | .setMargin top right bottom left =>
    return Decision.ofClause setMarginClause (context, top, right, bottom, left)
  | .setKeyboardInteractivity mode =>
    let c := (context, mode)
    return ((whenEnabled invalidInteractivity c).or (whenEnabled unavailableInteractivity c)).getD
      (Decision.ofClause setInteractivityClause c)
  | .getPopup popup =>
    if (w.get popup).map Object.iface != some "xdg_popup" then return badObject
    let some link := w.popup popup | return gap "popupLinkUnavailable"
    let c : Parenting := ⟨context, popup, link⟩
    return (whenEnabled invalidPopupParent c).getD (Decision.ofClause assignPopupParent c)
  | .ackConfigure serial =>
    let c := (context, serial)
    return ((whenEnabled unknownSerial c).or (whenEnabled duplicateSerial c)).getD
      (Decision.ofClause ackClause c)
  | .setLayer layer =>
    if let some unavailable := whenEnabled unboundLayerVersion context then return unavailable
    let c := (context, layer)
    return (whenEnabled invalidLayerUpdate c).getD (Decision.ofClause setLayerClause c)
  | .setExclusiveEdge edge =>
    if let some unavailable := whenEnabled unboundExclusiveEdgeVersion context then return unavailable
    return ((whenEnabled automaticEdge edge).or (whenEnabled edgeBitfield edge)).getD
      (Decision.ofClause setEdgeClause (context, edge))
  | .getLayerSurface .. => return badMethod

structure CommitContext where
  request : RequestContext
  committed : Surface

private def CommitContext.unmapping (c : CommitContext) : Bool :=
  c.request.layer.phase == .mapped && !c.committed.buffer

def commitBeforeAck : Clause CommitContext (Decision Data) where
  id := "zwlr_layer_surface_v1.commit.buffer_before_ack"
  xml := anchor managerIface "request/get_layer_surface"
    "The client must acknowledge it and is then allowed to attach a buffer to map the surface."
  phase := .state
  guard := Guard.ofBool (fun c => c.committed.buffer &&
    (c.request.layer.phase == .fresh || c.request.layer.phase == .configuring))
  effect _ := gap "bufferBeforeAck"

def commitInvalidSize : Clause CommitContext Fault where
  id := "zwlr_layer_surface_v1.commit.invalid_size"
  xml := anchor surfaceIface "request/set_size"
    "You must set your anchor to opposite edges in the dimensions you omit; not doing so is a protocol error."
  phase := .state
  guard := Guard.ofBool (fun c => !c.unmapping && !c.request.layer.pending.validSize)
  effect c := surfaceFault c.request.id .invalid_size

def commitInvalidEdge : Clause CommitContext Fault where
  id := "zwlr_layer_surface_v1.commit.invalid_exclusive_edge"
  xml := anchor surfaceIface "request/set_exclusive_edge"
    "The edge must be one the surface is anchored to, otherwise the invalid_exclusive_edge protocol error will be raised."
  phase := .state
  guard := Guard.ofBool (fun c => !c.unmapping &&
    c.request.layer.pending.exclusiveEdge.any (!c.request.layer.pending.edgeIsAnchored ·))
  effect c := surfaceFault c.request.id .invalid_exclusive_edge

def commitFaults (c : CommitContext) : Option (Decision Data) :=
  let settings := resolveClauseFaults "layerShell.commitPrecedence"
    [commitInvalidSize, commitInvalidEdge] .state c
  match whenEnabled commitBeforeAck c, settings with
  | some early, some badSettings =>
    some ((gap "commitPrecedence" true).withClauses (early.clauses ++ badSettings.clauses))
  | some early, none => some early
  | none, _ => settings

private def applyCommit (c : CommitContext) (events : List Event := []) : Decision Data :=
  let request := c.request
  let next := request.layer.commit c.committed.buffer
  let w := request.world.put request.layer.surface (.surface {c.committed with mapped := next.phase == .mapped})
  .accept (putLayer w request.id next) events

private def initialCommitClause : Clause CommitContext (Decision Data) where
  id := "zwlr_layer_surface_v1.commit.initial_configure"
  xml := anchor managerIface "request/get_layer_surface"
    "The compositor will reply with a layer_surface.configure event."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.request.layer.phase = .fresh)
  effect c := applyCommit c [configureEvent c.request.id]

private def unmapClause : Clause CommitContext (Decision Data) where
  id := "zwlr_layer_surface_v1.commit.unmap"
  xml := anchor surfaceIface "description"
    "The layer_surface returns to the state it had right after layer_shell.get_layer_surface."
  phase := .effect
  guard := Guard.ofBool CommitContext.unmapping
  effect c := applyCommit c

private def applySettingsClause : Clause CommitContext (Decision Data) where
  id := "zwlr_layer_surface_v1.commit.apply_settings"
  xml := anchor surfaceIface "description"
    "Layer surface state (layer, size, anchor, exclusive zone, margin, interactivity) is double-buffered, and will be applied at the time wl_surface.commit of the corresponding wl_surface is called."
  phase := .effect
  guard := Guard.ofBool (fun c => c.request.layer.phase != .closed &&
    c.request.layer.phase != .fresh && !c.unmapping)
  effect c := applyCommit c

def layerCommit (w : World Data) (id : Id) (l : LayerSurface) (wl : Surface) : Decision Data := Id.run do
  let request : RequestContext := ⟨w, id, l⟩
  if let some ignored := whenEnabled ignoreClosed request then return ignored
  let c : CommitContext := ⟨request, wl.commit⟩
  if let some fault := commitFaults c then return fault
  return ((whenEnabled initialCommitClause c).or (whenEnabled unmapClause c)).getD
    (Decision.ofClause applySettingsClause c)

def attachBeforeConfigure : Clause (RequestContext × Bool) (Decision Data) where
  id := "zwlr_layer_surface_v1.attach.before_configure"
  xml := anchor managerIface "request/get_layer_surface"
    "any attempts by a client to attach or manipulate a buffer prior to the first layer_surface.configure call must also be treated as errors."
  phase := .state
  guard := Guard.ofBool (fun c => c.2 && (c.1.layer.phase == .fresh ||
    (c.1.layer.phase == .configuring && c.1.layer.configures.isEmpty)))
  effect _ := gap "bufferBeforeConfigure" true

def attachBeforeAck : Clause (RequestContext × Bool) (Decision Data) where
  id := "zwlr_layer_surface_v1.attach.before_ack"
  xml := anchor managerIface "request/get_layer_surface"
    "The client must acknowledge it and is then allowed to attach a buffer to map the surface."
  phase := .state
  guard := Guard.ofBool (fun c => c.2 &&
    c.1.layer.phase == .configuring && !c.1.layer.configures.isEmpty)
  effect _ := gap "bufferBeforeAck"

def layerCore (s : State Data) (surface : Id) (wl : Surface) (op : CoreOp) :
    Option (Decision Data) := do
  let id ← wl.roleObject
  let l ← findLayer s.world id
  let context : RequestContext := ⟨s.world, id, l⟩
  match op with
  | .attach nonNull x y =>
    if let some ignored := whenEnabled ignoreClosed context then return ignored
    let offset := attachError surface wl x y
    let timing := (whenEnabled attachBeforeConfigure (context, nonNull)).or
      (whenEnabled attachBeforeAck (context, nonNull))
    match offset, timing with
    | some offset, some timing =>
      some ((gap "attachPrecedence" true).withClauses (offset.clauses ++ timing.clauses))
    | none, _ => timing
    | _, none => offset
  | .commit => some (layerCommit s.world id l wl)
  | _ => none

private def releaseManager : Clause (World Data × Id) (Decision Data) where
  id := "zwlr_layer_shell_v1.destroy.release_manager"
  xml := anchor managerIface "request/destroy"
    "Objects that have been created through this instance are not affected."
  phase := .effect
  guard := Guard.ofBool (fun c => (c.1.data.managers.lookup c.2).any (· ≥ 3))
  effect c :=
    let w := c.1.kill c.2
    .accept (w.withData {w.data with managers := w.data.managers.filter (·.1 != c.2)})

private def unavailableManagerDestroy : Clause (World Data × Id) (Decision Data) where
  id := "zwlr_layer_shell_v1.destroy.since"
  xml := anchor managerIface "request/destroy" "since=\"3\""
  phase := .receiver
  guard := Guard.ofBool (fun c => (c.1.data.managers.lookup c.2).any (· < 3))
  effect _ := badMethod

private def retireLayer : Clause RequestContext (Decision Data) where
  id := "zwlr_layer_surface_v1.destroy.release_role_object"
  xml := anchor surfaceIface "request/destroy" "This request destroys the layer surface."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let w := match c.world.surface c.layer.surface with
      | some wl => c.world.put c.layer.surface (.surface {wl with
          roleObject := none, mapped := false, buffer := false, pendingBuffer := none
          bufferId := none, pendingBufferId := none})
      | none => c.world
    .accept (dropLayer (w.kill c.id) c.id)

def rules : Rules Data Op := fun s id obj action =>
  match obj, action with
  | .foreign iface, .core (.bind obj version) =>
    if iface == managerIface then
      let w := s.world.put id obj
      some (.accept (w.withData {w.data with managers := (id, version) :: w.data.managers}))
    else none
  | .foreign iface, .protocol (.getLayerSurface n surface output layer namespaceName version) =>
    if iface == managerIface then some (createLayer s id n surface output layer namespaceName
      ((s.world.data.managers.lookup id).getD version))
    else none
  | .foreign iface, .core .destroy =>
    if iface == managerIface then
      (whenEnabled unavailableManagerDestroy (s.world, id)).or
        (whenEnabled releaseManager (s.world, id))
    else if iface == surfaceIface then do
      let l ← findLayer s.world id
      return Decision.ofClause retireLayer ⟨s.world, id, l⟩
    else none
  | .foreign iface, .protocol op =>
    if iface == surfaceIface then (findLayer s.world id).map (fun l => layerRequest s.world id l op)
    else none
  | .surface wl, .core op => layerCore s id wl op
  | _, _ => none

inductive Observation where
  | configure (id : Id) (serial : Serial)
  | closed (id : Id)

def receiveConfigure : Clause (RequestContext × Serial) (World Data) where
  id := "zwlr_layer_surface_v1.configure.remember_serial"
  xml := anchor surfaceIface "event/configure"
    "Clients should arrange their surface for the new states, and then send an ack_configure request with the serial sent in this configure event at some point before committing the new surface."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.1.layer.phase ≠ .closed)
  effect c := putLayer c.1.world c.1.id
    {c.1.layer with configures := c.2 :: c.1.layer.configures}

def closeLayer : Clause RequestContext (World Data) where
  id := "zwlr_layer_surface_v1.closed.unmap"
  xml := anchor surfaceIface "event/closed"
    "The closed event is sent by the compositor when the surface will no longer be shown."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let w := match c.world.surface c.layer.surface with
      | some wl => c.world.put c.layer.surface (.surface {wl with
          mapped := false, buffer := false, pendingBuffer := none
          bufferId := none, pendingBufferId := none})
      | none => c.world
    putLayer w c.id {c.layer with phase := .closed}

def observeWorld (w : World Data) (event : Observation) : World Data :=
  match event with
  | .configure id serial =>
    match findLayer w id with
    | some l =>
      let c : RequestContext × Serial := (⟨w, id, l⟩, serial)
      if receiveConfigure.test c then receiveConfigure.effect c else w
    | none => w
  | .closed id =>
    match findLayer w id with
    | some l => closeLayer.effect ⟨w, id, l⟩
    | none => w

end Wayland.LayerShell
