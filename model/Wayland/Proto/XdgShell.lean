import Wayland.Core
import Wayland.Wire.XdgShell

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
  deriving Repr

inductive Anchor where
  | zero | degenerate | nonzero
  deriving Repr, BEq

structure Positioner where
  size : Bool := false
  anchor : Anchor := .zero
  deriving Repr

structure Popup where
  xdg : Id
  node : Node
  version : Nat
  order : Nat
  grabSeat : Option Id := none -- retained after dismissal for the child-grab rule
  dismissed : Bool := false
  everMapped : Bool := false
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

inductive Op where
  | positioner (newId : Id)
  | getXdg (newId surface : Id)
  | getTop (newId : Id)
  | getPopup (newId : Id) (parent : Option Id) (positioner : Id)
  | posSize (w h : Int) | posAnchor (w h : Int)
  | posEnum (value max : Nat)
  | ack (serial : Serial) | geometry (w h : Int)
  -- No positive grab acknowledgement exists. Admission is compositor policy;
  -- validity here means a corresponding user action was observed on the seat.
  | grab (seat : Id) (serial : Serial) (valid admit : Bool)
  | reposition (positioner token : Nat)
  deriving Repr

inductive Gap where
  | bufferedBase | secondBase | baseOnlyDestroy
  | cyclicParent | rolelessParent | missingParent | unmappedParent | parentEnds
  | grabAgain | grabNotTop | noParentGrab | nullParentGrab | invalidGrabSerial
  | repositionUnmapped | dismissedPopup | degenerateAnchor | popupReconfigure
  deriving Repr, BEq

def Gap.requiresError : Gap → Bool
  | .bufferedBase | .noParentGrab => true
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

private def positionerFault (wm : Id) (p : Positioner) : Option XDecision :=
  -- “a non-zero size set by set_size, and a non-zero anchor rectangle set by
  -- set_anchor_rect”; “Passing an incomplete xdg_positioner object when
  -- positioning a surface raises an invalid_positioner error.”
  if !p.size || p.anchor == .zero then some (wmErr wm .invalid_positioner)
  else if p.anchor == .degenerate then some (gap .degenerateAnchor)
  else none
private def resetBase (x : Xdg) : Xdg :=
  {x with initialCommit := false, offered := [], acked := false}

private def finishRole (w : XWorld) (id xId : Id) (x : Xdg) : XWorld :=
  let w := putResource (killResource w id) xId (.xdg (resetBase x))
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

private def roleFault (s : XState) (baseId : Id) (x : Xdg) (id : Id) (role : Role) : Option XDecision :=
  -- “Giving the current role again is allowed, unless explicitly forbidden”.
  -- “The wl_surface for any given xdg_surface can have at most one role”.
  -- already_constructed: “Surface was already constructed”.
  if (s.world.roleOf x.surface).isSome then some (xErr baseId .already_constructed)
  else if s.roleConflicts x.surface role then some (wmErr x.wm .role)
  else if !s.world.fresh id then some badObject
  else none

private def roleStart (w : XWorld) (x : Xdg) (id : Id)
    (role : Role) (obj : Resource) : XDecision :=
  .accept (putResource (w.setRoleObject x.surface (some id)) id obj) [] (some (x.surface, role))

private def commitSurface (w : XWorld) (id baseId : Id) (s : Surface) (x : Xdg) : XDecision := Id.run do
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
    if p.node.parent.isNone then return gap .missingParent
    if buffer && !parentMapped w p.node then return gap .unmappedParent
    -- “the client must perform the initial commit again before attaching a buffer”;
    -- popup configure is “only ever sent once” through v2, and v3 lists
    -- reactive positioners and reposition as reasons to send it again.
    if p.everMapped && !x.initialCommit then return gap .popupReconfigure
    -- not_the_topmost_popup: “the client tried to map or destroy a non-topmost popup”.
    if buffer && !s.mapped then
      if activeChild w role || newerOnToplevel w p then
        return wmErr x.wm .not_the_topmost_popup
      updated := putResource w role (.popup {p with everMapped := true})
  -- “the following wl_surface.commit will remove the surface content” (NULL attach).
  -- “the client must perform the initial commit again before attaching a buffer”.
  if s.mapped && !buffer then
    if activeChild w role then return gap .parentEnds
    return .accept (putResource (w.put id (.surface {next with mapped := false})) baseId (.xdg (resetBase x)))
  -- “must perform an initial commit without any buffer attached. The compositor
  -- will reply with initial wl_surface state ... followed by an xdg_surface.configure”.
  if !x.initialCommit then
    return .accept (putResource (w.put id (.surface next)) baseId (.xdg {x with initialCommit := true}))
      [configure role baseId obj.iface]
  -- “(3) the client has committed a buffer to the surface”. Geometry and pixels omitted.
  return .accept (updated.put id (.surface {next with mapped := buffer}))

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
    if up.grabSeat.isNone then return gap .noParentGrab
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
  -- “If the compositor denies the grab, the popup will be immediately dismissed”.
  if !admit then return .accept (dismiss w id p) [popupDone id]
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

