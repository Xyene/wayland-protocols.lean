import Wayland.Proto.XdgSize

namespace Wayland.XdgShell
open Wire

-- Immutable role incarnations. child stores the actual parent incarnation,
-- not an ID to be re-resolved in a mutable object map after a destructor.
inductive Node where
  | top (id : Id)
  | root (id : Id) -- null parent, pending an extension
  | child (id : Id) (up : Node)
  deriving Repr, DecidableEq

def Node.parent : Node → Option Node
  | .child _ p => some p
  | _ => none

def Node.depth : Node → Nat
  | .child _ p => p.depth + 1
  | _ => 0

def Node.rootTop : Node → Option Id
  | .top id => some id
  | .child _ p => p.rootTop
  | .root _ => none

def Node.id : Node → Id
  | .top i | .root i | .child i _ => i

abbrev ParentEdge (child parent : Node) : Prop := child.parent = some parent

def Chain : List Node → Prop
  | [] | [_] => True
  | a :: b :: rest => ParentEdge a b ∧ Chain (b :: rest)

structure GrabStack where
  nodes : List Node
  chain : Chain nodes

def GrabStack.pushRoot (n : Node) : GrabStack := ⟨[n], trivial⟩
def GrabStack.push (s : GrabStack) (n : Node)
    (h : n.parent = s.nodes.head?) (nonempty : s.nodes ≠ []) : GrabStack := by
  refine ⟨n :: s.nodes, ?_⟩
  cases hs : s.nodes with
  | nil => exact (nonempty hs).elim
  | cons first rest =>
    have old := s.chain
    rw [hs] at old
    exact ⟨by simpa [hs] using h, old⟩

def GrabStack.pop (s : GrabStack) : GrabStack := by
  refine ⟨s.nodes.tail, ?_⟩
  have old := s.chain
  cases hs : s.nodes with
  | nil => exact True.intro
  | cons first rest =>
    rw [hs] at old
    cases rest with
    | nil => exact True.intro
    | cons _ _ => exact old.2

structure Xdg where
  wm : Id
  surface : Id
  version : Nat
  initialCommit : Bool := false
  offered : List Serial := [] -- oldest first, not sorted by numeric value
  acked : Bool := false
  configuredOnce : Bool := false
  hints : Size.Hints := {}
  -- Only a fresh setter triggers the effective-geometry check. We do not
  -- model rendering or re-clamp an applied rectangle on buffer changes.
  geometry : Option Size.Rectangle := none
  deriving Repr

inductive Anchor where
  | zero | degenerate | nonzero
  deriving Repr, BEq

structure Positioner where
  version : Nat := 0
  size : Bool := false
  anchor : Anchor := .zero
  parentConfigure : Option Serial := none
  offset : Int × Int := (0, 0)
  deriving Repr

structure Popup where
  xdg : Id
  node : Node
  version : Nat
  order : Nat
  grabSeat : Option Id := none -- retained after dismissal for the child-grab rule
  dismissed : Bool := false
  everMapped : Bool := false
  placement : Positioner := {}
  deriving Repr

inductive Resource where
  | wm (version : Nat)
  | xdg (x : Xdg)
  | pos (p : Positioner)
  | top (xdg : Id)
  | popup (p : Popup)
  deriving Repr

def Resource.iface : Resource → String
  | .wm _ => "xdg_wm_base"
  | .xdg _ => "xdg_surface"
  | .pos _ => "xdg_positioner"
  | .top _ => "xdg_toplevel"
  | .popup _ => "xdg_popup"

structure Data where
  resources : List (Id × Resource) := []
  stacks : Id → GrabStack := fun _ => ⟨[], trivial⟩
  clock : Nat := 0
  topParents : List (Id × Id) := []
  -- Trace annotations, keyed by role incarnation. Nonempty bytes give no
  -- member identities; absence means we have not seen an advertisement.
  topCapabilities : List (Id × Bool) := [] -- true = known empty
  -- Conservative even after teardown: child state can be synchronized and
  -- viewport changes can wait for a commit. Keys are surface incarnations.
  compositeBounds : List Id := []

abbrev XWorld := World Data
abbrev XState := State Data
abbrev XDecision := Decision Data

def initial : XState := Wayland.initial ({} : Data)

def resource (w : XWorld) (id : Id) : Option Resource := w.data.resources.lookup id

def putResource (w : XWorld) (id : Id) (obj : Resource) : XWorld :=
  let w := w.put id (.foreign obj.iface)
  {w with data := {w.data with resources := (id, obj) :: w.data.resources.filter (·.1 != id)}}

def killResource (w : XWorld) (id : Id) : XWorld :=
  {w.kill id with data := {w.data with resources := w.data.resources.filter (·.1 != id)}}

def setStack (w : XWorld) (key : Id) (stack : GrabStack) : XWorld :=
  {w with data := {w.data with stacks := fun i => if i == key then stack else w.data.stacks i}}

def baseFor (w : XWorld) (surface : Id) : Option Id :=
  w.data.resources.findSome? fun (id, obj) => match obj with
    | .xdg x => if x.surface == surface then some id else none
    | _ => none

def base (w : XWorld) (id : Id) : Option Xdg := do
  let .xdg x ← resource w id | none
  return x

def activeChild (w : XWorld) (parent : Id) : Bool :=
  w.data.resources.any fun (_, obj) => match obj with
    | .popup p => !p.dismissed && p.node.parent.any (·.id == parent)
    | _ => false

def newerOnToplevel (w : XWorld) (self : Popup) : Bool :=
  self.node.rootTop.any fun top => w.data.resources.any fun (_, obj) => match obj with
    | .popup p => !p.dismissed && p.order > self.order && p.node.rootTop == some top
    | _ => false

def parentMapped (w : XWorld) (node : Node) : Bool :=
  (do
    let p ← node.parent
    let xId ← match ← resource w p.id with
      | .top x => some x
      | .popup p => some p.xdg
      | _ => none
    let x ← base w xId
    return (← w.surface x.surface).mapped).getD false

private def markPopupCommitted (w : XWorld) (role : Id) : XWorld :=
  match w.popup role with
  | some link => w.putPopup role {link with initialCommitted := true}
  | none => w

inductive WindowMode where
  | maximize | unmaximize | fullscreen (output : Option Id) | unfullscreen
  deriving Repr

