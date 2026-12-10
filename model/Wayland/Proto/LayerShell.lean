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
  {l with pending := {layer := l.initialLayer}, current := {layer := l.initialLayer},
    phase := .fresh, configures := [], respondingTo := none}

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
  surfaces : List (Id × LayerSurface) := []
  deriving Repr

def findLayer (w : World Data) (id : Id) : Option LayerSurface :=
  w.data.surfaces.lookup id

def putLayer (w : World Data) (id : Id) (l : LayerSurface) : World Data :=
  w.withData {surfaces := (id, l) :: w.data.surfaces.filter (·.1 != id)}

def dropLayer (w : World Data) (id : Id) : World Data :=
  w.withData {surfaces := w.data.surfaces.filter (·.1 != id)}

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

private def managerError (id : Id) (code : zwlr_layer_shell_v1.Enum_error) : Decision Data :=
  err id managerIface code.value

private def layerError (id : Id) (code : zwlr_layer_surface_v1.Enum_error) : Decision Data :=
  err id surfaceIface code.value

private def gap (name : String) (requiresError := false) : Decision Data :=
  .gap {name := "layerShell." ++ name, requiresError}

private def configureEvent (id : Id) : Event :=
  {messages := [⟨id, surfaceIface, "configure", []⟩],
   description := s!"layer_surface.configure {id}"}

def createLayer (s : State Data) (id n surface : Id) (output : Option Id)
    (layer : Nat) (namespaceName : String) (version : Nat) : Decision Data := Id.run do
  let w := s.world
  let some wl := w.surface surface | return badObject
  if !w.fresh n then return badObject
  if output.any (fun out => (w.get out).map Object.iface != some "wl_output") then return badObject
  -- “raises a protocol error if another role is already assigned.”
  if s.roleConflicts surface surfaceIface then return managerError id .role
  -- Core wl_surface allows granting the current role again. Layer shell does
  -- not say what to do while a previous layer_surface resource is still live.
  if wl.roleObject.isSome then return gap "duplicateLayerResource"
  -- “Creating a layer surface from a wl_surface which has a buffer attached
  -- or committed is a client error”; error.already_constructed.
  if wl.pendingBuffer == some true || wl.buffer then
    return managerError id .already_constructed
  -- error.invalid_layer: “layer value is invalid”.
  if layer > 3 then return managerError id .invalid_layer
  let settings : Settings := {layer}
  let w := w.put n (.foreign surfaceIface)
  let w := w.setRoleObject surface (some n)
  let next := putLayer w n {surface, version, output, namespaceName, initialLayer := layer,
    pending := settings, current := settings}
  return .accept next [] (some (surface, surfaceIface))

private def update (w : World Data) (id : Id) (l : LayerSurface)
    (f : Settings → Settings) : Decision Data :=
  .accept (putLayer w id {l with pending := f l.pending})

def layerRequest (w : World Data) (id : Id) (l : LayerSurface) (op : Op) : Decision Data :=
  -- closed: “Further changes to the surface will be ignored.”
  if l.phase == .closed then .accept w else
  match op with
  | .setSize width height =>
    -- “Size is double-buffered, see wl_surface.commit.”
    update w id l fun p => {p with width, height}
  | .setAnchor anchor =>
    -- error.invalid_anchor: “anchor bitfield is invalid”; anchor has bits 1, 2, 4, 8.
    if anchor > 15 then layerError id .invalid_anchor
    else update w id l fun p => {p with anchor}
  | .setExclusiveZone exclusiveZone =>
    -- “Exclusive zone is double-buffered, see wl_surface.commit.”
    update w id l fun p => {p with exclusiveZone}
  | .setMargin top right bottom left =>
    -- “Margin is double-buffered, see wl_surface.commit.”
    update w id l fun p => {p with margins := (top, right, bottom, left)}
  | .setKeyboardInteractivity keyboardInteractivity =>
    -- keyboard_interactivity.on_demand “since=4”; error.invalid_keyboard_interactivity.
    if keyboardInteractivity > 2 then layerError id .invalid_keyboard_interactivity
    else if keyboardInteractivity == 2 && l.version < 4 then gap "legacyKeyboardMode"
    else update w id l fun p => {p with keyboardInteractivity}
  | .getPopup popup => Id.run do
    -- “This assigns an xdg_popup's parent to this layer_surface.” It should
    -- have used a NULL parent, and this “must be invoked before committing”.
    if (w.get popup).map Object.iface != some "xdg_popup" then return badObject
    let some link := w.popup popup | return gap "popupLinkUnavailable"
    if !link.usesNullParent || link.externalParent.isSome || link.initialCommitted then
      return gap "invalidPopupParent"
    return .accept (w.putPopup popup {link with externalParent := some l.surface})
  | .ackConfigure serial =>
    -- “passing along the serial of the configure event”; “only the last
    -- request sent before a commit indicates which configure event” applies.
    if !l.configures.contains serial then gap "unknownConfigureSerial"
    else if l.respondingTo == some serial then gap "duplicateConfigureSerial"
    else
      let phase := if l.phase == .configuring then .configured else l.phase
      .accept (putLayer w id {l with phase, respondingTo := some serial})
  | .setLayer layer =>
    -- “Change the layer that the surface is rendered on”; “Layer is double-buffered”.
    if l.version < 2 then badMethod
    else if layer > 3 then gap "invalidSetLayer" true
    else update w id l fun p => {p with layer}
  | .setExclusiveEdge edge =>
    -- “The edge must be one the surface is anchored to, otherwise the
    -- invalid_exclusive_edge protocol error will be raised.”
    if l.version < 5 then badMethod
    else if edge == 0 then gap "automaticExclusiveEdge"
    else if ![1, 2, 4, 8].contains edge then gap "exclusiveEdgeBitfield"
    else update w id l fun p => {p with exclusiveEdge := some edge}
  | .getLayerSurface .. => badMethod