private def decide (s : XState) (id : Id) (obj : Resource) (op : Action Op) : XDecision := Id.run do
  let w := s.world
  match obj, op with
  | .wm _, .protocol (.positioner n) =>
    return if w.fresh n then .accept (putResource w n (.pos {})) else badObject
  | .wm version, .protocol (.getXdg n surface) =>
    let some wl := w.surface surface | return badObject
    -- “It is illegal to create an xdg_surface for a wl_surface which already
    -- has an assigned role and this will result in a role error.”
    if (s.roles surface).isSome then return wmErr id .role
    -- “has a buffer attached or committed is a client error”. No code named.
    if wl.buffer || wl.pendingBuffer == some true then return gap .bufferedBase
    if (baseFor w surface).isSome then return gap .secondBase
    if !w.fresh n then return badObject
    -- “While xdg_surface itself is not a role, the corresponding surface may
    -- only be assigned a role extending xdg_surface”.
    let w := w.setRoleReservation surface (some ⟨["xdg_toplevel", "xdg_popup"]⟩)
    return .accept (putResource w n (.xdg {wm := id, surface := surface, version := version}))
  | .xdg x, .protocol (.getTop n) =>
    -- “gives the associated wl_surface the xdg_toplevel role”.
    if let some fault := roleFault s id x n "xdg_toplevel" then return fault
    return roleStart w x n "xdg_toplevel" (.top id)
  | .xdg x, .protocol (.getPopup n parent pos) =>
    let some (.pos p) := resource w pos | return badObject
    if let some fault := positionerFault x.wm p then return fault
    -- An already-constructed receiver is not a fresh node. This check
    -- precedes the parent gap; multi-fault precedence isn't specified.
    if let some fault := roleFault s id x n "xdg_popup" then return fault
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
    return roleStart {w with data := {w.data with clock := w.data.clock + 1}} x n "xdg_popup"
      (.popup {xdg := id, node, version := x.version, order := w.data.clock})
  | .pos p, .protocol (.posSize a b) =>
    -- “If a zero or negative size is set the invalid_input error is raised.”
    return if a <= 0 || b <= 0 then posErr id
      else .accept (putResource w id (.pos {p with size := true}))
  | .pos p, .protocol (.posAnchor a b) =>
    -- “If a negative size is set the invalid_input error is raised.”
    let anchor : Anchor := if a == 0 && b == 0 then .zero
      else if a == 0 || b == 0 then .degenerate else .nonzero
    return if a < 0 || b < 0 then posErr id
      else .accept (putResource w id (.pos {p with anchor}))
  | .pos _, .protocol (.posEnum a max) =>
    -- “If the anchor is not in the ‘anchor’ enum, an invalid_input error is raised.”
    -- “If the gravity is not in the ‘gravity’ enum, an invalid_input error is raised.”
    return if a > max then posErr id else .accept w
  | .xdg x, .protocol (.ack serial) =>
    -- “A role must be assigned before any other requests are made to the xdg_surface object.”
    if (w.roleOf x.surface).isNone then return xErr id .not_constructed
    -- “Sending an ack_configure request consumes the serial number ... as
    -- well as serial numbers sent by all configure events ... prior to” it.
    let some rest := consume serial x.offered | return xErr id .invalid_serial
    return .accept (putResource w id (.xdg {x with offered := rest, acked := true}))
  | .xdg x, .protocol (.geometry a b) =>
    if (w.roleOf x.surface).isNone then return xErr id .not_constructed
    -- “Setting an invalid size will raise an invalid_size error.” Only explicit size modeled.
    return if a <= 0 || b <= 0 then xErr id .invalid_size else .accept w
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
    return .accept w [repositioned id p.xdg token]
  | .xdg x, .core .destroy =>
    -- “only be destroyed after its role object has been destroyed”.
    if (w.roleOf x.surface).isSome then return xErr id .defunct_role_object
    if (w.surface x.surface).isNone then return badObject
    return .accept (killResource (w.setRoleReservation x.surface none) id)
  | .wm _, .core .destroy =>
    -- “Destroying a bound xdg_wm_base object while there are surfaces still alive
    -- created by this ... instance ... will result in a defunct_surfaces error”.
    if w.data.resources.any (fun (_, o) => match o with | .xdg x => x.wm == id | _ => false) then
      return wmErr id .defunct_surfaces
    return .accept (killResource w id)
  | .top baseId, .core .destroy =>
    -- “This request destroys the role surface and unmaps the surface”. Child fate is unstated.
    if activeChild w id then return gap .parentEnds
    let some x := base w baseId | return badObject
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
    if let some fault := attachError id wl x y then return fault
    -- “must acknowledge it and is then allowed to attach a buffer”.
    if b && !(base w baseId).any (·.acked) then return xErr baseId .unconfigured_buffer
    return coreDecision s id obj (.attach b x y)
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
  | popupDone (popup : Id)

-- Server-chosen serials are supplied by the configure event. The request
-- rules still require the role and base event sequence.
def observeWorld (w : XWorld) : Seen → XWorld
  | .configure id serial =>
    match base w id with
    | some x => putResource w id (.xdg {x with offered := x.offered ++ [serial]})
    | none => w
  | .popupDone id =>
    -- “When the popup is dismissed, a popup_done event will be sent out, and
    -- at the same time the surface will be unmapped.” Keeps the protocol object alive.
    match resource w id with
    | some (.popup p) => if canDismiss w p then dismiss w id p else w
    | _ => w

def observe (s : XState) (event : Seen) : XState :=
  {s with world := observeWorld s.world event}

end Wayland.XdgShell