inductive Op where
  | positioner (newId : Id)
  | getXdg (newId surface : Id)
  | getTop (newId : Id)
  | getPopup (newId : Id) (parent : Option Id) (positioner : Id)
  | posSize (w h : Int) | posAnchor (w h : Int)
  | posAnchorValue (value : Nat) | posGravity (value : Nat) | posConstraints (value : Nat)
  | posParentConfigure (serial : Serial) | posOffset (x y : Int)
  | setParent (parent : Option Id)
  | windowMode (request : WindowMode) (supported : Bool)
  | minimize | showWindowMenu (seat : Id) (serial : Serial) (x y : Int)
  | ack (serial : Serial) | geometry (x y w h : Int)
  | limit (side : Size.Side) (w h : Int) (early : Bool)
  | resize (seat : Id) (serial : Serial) (edges : Nat)
  -- No positive grab acknowledgement exists. Admission is compositor policy;
  -- validity here means a corresponding user action was observed on the seat.
  | grab (seat : Id) (serial : Serial) (valid admit : Bool)
  | reposition (positioner token : Nat)
  deriving Repr

inductive Gap where
  | bufferedBase | secondBase | baseOnlyDestroy
  | constructorPrecedence | attachPrecedence
  | cyclicParent | rolelessParent | missingParent | unmappedParent | parentEnds
  | grabAgain | grabNotTop | noParentGrab | nullParentGrab | invalidGrabSerial
  | repositionUnmapped | dismissedPopup | degenerateAnchor | popupReconfigure
  | invalidAnchorValue | unknownConstraintBits
  deriving Repr, BEq

def Gap.requiresError : Gap → Bool
  | .bufferedBase | .noParentGrab | .constructorPrecedence | .attachPrecedence => true
  | _ => false

private def gap (g : Gap) : XDecision :=
  .gap ⟨toString (repr g), g.requiresError⟩

private def configure (role xdg : Id) (iface : String) : Event :=
  {messages := [⟨role, iface, "configure", []⟩, ⟨xdg, "xdg_surface", "configure", []⟩],
   description := s!"Wayland.Event.configure {role} {xdg} {repr iface}"}

private def popupDone (id : Id) : Event :=
  {messages := [⟨id, "xdg_popup", "popup_done", []⟩],
   description := s!"Wayland.Event.popupDone {id}"}

private def repositioned (id xdg : Id) (token : Nat) : Event :=
  {messages := [⟨id, "xdg_popup", "repositioned", [(0, Lean.toJson token)]⟩,
      ⟨id, "xdg_popup", "configure", []⟩, ⟨xdg, "xdg_surface", "configure", []⟩],
   coalesce := some s!"xdg_popup.reposition:{id}",
   description := s!"Wayland.Event.repositioned {id} {xdg} {token}"}

private def wmErr (id : Id) (e : xdg_wm_base.Enum_error) : XDecision := err id "xdg_wm_base" e.value
private def xErr (id : Id) (e : xdg_surface.Enum_error) : XDecision := err id "xdg_surface" e.value
private def posErr (id : Id) : XDecision := err id "xdg_positioner" xdg_positioner.Enum_error.invalid_input.value

private def xdgAnchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/stable/xdg-shell/xdg-shell.xml", iface, element, quote⟩

structure PopupConstruction where
  state : XState
  base : Id
  xdg : Xdg
  fresh : Id
  positioner : Positioner
  parent : Option Id

def popupIncomplete : Clause PopupConstruction Fault where
  id := "xdg_surface.get_popup.invalid_positioner"
  xml := xdgAnchor "xdg_positioner" "description"
    "Passing an incomplete xdg_positioner object when positioning a surface raises an invalid_positioner error."
  phase := .state
  guard := Guard.ofBool (fun c => !c.positioner.size || c.positioner.anchor == .zero)
  effect c := ⟨c.xdg.wm, "xdg_wm_base", xdg_wm_base.Enum_error.invalid_positioner.value.toNat⟩

def popupLiveRole : Clause PopupConstruction Fault where
  id := "xdg_surface.get_popup.already_constructed"
  xml := xdgAnchor "xdg_surface" "enum/error/entry/already_constructed" "Surface was already constructed"
  phase := .state
  guard := Guard.ofBool (fun c => (c.state.world.roleOf c.xdg.surface).isSome)
  effect c := ⟨c.base, "xdg_surface", xdg_surface.Enum_error.already_constructed.value.toNat⟩

def popupRoleMismatch : Clause PopupConstruction Fault where
  id := "xdg_surface.get_popup.role"
  xml := xdgAnchor "xdg_wm_base" "enum/error/entry/role" "given wl_surface has another role"
  phase := .state
  guard := Guard.ofBool (fun c => c.state.roleConflicts c.xdg.surface "xdg_popup")
  effect c := ⟨c.xdg.wm, "xdg_wm_base", xdg_wm_base.Enum_error.role.value.toNat⟩

def popupFaults (c : PopupConstruction) : List Fault :=
  Clause.effects [popupIncomplete, popupLiveRole, popupRoleMismatch] .state c

def popupConstructorFault (c : PopupConstruction) : Option XDecision :=
  resolveClauseFaults (toString (repr Gap.constructorPrecedence))
    [popupIncomplete, popupLiveRole, popupRoleMismatch] .state c

def positionerSizeClause : Clause (Id × Int × Int) XDecision where
  id := "xdg_positioner.set_size.invalid_input"
  xml := xdgAnchor "xdg_positioner" "request/set_size"
    "If a zero or negative size is set the invalid_input error is raised."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2.1 ≤ 0 ∨ c.2.2 ≤ 0)
  effect c := posErr c.1

def positionerRectClause : Clause (Id × Int × Int) XDecision where
  id := "xdg_positioner.set_anchor_rect.invalid_input"
  xml := xdgAnchor "xdg_positioner" "request/set_anchor_rect"
    "If a negative size is set the invalid_input error is raised."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2.1 < 0 ∨ c.2.2 < 0)
  effect c := posErr c.1

private def createPositioner : Clause (XWorld × Id × Nat) XDecision where
  id := "xdg_wm_base.create_positioner.create"
  xml := xdgAnchor "xdg_wm_base" "request/create_positioner" "Create a positioner object."
  phase := .effect
  guard := Guard.ofBool fun (w, id, _) => w.fresh id
  effect := fun (w, id, version) => .accept (putResource w id (.pos {version}))

def positionerParentConfigure : Clause (XWorld × Id × Positioner × Serial) XDecision where
  id := "xdg_positioner.set_parent_configure.store_serial"
  xml := xdgAnchor "xdg_positioner" "request/set_parent_configure"
    "Set the serial of an xdg_surface.configure event this positioner will be used in response to."
  phase := .effect
  guard := Guard.ofDecidable fun (_, _, p, _) => 3 ≤ p.version
  effect := fun (w, id, p, serial) =>
    .accept (putResource w id (.pos {p with parentConfigure := some serial}))