def layerCommit (w : World Data) (id : Id) (l : LayerSurface) (wl : Surface) : Decision Data :=
  if l.phase == .closed then .accept w else Id.run do
    let wl := wl.commit
    -- “The client must acknowledge it and is then allowed to attach a buffer”.
    if wl.buffer && (l.phase == .fresh || l.phase == .configuring) then
      return gap "bufferBeforeAck" true
    let next := l.commit wl.buffer
    -- “You must set your anchor to opposite edges in the dimensions you omit”.
    -- A null attach on a mapped surface resets the settings before validation.
    if !(l.phase == .mapped && !wl.buffer) then
      if !l.pending.validSize then return layerError id .invalid_size
      if l.pending.exclusiveEdge.any (!l.pending.edgeIsAnchored ·) then
        return layerError id .invalid_exclusive_edge
    -- “must perform an initial commit without any buffer attached. The
    -- compositor will reply with a layer_surface.configure event.”
    let events := if l.phase == .fresh then [configureEvent id] else []
    let w := w.put l.surface (.surface {wl with mapped := next.phase == .mapped})
    return .accept (putLayer w id next) events

def layerCore (s : State Data) (surface : Id) (wl : Surface) (op : CoreOp) :
    Option (Decision Data) := do
  let id ← wl.roleObject
  let l ← findLayer s.world id
  match op with
  | .attach nonNull x y =>
    if l.phase == .closed then some (.accept s.world) else
    if let some fault := attachError surface wl x y then some fault
    -- “any attempts by a client to attach or manipulate a buffer prior to
    -- the first layer_surface.configure call must also be treated as errors.”
    else if nonNull && l.phase == .fresh then some (gap "bufferBeforeConfigure" true)
    else if nonNull && l.phase == .configuring && l.configures.isEmpty then
      some (gap "bufferBeforeConfigure" true)
    else if nonNull && l.phase == .configuring then some (gap "bufferBeforeAck" true)
    else none
  | .commit => some (layerCommit s.world id l wl)
  | _ => none

def rules : Rules Data Op := fun s id obj action =>
  match obj, action with
  | .foreign iface, .protocol (.getLayerSurface n surface output layer namespaceName version) =>
    if iface == managerIface then some (createLayer s id n surface output layer namespaceName version)
    else none
  | .foreign iface, .core .destroy =>
    if iface == managerIface then
      -- “Objects that have been created through this instance are not affected.”
      some (.accept (s.world.kill id))
    else if iface == surfaceIface then do
      let l ← findLayer s.world id
      -- “This request destroys the layer surface”; wl_surface keeps its role.
      let w := match s.world.surface l.surface with
        | some wl => s.world.put l.surface
            (.surface {wl with roleObject := none, mapped := false, buffer := false, pendingBuffer := none})
        | none => s.world
      some (.accept (dropLayer (w.kill id) id))
    else none
  | .foreign iface, .protocol op =>
    if iface == surfaceIface then (findLayer s.world id).map (fun l => layerRequest s.world id l op)
    else none
  | .surface wl, .core op => layerCore s id wl op
  | _, _ => none

inductive Observation where
  | configure (id : Id) (serial : Serial)
  | closed (id : Id)

def observeWorld (w : World Data) (event : Observation) : World Data :=
  match event with
  | .configure id serial =>
    -- “The configure event asks the client to resize its surface.”
    match findLayer w id with
    | some l =>
      if l.phase == .closed then w else putLayer w id {l with configures := serial :: l.configures}
    | none => w
  | .closed id =>
    -- “The surface will no longer be shown”; the object stays live.
    match findLayer w id with
    | some l =>
      let w := match w.surface l.surface with
        | some wl => w.put l.surface (.surface {wl with mapped := false, buffer := false, pendingBuffer := none})
        | none => w
      putLayer w id {l with phase := .closed}
    | none => w

end Wayland.LayerShell