private def positionerParentConfigureVersion : Clause Positioner XDecision where
  id := "xdg_positioner.set_parent_configure.version"
  xml := xdgAnchor "xdg_positioner" "request/set_parent_configure" "since=\"3\""
  phase := .receiver
  guard := Guard.ofDecidable fun p => p.version < 3
  -- wayland.xml, wl_display.error.invalid_method: “method doesn't exist on the
  -- specified interface or malformed request”.
  effect _ := badMethod

private def positionerOffset : Clause (XWorld × Id × Positioner × Int × Int) XDecision where
  id := "xdg_positioner.set_offset.store_offset"
  xml := xdgAnchor "xdg_positioner" "request/set_offset"
    "Specify the surface position offset relative to the position of the anchor on the anchor rectangle and the anchor on the surface."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id, p, x, y) => .accept (putResource w id (.pos {p with offset := (x, y)}))

private def positionerFault (wm : Id) (p : Positioner) : Option XDecision :=
  -- “a non-zero size set by set_size, and a non-zero anchor rectangle set by
  -- set_anchor_rect”; “Passing an incomplete xdg_positioner object when
  -- positioning a surface raises an invalid_positioner error.”
  if !p.size || p.anchor == .zero then some (wmErr wm .invalid_positioner)
  else if p.anchor == .degenerate then some (gap .degenerateAnchor)
  else none

private def invalidPositionerGravity : Clause (Id × Nat) XDecision where
  id := "xdg_positioner.set_gravity.invalid_input"
  xml := xdgAnchor "xdg_positioner" "request/set_gravity"
    "If the gravity is not in the ‘gravity’ enum, an invalid_input error is raised."
  phase := .arguments
  guard := Guard.ofDecidable fun (_, value) => value > 8
  effect c := posErr c.1

private def unknownPositionerAnchor : Clause Nat XDecision where
  id := "xdg_positioner.set_anchor.undefined_value"
  xml := xdgAnchor "xdg_positioner" "request/set_anchor" "Defines the anchor point for the anchor rectangle."
  phase := .arguments
  guard := Guard.ofDecidable (· > 8)
  effect _ := gap .invalidAnchorValue

private def unknownPositionerConstraints : Clause Nat XDecision where
  id := "xdg_positioner.set_constraint_adjustment.undefined_bits"
  xml := xdgAnchor "xdg_positioner" "request/set_constraint_adjustment"
    "The adjustment is set by constructing a bitmask describing the adjustment to be made when the surface is constrained on that axis."
  phase := .arguments
  guard := Guard.ofDecidable (· > 63)
  effect _ := gap .unknownConstraintBits
-- Follow at most one edge per stored association. The extra step also
-- checks the last node, including a self-parent request in an empty graph.
def onParentPath (parents : List (Id × Id)) (child : Id) : Nat → Id → Bool
  | 0, _ => false
  | fuel + 1, p => p == child || (parents.lookup p).any (onParentPath parents child fuel)

def invalidToplevelParent : Clause (XWorld × Id × Id) XDecision where
  id := "xdg_toplevel.set_parent.invalid_parent"
  xml := xdgAnchor "xdg_toplevel" "request/set_parent"
    "The parent toplevel must not be one of the child toplevel's descendants, and the parent must be different from the child toplevel, otherwise the invalid_parent protocol error is raised."
  phase := .state
  guard := Guard.ofBool fun (w, id, parent) =>
    onParentPath w.data.topParents id (w.data.topParents.length + 1) parent
  effect := fun (_, id, _) => err id "xdg_toplevel" xdg_toplevel.Enum_error.invalid_parent.value

def setToplevelParent (w : XWorld) (id : Id) (parent : Option Id) : XWorld :=
  let rest := w.data.topParents.filter (·.1 != id)
  w.withData {w.data with topParents := parent.elim rest (fun p => (id, p) :: rest)}

private def assignToplevelParent : Clause (XWorld × Id × Id) XDecision where
  id := "xdg_toplevel.set_parent.mapped_parent"
  xml := xdgAnchor "xdg_toplevel" "request/set_parent" "Only mapped surfaces can have child surfaces."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id, parent) => .accept (setToplevelParent w id (some parent))

private def clearToplevelParent : Clause (XWorld × Id × Bool) XDecision where
  id := "xdg_toplevel.set_parent.clear"
  xml := xdgAnchor "xdg_toplevel" "request/set_parent"
    "Setting a null parent for a child surface unsets its parent."
  phase := .effect
  guard := Guard.ofBool fun (_, _, explicit) => explicit
  effect := fun (w, id, _) => .accept (setToplevelParent w id none)

private def unmappedToplevelParent : Clause (XWorld × Id × Bool) XDecision where
  id := "xdg_toplevel.set_parent.unmapped_parent"
  xml := xdgAnchor "xdg_toplevel" "request/set_parent"
    "Setting a parent which is not mapped is equivalent to setting a null parent."
  phase := .effect
  guard := Guard.ofBool fun (_, _, mapped) => !mapped
  effect := fun (w, id, _) => .accept (setToplevelParent w id none)

private def unmappedSelfParent : Clause Id XDecision where
  id := "xdg_toplevel.set_parent.unmapped_self"
  xml := xdgAnchor "xdg_toplevel" "request/set_parent"
    "Setting a parent which is not mapped is equivalent to setting a null parent."
  phase := .state
  guard := Guard.ofBool fun _ => true
  effect _ := .gap {name := "xdgShell.unmappedSelfParent"}

def spliceToplevelParent (parents : List (Id × Id)) (id : Id) : List (Id × Id) :=
  parents.filterMap fun (child, parent) =>
    if child == id then none
    else if parent == id then (parents.lookup id).map (child, ·)
    else some (child, parent)

private def reparentOnUnmap : Clause (XWorld × Id) XWorld where
  id := "xdg_toplevel.unmap.reparent_children"
  xml := xdgAnchor "xdg_toplevel" "request/set_parent"
    "If a surface becomes unmapped, its children's parent is set to the parent of the now-unmapped surface. If the now-unmapped surface has no parent, its children's parent is unset."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => w.data.topParents.any (fun (child, parent) => child == id || parent == id)
  effect := fun (w, id) => w.withData {w.data with topParents := spliceToplevelParent w.data.topParents id}

abbrev ModeContext := XWorld × Id × Id × Bool

def windowModeReply (role baseId : Id) : Event :=
  {(configure role baseId "xdg_toplevel") with
    description := "xdg_toplevel window-state configure"}

private def replyToMode : ModeContext → XDecision := fun (w, role, baseId, initialCommit) =>
  -- Before the initial commit, the setup configure is the first sequence
  -- that can reflect the request. Do not predict an additional sequence.
  .accept w (if initialCommit then [windowModeReply role baseId] else [])

def maximizeReply : Clause ModeContext XDecision where
  id := "xdg_toplevel.set_maximized.configure"
  xml := xdgAnchor "xdg_toplevel" "request/set_maximized"
    "After requesting that the surface should be maximized, the compositor will respond by emitting a configure event."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := replyToMode

def unmaximizeReply : Clause ModeContext XDecision where
  id := "xdg_toplevel.unset_maximized.configure"
  xml := xdgAnchor "xdg_toplevel" "request/unset_maximized"
    "After requesting that the surface should be unmaximized, the compositor will respond by emitting a configure event."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := replyToMode

def fullscreenReply : Clause ModeContext XDecision where
  id := "xdg_toplevel.set_fullscreen.configure"
  xml := xdgAnchor "xdg_toplevel" "request/set_fullscreen"
    "After requesting that the surface should be fullscreened, the compositor will respond by emitting a configure event."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := replyToMode

def unfullscreenReply : Clause ModeContext XDecision where
  id := "xdg_toplevel.unset_fullscreen.configure"
  xml := xdgAnchor "xdg_toplevel" "request/unset_fullscreen"
    "After requesting that the surface should be unfullscreened, the compositor will respond by emitting a configure event."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := replyToMode

def modeReply : WindowMode → Clause ModeContext XDecision
  | .maximize => maximizeReply
  | .unmaximize => unmaximizeReply
  | .fullscreen _ => fullscreenReply
  | .unfullscreen => unfullscreenReply

private def unsupportedMode : Clause XWorld XDecision where
  id := "xdg_toplevel.wm_capabilities.ignore_unsupported"
  xml := xdgAnchor "xdg_toplevel" "event/wm_capabilities" "The compositor will ignore requests it doesn't support."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect w := .accept w

private def minimizeHint : Clause XWorld XDecision where
  id := "xdg_toplevel.set_minimized.hint"
  xml := xdgAnchor "xdg_toplevel" "request/set_minimized"
    "Request that the compositor minimize your surface. There is no way to know if the surface is currently minimized, nor is there any way to unset minimization on this surface."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect w := .accept w

def menuInput : Clause (XState × Id × Serial) XDecision where
  id := "xdg_toplevel.show_window_menu.user_action"
  xml := xdgAnchor "xdg_toplevel" "request/show_window_menu"
    "This request must be used in response to some sort of user action like a button press, key press, or touch down event."
  phase := .state
  guard := Guard.ofBool fun (s, key, serial) => s.input.sawPress key serial
  effect := fun (s, _, _) => .accept s.world

private def menuInputUnobserved : Clause XWorld XDecision where
  id := "xdg_toplevel.show_window_menu.unobserved_action"
  xml := xdgAnchor "xdg_toplevel" "request/show_window_menu"
    "This request must be used in response to some sort of user action like a button press, key press, or touch down event."
  phase := .state
  guard := Guard.ofBool fun _ => true
  effect _ := .gap {name := "xdgShell.windowMenuInput"}

def nonnegativeConfigure : Clause (Int × Int) Unit where
  id := "xdg_toplevel.configure.nonnegative_dimensions"
  xml := xdgAnchor "xdg_toplevel" "event/configure" "The width and height must be greater than or equal to zero."
  phase := .arguments
  guard := Guard.ofDecidable fun (width, height) => 0 ≤ width ∧ 0 ≤ height
  effect _ := ()

def firstConfigureCapabilities : Clause (XWorld × Id) Unit where
  id := "xdg_toplevel.wm_capabilities.before_first_configure"
  xml := xdgAnchor "xdg_toplevel" "event/wm_capabilities"
    "Compositors must send this event once before the first xdg_surface.configure event."
  phase := .state
  guard := Guard.ofBool fun (w, role) => (w.data.topCapabilities.lookup role).isSome
  effect _ := ()

private def resetBase (x : Xdg) : Xdg :=
  {x with initialCommit := false, offered := [], acked := false, hints := {}, geometry := none}

private def finishRole (w : XWorld) (id xId : Id) (x : Xdg) : XWorld :=
  let w := putResource (killResource w id) xId
    (.xdg {resetBase x with configuredOnce := false})
  match w.surface x.surface with
  | some s => w.put x.surface (.surface {s with mapped := false, roleObject := none})
  | none => w

private def endGrab (w : XWorld) (p : Popup) : XWorld :=
  match p.grabSeat with
  | some key =>
    let stack := w.data.stacks key
    if stack.nodes.head? == some p.node then setStack w key stack.pop else w
  | none => w

private def canDismiss (w : XWorld) (p : Popup) : Bool :=
  -- “When a compositor dismisses popups, it will follow the same dismissing
  -- order as required from the client.”
  p.grabSeat.all fun key =>
    let stack := (w.data.stacks key).nodes
    !stack.contains p.node || stack.head? == some p.node

private def dismiss (w : XWorld) (id : Id) (p : Popup) : XWorld :=
  let w := putResource (endGrab w p) id (.popup {p with dismissed := true})
  match base w p.xdg with
  | none => w
  | some x => match w.surface x.surface with
    | none => w
    | some s => w.put x.surface (.surface {s with mapped := false})

def toplevelLiveRole : Clause (XState × Id × Xdg) Fault where
  id := "xdg_surface.get_toplevel.already_constructed"
  xml := xdgAnchor "xdg_surface" "enum/error/entry/already_constructed" "Surface was already constructed"
  phase := .state
  guard := Guard.ofBool fun (s, _, x) => (s.world.roleOf x.surface).isSome
  effect := fun (_, baseId, _) => ⟨baseId, "xdg_surface", xdg_surface.Enum_error.already_constructed.value.toNat⟩

def toplevelRoleMismatch : Clause (XState × Id × Xdg) Fault where
  id := "xdg_surface.get_toplevel.role"
  xml := xdgAnchor "xdg_wm_base" "enum/error/entry/role" "given wl_surface has another role"
  phase := .state
  guard := Guard.ofBool fun (s, _, x) => s.roleConflicts x.surface "xdg_toplevel"
  effect := fun (_, _, x) => ⟨x.wm, "xdg_wm_base", xdg_wm_base.Enum_error.role.value.toNat⟩

private def roleStart (w : XWorld) (x : Xdg) (id : Id)
    (role : Role) (obj : Resource) : XDecision :=
  .accept (putResource (w.setRoleObject x.surface (some id)) id obj) [] (some (x.surface, role))

private def startToplevel : Clause (XWorld × Id × Xdg × Id) XDecision where
  id := "xdg_surface.get_toplevel.assign_role"
  xml := xdgAnchor "xdg_surface" "request/get_toplevel"
    "This creates an xdg_toplevel object for the given xdg_surface and gives the associated wl_surface the xdg_toplevel role."
  phase := .state
  guard := Guard.ofBool fun (w, _, x, n) => (w.roleOf x.surface).isNone && w.fresh n
  effect := fun (w, baseId, x, n) => roleStart w x n "xdg_toplevel" (.top baseId)

private def startPopup : Clause (XWorld × Xdg × Id × Popup) XDecision where
  id := "xdg_surface.get_popup.assign_role"
  xml := xdgAnchor "xdg_surface" "request/get_popup"
    "This creates an xdg_popup object for the given xdg_surface and gives the associated wl_surface the xdg_popup role."
  phase := .state
  guard := Guard.ofBool fun (w, x, n, _) => (w.roleOf x.surface).isNone && w.fresh n
  effect := fun (w, x, n, popup) =>
    roleStart {w with data := {w.data with clock := w.data.clock + 1}} x n "xdg_popup" (.popup popup)

private def firstCommit : Clause (XWorld × Id × Id × Surface × Xdg × Id × String) XDecision where
  id := "xdg_surface.commit.initial_configure"
  xml := xdgAnchor "xdg_surface" "description"
    "The compositor will reply with initial wl_surface state such as wl_surface.preferred_buffer_scale followed by an xdg_surface.configure event."
  phase := .state
  guard := Guard.ofBool fun (_, _, _, _, x, _, _) => !x.initialCommit
  effect := fun (w, id, baseId, next, x, role, iface) =>
    .accept (putResource (w.put id (.surface next)) baseId (.xdg {x with initialCommit := true}))
      [configure role baseId iface]

private def commitRole (w : XWorld) (id baseId : Id) (s : Surface) (x : Xdg) : XDecision := Id.run do
  -- “wl_surface.commit makes the pending wl_buffer the new surface contents”.
  let next := s.commit
  let buffer := next.buffer
  -- “must acknowledge it and is then allowed to attach a buffer”.
  if buffer && !x.acked then return xErr baseId .unconfigured_buffer
  let some role := s.roleObject | return xErr baseId .not_constructed
  let some obj := resource w role | return badObject
  let mut updated := w
  if let .popup p := obj then
    -- “a parent surface must be specified using some other protocol, before
    -- committing the initial state”; “parent ... must be mapped ... before the ... popup itself”.
    if p.dismissed then return gap .dismissedPopup
    let external := (w.popup role).bind (·.externalParent)
    if p.node.parent.isNone && external.isNone then return gap .missingParent
    let mapped := match external with
      | some parent => (w.surface parent).any (·.mapped)
      | none => parentMapped w p.node
    if buffer && !mapped then return gap .unmappedParent
    -- “the client must perform the initial commit again before attaching a buffer”;
    -- popup configure is “only ever sent once” through v2, and v3 lists
    -- reactive positioners and reposition as reasons to send it again.
    if p.everMapped && !x.initialCommit then return gap .popupReconfigure
    -- not_the_topmost_popup: “the client tried to map or destroy a non-topmost popup”.
    if buffer && !s.mapped then
      if activeChild w role || newerOnToplevel w p then
        return wmErr x.wm .not_the_topmost_popup
      updated := putResource w role (.popup {p with everMapped := true})
    updated := markPopupCommitted updated role
  -- “the following wl_surface.commit will remove the surface content” (NULL attach).
  -- “the client must perform the initial commit again before attaching a buffer”.
  if s.mapped && !buffer then
    if activeChild w role then return gap .parentEnds
    let (w, clauses) := if obj.iface == "xdg_toplevel" && reparentOnUnmap.test (w, role) then
      (reparentOnUnmap.effect (w, role), [reparentOnUnmap.id]) else (w, [])
    return .accept (putResource (w.put id (.surface {next with mapped := false})) baseId (.xdg (resetBase x)))
      [] none clauses
  let context := (updated, id, baseId, next, x, role, obj.iface)
  if firstCommit.test context then return Decision.ofClause firstCommit context
  -- “(3) the client has committed a buffer to the surface”. Pixels omitted.
  return .accept (updated.put id (.surface {next with mapped := buffer}))

private def extent (w : XWorld) (id : Id) (next : Surface) : Option (Nat × Nat) := do
  guard (!w.data.compositeBounds.contains id && next.buffer)
  let buffer ← next.bufferId
  let (width, height) ← w.bufferExtent buffer
  next.localExtent width height

private def commitSurface (w : XWorld) (id baseId : Id) (s : Surface) (x : Xdg) : XDecision := Id.run do
  let some role := s.roleObject | return commitRole w id baseId s x
  let some (.top _) := resource w role | do
    if x.geometry.isSome then return .gap {name := "xdgSize.popupBounds"}
    return commitRole w id baseId s x
  let next := s.commit
  -- “When applied, the effective window geometry will be the set window
  -- geometry clamped to the bounding rectangle of the combined geometry of
  -- the surface of the xdg_surface and the associated subsurfaces.”
  let geometry := x.geometry.bind fun rect => (extent w id next).map (rect, ·)
  if x.geometry.isSome && geometry.isNone then
    return .gap {name := "xdgSize.unknownBounds"}
  let unmap := s.mapped && !next.buffer
  if unmap && x.hints.pending.invalid then return .gap {name := "xdgSize.invalidAtUnmap"}
  if let some fault := Size.check ⟨role, baseId, x.hints, geometry⟩ then return fault
  if Size.resetLimits.test unmap then
    let result := commitRole w id baseId s {x with hints := Size.resetLimits.effect unmap}
    return match result with
      | .accept .. => result.withClauses [Size.resetLimits.id]
      | _ => result
  -- “The effective geometry will not be recalculated unless a new call to
  -- set_window_geometry is done and the new pending surface state is
  -- subsequently applied.” Consume this setter, not the persistent limits.
  let x := {x with hints := x.hints.publish, geometry := none}
  return commitRole (putResource w baseId (.xdg x)) id baseId s x

private def missingParentGrab : Clause Popup XDecision where
  id := "xdg_popup.grab.parent_never_grabbed"
  xml := xdgAnchor "xdg_popup" "request/grab"
    "If the parent is a popup that did not take an explicit grab, an error will be raised."
  phase := .state
  guard := Guard.ofBool fun parent => parent.grabSeat.isNone
  effect _ := gap .noParentGrab

private def dismissOnDenial : Clause (XWorld × Id × Popup × Bool) XDecision where
  id := "xdg_popup.grab.denied"
  xml := xdgAnchor "xdg_popup" "request/grab"
    "If the compositor denies the grab, the popup will be immediately dismissed."
  phase := .effect
  guard := Guard.ofBool fun (_, _, _, admitted) => !admitted
  effect := fun (w, id, p, _) => .accept (dismiss w id p) [popupDone id]

private def grabPopup (w : XWorld) (id : Id) (p : Popup)
    (key : Id) (valid admit : Bool) : XDecision := Id.run do
  if p.dismissed then return gap .dismissedPopup
  -- invalid_grab: “tried to grab after being mapped”.
  if p.everMapped then return err id "xdg_popup" xdg_popup.Enum_error.invalid_grab.value
  -- “This request makes the created popup take an explicit grab.” No repeat rule.
  if p.grabSeat.isSome then return gap .grabAgain
  let some parent := p.node.parent | return gap .nullParentGrab
  let stack := w.data.stacks key
  let mut start := false
  match resource w parent.id with
  | some (.top _) => start := true
  | some (.popup up) =>
    -- “If the parent is a grabbing popup which has already been dismissed, this
    -- popup will be immediately dismissed. If the parent ... did not take an
    -- explicit grab, an error will be raised.”
    if missingParentGrab.test up then return Decision.ofClause missingParentGrab up
    if up.dismissed then return .accept (dismiss w id p) [popupDone id]
    if up.grabSeat != some key then return gap .grabNotTop
  | _ => return gap .parentEnds
  -- “with this popup now being the topmost popup”. Does not define how to
  -- reconcile a grab on a different branch with the existing stack.
  if activeChild w id then return gap .grabNotTop
  if (if start then !stack.nodes.isEmpty else stack.nodes.head? != some parent) then
    return gap .grabNotTop
  -- “must be used in response to some sort of user action”; the serial
  -- “should be passed as 'serial'”. No invalid-serial disposition is named.
  if !valid then return gap .invalidGrabSerial
  let context := (w, id, p, admit)
  if dismissOnDenial.test context then return Decision.ofClause dismissOnDenial context
  let obj := Resource.popup {p with grabSeat := some key}
  if start then return .accept (setStack (putResource w id obj) key (GrabStack.pushRoot p.node))
  if h : p.node.parent = stack.nodes.head? then
    if hn : stack.nodes ≠ [] then
      return .accept (setStack (putResource w id obj) key (stack.push p.node h hn))
  return gap .grabNotTop

private def consume (serial : Serial) (offered : List Serial) : Option (List Serial) :=
  match offered with
  | [] => none
  | head :: tail => if head == serial then some tail else consume serial tail

def unconfiguredAttach : Clause (Id × Bool) XDecision where
  id := "xdg_surface.attach.unconfigured_buffer"
  xml := xdgAnchor "xdg_surface" "description"
    "The client must acknowledge it and is then allowed to attach a buffer to map the surface."
  phase := .state
  guard := Guard.ofBool Prod.snd
  effect c := xErr c.1 .unconfigured_buffer

def invalidAck : Clause (Id × Option (List Serial)) XDecision where
  id := "xdg_surface.ack_configure.invalid_serial"
  xml := xdgAnchor "xdg_surface" "enum/error/entry/invalid_serial"
    "Invalid serial number when acking a configure event"
  phase := .state
  guard := Guard.ofBool (fun c => c.2.isNone)
  effect c := xErr c.1 .invalid_serial

private def consumeAck : Clause (XWorld × Id × Xdg × List Serial) XDecision where
  id := "xdg_surface.ack_configure.consume_serials"
  xml := xdgAnchor "xdg_surface" "request/ack_configure"
    "Sending an ack_configure request consumes the serial number sent with the request"
  phase := .state
  guard := Guard.ofBool fun (w, _, x, _) => (w.roleOf x.surface).isSome
  effect := fun (w, id, x, rest) => .accept (putResource w id (.xdg {x with offered := rest, acked := true}))

private def invalidGeometry : Clause (Id × Int × Int) XDecision where
  id := "xdg_surface.set_window_geometry.invalid_size"
  xml := xdgAnchor "xdg_surface" "request/set_window_geometry"
    "Setting an invalid size will raise an invalid_size error."
  phase := .arguments
  guard := Guard.ofDecidable fun (_, width, height) => width ≤ 0 ∨ height ≤ 0
  effect c := xErr c.1 .invalid_size

private def pendingGeometry : Clause (XWorld × Id × Xdg × Size.Rectangle) XDecision where
  id := "xdg_surface.set_window_geometry.pending"
  xml := xdgAnchor "xdg_surface" "request/set_window_geometry"
    "The window geometry is double-buffered state, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable fun (_, _, _, rect) => rect.width > 0 ∧ rect.height > 0
  effect := fun (w, id, x, rect) => .accept (putResource w id (.xdg {x with geometry := some rect}))

def defunctRole : Clause (Id × Bool) XDecision where
  id := "xdg_surface.destroy.defunct_role_object"
  xml := xdgAnchor "xdg_surface" "request/destroy"
    "An xdg_surface must only be destroyed after its role object has been destroyed, otherwise a defunct_role_object error is raised."
  phase := .state
  guard := Guard.ofBool Prod.snd
  effect c := xErr c.1 .defunct_role_object

def defunctSurfaces : Clause (Id × Bool) XDecision where
  id := "xdg_wm_base.destroy.defunct_surfaces"
  xml := xdgAnchor "xdg_wm_base" "request/destroy"
    "Destroying a bound xdg_wm_base object while there are surfaces still alive created by this xdg_wm_base object instance is illegal and will result in a defunct_surfaces error."
  phase := .state
  guard := Guard.ofBool Prod.snd
  effect c := wmErr c.1 .defunct_surfaces

private def baseWithRole : Clause (XState × Id × Id) XDecision where
  id := "xdg_wm_base.get_xdg_surface.role"
  xml := xdgAnchor "xdg_wm_base" "request/get_xdg_surface"
    "It is illegal to create an xdg_surface for a wl_surface which already has an assigned role and this will result in a role error."
  phase := .state
  guard := Guard.ofBool fun (s, _, surface) => (s.roles surface).isSome
  effect := fun (_, wm, _) => wmErr wm .role

private def baseWithBuffer : Clause Surface XDecision where
  id := "xdg_wm_base.get_xdg_surface.buffered_surface"
  xml := xdgAnchor "xdg_surface" "description"
    "Creating an xdg_surface from a wl_surface which has a buffer attached or committed is a client error"
  phase := .state
  guard := Guard.ofBool fun surface => surface.buffer || surface.pendingBuffer == some true
  effect _ := gap .bufferedBase

private def decideAttach (s : XState) (id baseId : Id) (obj : Object) (wl : Surface)
    (nonNull : Bool) (x y : Int) : XDecision :=
  let context := (baseId, nonNull && !(base s.world baseId).any (·.acked))
  let early := if unconfiguredAttach.test context then
    some (Decision.ofClause unconfiguredAttach context) else none
  match attachError id wl x y, early with
  | some offset, some unconfigured =>
    (gap .attachPrecedence).withClauses (offset.clauses ++ unconfigured.clauses)
  | some offset, none => offset
  | none, some unconfigured => unconfigured
  | none, none => coreDecision s id obj (.attach nonNull x y)

private def decide (s : XState) (id : Id) (obj : Resource) (op : Action Op) : XDecision := Id.run do
  let w := s.world
  match obj, op with
  | .wm version, .protocol (.positioner n) =>
    return if createPositioner.test (w, n, version) then Decision.ofClause createPositioner (w, n, version) else badObject
  | .wm version, .protocol (.getXdg n surface) =>
    let some wl := w.surface surface | return badObject
    let context := (s, id, surface)
    if baseWithRole.test context then
      -- The role error satisfies the buffered-surface clause's open identity.
      let decision := Decision.ofClause baseWithRole context
      return if baseWithBuffer.test wl then decision.withClauses [baseWithBuffer.id] else decision
    if baseWithBuffer.test wl then return Decision.ofClause baseWithBuffer wl
    if (baseFor w surface).isSome then return gap .secondBase
    if !w.fresh n then return badObject
    -- “While xdg_surface itself is not a role, the corresponding surface may
    -- only be assigned a role extending xdg_surface”.
    let w := w.setRoleReservation surface (some ⟨["xdg_toplevel", "xdg_popup"]⟩)
    return .accept (putResource w n (.xdg {wm := id, surface := surface, version := version}))
  | .xdg x, .protocol (.getTop n) =>
    if let some fault := resolveClauseFaults (toString (repr Gap.constructorPrecedence))
        [toplevelLiveRole, toplevelRoleMismatch] .state (s, id, x) then return fault
    if !w.fresh n then return badObject
    return Decision.ofClause startToplevel (w, id, x, n)
  | .xdg x, .protocol (.getPopup n parent pos) =>
    let some (.pos p) := resource w pos | return badObject
    if !w.fresh n then return badObject
    if let some fault := popupConstructorFault ⟨s, id, x, n, p, parent⟩ then return fault
    if p.anchor == .degenerate then return gap .degenerateAnchor
    -- “gives the associated wl_surface the xdg_popup role”; “If null is
    -- passed as a parent, a parent surface must be specified using some other protocol”.
    let mut node := Node.root n
    if let some parent := parent then
      let some p := base w parent | return badObject
      if p.surface == x.surface then return gap .cyclicParent
      let some pr := w.roleOf p.surface | return gap .rolelessParent
      match resource w pr with
      | some (.top _) => node := .child n (.top pr)
      | some (.popup up) => node := .child n up.node
      | _ => return gap .rolelessParent
    let linked := w.putPopup n {surface := x.surface, usesNullParent := parent.isNone}
    -- xdg_positioner description: “At the time of the request, the compositor
    -- makes a copy of the rules specified by the xdg_positioner.”
    return Decision.ofClause startPopup (linked, x, n,
      {xdg := id, node, version := x.version, order := w.data.clock, placement := p})
  | .pos p, .protocol (.posSize a b) =>
    if positionerSizeClause.test (id, a, b) then
      return Decision.ofClause positionerSizeClause (id, a, b)
    return .accept (putResource w id (.pos {p with size := true}))
  | .pos p, .protocol (.posAnchor a b) =>
    if positionerRectClause.test (id, a, b) then
      return Decision.ofClause positionerRectClause (id, a, b)
    let anchor : Anchor := if a == 0 && b == 0 then .zero
      else if a == 0 || b == 0 then .degenerate else .nonzero
    return .accept (putResource w id (.pos {p with anchor}))
  | .pos _, .protocol (.posAnchorValue value) =>
    return if unknownPositionerAnchor.test value then Decision.ofClause unknownPositionerAnchor value else .accept w
  | .pos _, .protocol (.posGravity value) =>
    let context := (id, value)
    return if invalidPositionerGravity.test context then Decision.ofClause invalidPositionerGravity context else .accept w
  | .pos _, .protocol (.posConstraints value) =>
    return if unknownPositionerConstraints.test value then Decision.ofClause unknownPositionerConstraints value else .accept w
  | .pos p, .protocol (.posParentConfigure serial) =>
    if positionerParentConfigureVersion.test p then return Decision.ofClause positionerParentConfigureVersion p
    return Decision.ofClause positionerParentConfigure (w, id, p, serial)
  | .pos p, .protocol (.posOffset x y) =>
    return Decision.ofClause positionerOffset (w, id, p, x, y)
  | .xdg x, .protocol (.ack serial) =>
    -- “A role must be assigned before any other requests are made to the xdg_surface object.”
    if (w.roleOf x.surface).isNone then return xErr id .not_constructed
    -- “Sending an ack_configure request consumes the serial number ... as
    -- well as serial numbers sent by all configure events ... prior to” it.
    let context := (id, consume serial x.offered)
    if invalidAck.test context then return Decision.ofClause invalidAck context
    let some rest := context.2 | return badObject
    return Decision.ofClause consumeAck (w, id, x, rest)
  | .xdg x, .protocol (.geometry left top a b) =>
    if (w.roleOf x.surface).isNone then return xErr id .not_constructed
    let context := (id, a, b)
    if invalidGeometry.test context then return Decision.ofClause invalidGeometry context
    return Decision.ofClause pendingGeometry (w, id, x, ⟨left, top, a, b⟩)
  | .top _, .protocol (.setParent none) =>
    return Decision.ofClause clearToplevelParent (w, id, true)
  | .top _, .protocol (.setParent (some parent)) =>
    let some (.top baseId) := resource w parent | return badObject
    let some x := base w baseId | return badObject
    let some surf := w.surface x.surface | return badObject
    let context := (w, id, parent)
    if invalidToplevelParent.test context then
      if !surf.mapped then return Decision.ofClause unmappedSelfParent id
      return Decision.ofClause invalidToplevelParent context
    if !surf.mapped then return Decision.ofClause unmappedToplevelParent (w, id, false)
    return Decision.ofClause assignToplevelParent context
  | .top baseId, .protocol (.windowMode mode supported) =>
    let some x := base w baseId | return badObject
    if let .fullscreen (some output) := mode then
      if !(w.get output).any (·.iface == "wl_output") then return badObject
    if w.data.topCapabilities.lookup id == some true then return Decision.ofClause unsupportedMode w
    -- A size-only capabilities observation does not prove that the ignored
    -- request was unsupported. Do not report clause coverage for that choice.
    if !supported then return .accept w
    return Decision.ofClause (modeReply mode) (w, id, baseId, x.initialCommit)
  | .top _, .protocol .minimize =>
    return Decision.ofClause minimizeHint w
  | .top _, .protocol (.showWindowMenu seat serial _ _) =>
    let some key := w.seatKey seat | return badObject
    let ctx := (s, key, serial)
    return if menuInput.test ctx then Decision.ofClause menuInput ctx
      else Decision.ofClause menuInputUnobserved w
  | .top baseId, .protocol (.limit side a b early) =>
    let some x := base w baseId | return badObject
    let context := (x.hints, side, (a, b))
    let setter := if Size.stageMinimum.test context then Size.stageMinimum else Size.stageMaximum
    let hints := setter.effect context
    -- XML names the error but does not order validation of a transient
    -- conflict against a second setter in the same double-buffered update.
    if early then
      if let some fault := Size.check ⟨id, baseId, hints, none⟩ then return fault
    return .accept (putResource w baseId (.xdg {x with hints})) [] none [setter.id]
  | .top baseId, .protocol (.resize seat serial edges) =>
    let some x := base w baseId | return badObject
    let some key := w.seatKey seat | return badObject
    -- “This request must be used in response to some sort of user action
    -- like a button press, key press, or touch down event.” Require positive
    -- evidence, not an assumption of validity for a stale or invented serial.
    if !(w.surface x.surface).any (·.mapped) || !s.input.presses.any (fun press =>
        press.seat == key && press.serial == serial && press.surface == some x.surface) then
      return .gap {name := "xdgSize.resizeInput"}
    if let some fault := resolveClauseFaults "xdgSize.edgeOverlap" [Size.invalidEdge]
        .arguments (id, edges) then return fault
    -- “The server may ignore resize requests depending on the state of
    -- the surface (e.g. fullscreen or maximized).” No prediction of admission.
    return .accept w
  | .popup p, .protocol (.grab seat _ valid admit) =>
    let some key := w.seatKey seat | return badObject
    return grabPopup w id p key valid admit
  | .popup p, .protocol (.reposition pos token) =>
    -- <request name="reposition" since="3">; wl_display.invalid_method:
    -- “method doesn't exist on the specified interface or malformed request”.
    if p.version < 3 then return badMethod
    let some (.pos positioner) := resource w pos | return badObject
    let some x := base w p.xdg | return badObject
    if p.dismissed then return gap .dismissedPopup
    -- “Reposition an already-mapped popup.” No unmapped outcome specified.
    if !(w.surface x.surface).any (·.mapped) then return gap .repositionUnmapped
    if let some fault := positionerFault x.wm positioner then return fault
    -- “a xdg_popup.repositioned followed by xdg_popup.configure and xdg_surface.configure”.
    -- “The rules for the new popup position are taken from the passed xdg_positioner.”
    return .accept (putResource w id (.popup {p with placement := positioner})) [repositioned id p.xdg token]
  | .xdg x, .core .destroy =>
    -- “only be destroyed after its role object has been destroyed”.
    let context := (id, (w.roleOf x.surface).isSome)
    if defunctRole.test context then return Decision.ofClause defunctRole context
    if (w.surface x.surface).isNone then return badObject
    return .accept (killResource (w.setRoleReservation x.surface none) id)
  | .wm _, .core .destroy =>
    -- “Destroying a bound xdg_wm_base object while there are surfaces still alive
    -- created by this ... instance ... will result in a defunct_surfaces error”.
    let context := (id, w.data.resources.any (fun (_, o) =>
      match o with | .xdg x => x.wm == id | _ => false))
    if defunctSurfaces.test context then return Decision.ofClause defunctSurfaces context
    return .accept (killResource w id)
  | .top baseId, .core .destroy =>
    -- “This request destroys the role surface and unmaps the surface”. Child fate is unstated.
    if activeChild w id then return gap .parentEnds
    let some x := base w baseId | return badObject
    if reparentOnUnmap.test (w, id) then
      return .accept (finishRole (reparentOnUnmap.effect (w, id)) id baseId x)
        [] none [reparentOnUnmap.id]
    return .accept (finishRole w id baseId x)
  | .popup p, .core .destroy =>
    let some x := base w p.xdg | return badObject
    -- “Nested popups must be destroyed in the reverse order they were created”.
    -- “A newly created xdg_popup will be stacked on top of all previously
    -- created xdg_popup surfaces associated with the same xdg_toplevel.”
    -- “If this xdg_popup is not the "topmost" popup, the
    -- xdg_wm_base.not_the_topmost_popup protocol error will be sent.”
    if activeChild w id || (!p.dismissed && newerOnToplevel w p) then
      return wmErr x.wm .not_the_topmost_popup
    -- “Explicitly destroying ... will also dismiss the popup, and unmap the surface”;
    -- popup_done is for compositor dismissal, not this explicit destructor.
    return .accept (finishRole (endGrab w p) id p.xdg x)
  | .pos _, .core .destroy =>
    -- “Notify the compositor that the xdg_positioner object will no longer be used.”
    return .accept (killResource w id)
  | _, _ => return badMethod

def rules : Rules Data Op := fun s id obj op => do
  let w := s.world
  match obj, op with
  | .foreign "xdg_wm_base", .core (.bind _ version) =>
    return .accept (putResource w id (.wm version))
  | .surface wl, .core .commit =>
    let baseId ← baseFor w id
    let x ← base w baseId
    return commitSurface w id baseId wl x
  | .surface wl, .core (.attach b x y) =>
    let baseId ← baseFor w id
    return decideAttach s id baseId obj wl b x y
  | .surface wl, .core .destroy =>
    if wl.roleObject.isNone && (baseFor w id).isSome then return gap .baseOnlyDestroy
    none
  | .foreign _, _ =>
    let resource ← resource w id
    return decide s id resource op
  | _, _ => none

def step := Wayland.step rules

inductive Seen where
  | configure (xdg : Id) (serial : Serial)
  | capabilities (role : Id) (empty : Bool)
  | popupDone (popup : Id)

-- Server-chosen serials are supplied by the configure event. The request
-- rules still require the role and base event sequence.
def observeWorld (w : XWorld) : Seen → XWorld
  | .configure id serial =>
    match base w id with
    | some x => putResource w id (.xdg {x with offered := x.offered ++ [serial], configuredOnce := true})
    | none => w
  | .capabilities role empty =>
    w.withData {w.data with topCapabilities :=
      (role, empty) :: w.data.topCapabilities.filter (·.1 != role)}
  | .popupDone id =>
    -- “When the popup is dismissed, a popup_done event will be sent out, and
    -- at the same time the surface will be unmapped.” Keeps the protocol object alive.
    match resource w id with
    | some (.popup p) => if canDismiss w p then dismiss w id p else w
    | _ => w

def observe (s : XState) (event : Seen) : XState :=
  {s with world := observeWorld s.world event}

end Wayland.XdgShell
