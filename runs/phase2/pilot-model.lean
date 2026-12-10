import Wayland.Generated

namespace Wayland
open Wire

-- An Id names an object *incarnation*. delete_id permits reusing a wire
-- number; it does not revive the old object, its role, or its parent edges.
abbrev Id := Nat
abbrev Serial := Nat

inductive Role where
  | toplevel | popup | foreign (interface : String)
  deriving Repr, DecidableEq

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

structure Surface where
  version : Nat
  xdg : Option Id := none
  foreignObject : Option Id := none
  pendingBuffer : Option Bool := none  -- none = no attach, some false = null
  buffer : Bool := false
  mapped : Bool := false
  deriving Repr

structure Xdg where
  wm : Id
  surface : Id
  version : Nat
  roleObject : Option Id := none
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

inductive Object where
  | compositor (version : Nat) | seat (key : Id) | wm (version : Nat)
  | surface (s : Surface) | xdg (x : Xdg) | pos (p : Positioner)
  | top (xdg : Id) | popup (p : Popup) | foreign (iface : String)
  deriving Repr

def Object.iface : Object → String
  | .compositor _ => "wl_compositor" | .seat _ => "wl_seat" | .wm _ => "xdg_wm_base"
  | .surface _ => "wl_surface" | .xdg _ => "xdg_surface" | .pos _ => "xdg_positioner"
  | .top _ => "xdg_toplevel" | .popup _ => "xdg_popup" | .foreign f => f

structure World where
  live : List (Id × Object) := []
  dead : List Id := []
  stacks : Id → GrabStack := fun _ => ⟨[], trivial⟩
  clock : Nat := 0

def World.get (w : World) (id : Id) : Option Object := w.live.lookup id

def World.put (w : World) (id : Id) (obj : Object) : World :=
  {w with live := (id, obj) :: w.live.filter (fun entry => entry.1 != id)}

def World.kill (w : World) (id : Id) : World :=
  {w with live := w.live.filter (fun entry => entry.1 != id), dead := id :: w.dead}

def World.fresh (w : World) (id : Id) : Bool := id != 0 && !(w.get id).isSome && !w.dead.contains id

def World.setStack (w : World) (key : Id) (stack : GrabStack) : World :=
  {w with stacks := fun i => if i == key then stack else w.stacks i}

def World.xdg (w : World) (id : Id) : Option Xdg := do
  let .xdg x ← w.get id | none
  return x

def World.surface (w : World) (id : Id) : Option Surface := do
  let .surface s ← w.get id | none
  return s

def World.activeChild (w : World) (parent : Id) : Bool :=
  w.live.any fun (_, obj) => match obj with
    | .popup p => !p.dismissed && p.node.parent.any (·.id == parent)
    | _ => false

def World.newerOnToplevel (w : World) (self : Popup) : Bool :=
  self.node.rootTop.any fun top => w.live.any fun (_, obj) => match obj with
    | .popup p => !p.dismissed && p.order > self.order && p.node.rootTop == some top
    | _ => false

def World.parentMapped (w : World) (node : Node) : Bool :=
  (do
    let p ← node.parent
    let xId ← match ← w.get p.id with
      | .top x => some x
      | .popup p => some p.xdg
      | _ => none
    let x ← w.xdg xId
    return (← w.surface x.surface).mapped).getD false

structure State where
  world : World := {}
  roles : Id → Option Role := fun _ => none

def initial : State := {}

inductive Op where
  | bind (obj : Object) -- registry/environment ingress, receiver wl_display
  | createSurface (newId : Id)
  | positioner (newId : Id)
  | getXdg (newId surface : Id)
  | getTop (newId : Id)
  | getPopup (newId : Id) (parent : Option Id) (positioner : Id)
  | posSize (w h : Int) | posAnchor (w h : Int)
  | posEnum (value max : Nat)
  | ack (serial : Serial) | geometry (w h : Int)
  | attach (nonNull : Bool) (x y : Int) | commit
  | scale (value : Int) | transform (value : Int)
  -- admit is compositor policy. 'valid' abstracts a corresponding user action
  -- on this seat, independently of configure and other Wayland serials.
  | grab (seat : Id) (serial : Serial) (valid admit : Bool)
  | reposition (positioner token : Nat)
  | foreignRole (surface : Id) (resource : Option Id) (iface : String)
  | destroy | inert
  deriving Repr

structure Request where
  object : Id
  interface : String
  op : Op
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

inductive Event where
  | configure (role xdg : Id) (roleIface : String)
  | popupDone (popup : Id)
  | repositioned (popup xdg : Id) (token : Nat)
  deriving Repr, BEq

structure Fault where
  object : Id
  interface : String
  code : Nat
  deriving Repr, BEq

inductive Outcome where
  | ok (next : State) (required : List Event)
  | protocolError (fault : Fault)
  | unspecified (reason : Gap)

inductive Decision where
  | accept (w : World) (events : List Event := []) (give : Option (Id × Role) := none)
  | reject (fault : Fault)
  | gap (reason : Gap)

private def err (id : Id) (iface : String) (code : Int) : Decision :=
  .reject ⟨id, iface, code.toNat⟩
private def wmErr (id : Id) (e : xdg_wm_base.Enum_error) := err id "xdg_wm_base" e.value
private def xErr (id : Id) (e : xdg_surface.Enum_error) := err id "xdg_surface" e.value
private def sErr (id : Id) (e : wl_surface.Enum_error) := err id "wl_surface" e.value
private def posErr (id : Id) := err id "xdg_positioner" xdg_positioner.Enum_error.invalid_input.value

private def positionerFault (wm : Id) (p : Positioner) : Option Decision :=
  -- “a non-zero size set by set_size, and a non-zero anchor rectangle set by
  -- set_anchor_rect”; “Passing an incomplete xdg_positioner object when
  -- positioning a surface raises an invalid_positioner error.”
  if !p.size || p.anchor == .zero then some (wmErr wm .invalid_positioner)
  else if p.anchor == .degenerate then some (.gap .degenerateAnchor)
  else none
-- wl_display.error: “object_id: object where the error occurred”. A stale
-- incarnation has no wire recipient in the model; normalize that error to display.
private def badObject := err 1 "wl_display" 0
private def badMethod := err 1 "wl_display" 1

private def resetBase (x : Xdg) : Xdg :=
  {x with initialCommit := false, offered := [], acked := false}

private def finishRole (w : World) (id xId : Id) (x : Xdg) : World :=
  let w := (w.kill id).put xId (.xdg {resetBase x with roleObject := none})
  match w.surface x.surface with
  | some s => w.put x.surface (.surface {s with mapped := false})
  | none => w

private def endGrab (w : World) (p : Popup) : World :=
  match p.grabSeat with
  | some key =>
    let stack := w.stacks key
    if stack.nodes.head? == some p.node then w.setStack key stack.pop else w
  | none => w

private def canDismiss (w : World) (p : Popup) : Bool :=
  -- “When a compositor dismisses popups, it will follow the same dismissing
  -- order as required from the client.”
  p.grabSeat.all fun key =>
    let stack := (w.stacks key).nodes
    !stack.contains p.node || stack.head? == some p.node

private def dismiss (w : World) (id : Id) (p : Popup) : World :=
  let w := (endGrab w p).put id (.popup {p with dismissed := true})
  match w.xdg p.xdg with
  | none => w
  | some x => match w.surface x.surface with
    | none => w
    | some s => w.put x.surface (.surface {s with mapped := false})

private def roleFault (s : State) (base : Id) (x : Xdg) (id : Id) (role : Role) : Option Decision :=
  -- “Giving the current role again is allowed, unless explicitly forbidden”.
  -- “The wl_surface for any given xdg_surface can have at most one role”.
  -- already_constructed: “Surface was already constructed”.
  if x.roleObject.isSome then some (xErr base .already_constructed)
  else if (s.roles x.surface).any (· != role) then some (wmErr x.wm .role)
  else if !s.world.fresh id then some badObject
  else none

private def roleStart (w : World) (base : Id) (x : Xdg) (id : Id)
    (role : Role) (obj : Object) : Decision :=
  .accept ((w.put base (.xdg {x with roleObject := some id})).put id obj)
    [] (some (x.surface, role))

private def commitSurface (w : World) (id : Id) (s : Surface) : Decision := Id.run do
  -- “wl_surface.commit makes the pending wl_buffer the new surface contents”.
  let buffer := s.pendingBuffer.getD s.buffer
  let next := {s with pendingBuffer := none, buffer := buffer}
  let some base := s.xdg | return .accept (w.put id (.surface next))
  let some x := w.xdg base | return badObject
  -- “must acknowledge it and is then allowed to attach a buffer”.
  if buffer && !x.acked then return xErr base .unconfigured_buffer
  let some role := x.roleObject | return xErr base .not_constructed
  let some obj := w.get role | return badObject
  let mut updated := w
  if let .popup p := obj then
    -- “a parent surface must be specified using some other protocol, before
    -- committing the initial state”; “parent ... must be mapped ... before the ... popup itself”.
    if p.dismissed then return .gap .dismissedPopup
    if p.node.parent.isNone then return .gap .missingParent
    if buffer && !w.parentMapped p.node then return .gap .unmappedParent
    -- “the client must perform the initial commit again before attaching a buffer”;
    -- popup configure is “only ever sent once” through v2, and v3 lists
    -- reactive positioners and reposition as reasons to send it again.
    if p.everMapped && !x.initialCommit then return .gap .popupReconfigure
    -- not_the_topmost_popup: “the client tried to map or destroy a non-topmost popup”.
    if buffer && !s.mapped then
      if w.activeChild role || w.newerOnToplevel p then
        return wmErr x.wm .not_the_topmost_popup
      updated := w.put role (.popup {p with everMapped := true})
  -- “the following wl_surface.commit will remove the surface content” (NULL attach).
  -- “the client must perform the initial commit again before attaching a buffer”.
  if s.mapped && !buffer then
    if w.activeChild role then return .gap .parentEnds
    return .accept ((w.put id (.surface {next with mapped := false})).put base (.xdg (resetBase x)))
  -- “must perform an initial commit without any buffer attached. The compositor
  -- will reply with initial wl_surface state ... followed by an xdg_surface.configure”.
  if !x.initialCommit then
    return .accept ((w.put id (.surface next)).put base (.xdg {x with initialCommit := true}))
      [.configure role base obj.iface]
  -- “(3) the client has committed a buffer to the surface”. Geometry and pixels omitted.
  return .accept (updated.put id (.surface {next with mapped := buffer}))

private def grabPopup (w : World) (id : Id) (p : Popup)
    (key : Id) (valid admit : Bool) : Decision := Id.run do
  if p.dismissed then return .gap .dismissedPopup
  -- invalid_grab: “tried to grab after being mapped”.
  if p.everMapped then return err id "xdg_popup" xdg_popup.Enum_error.invalid_grab.value
  -- “This request makes the created popup take an explicit grab.” No repeat rule.
  if p.grabSeat.isSome then return .gap .grabAgain
  let some parent := p.node.parent | return .gap .nullParentGrab
  let stack := w.stacks key
  let mut start := false
  match w.get parent.id with
  | some (.top _) => start := true
  | some (.popup up) =>
    -- “If the parent is a grabbing popup which has already been dismissed, this
    -- popup will be immediately dismissed. If the parent ... did not take an
    -- explicit grab, an error will be raised.”
    if up.grabSeat.isNone then return .gap .noParentGrab
    if up.dismissed then return .accept (dismiss w id p) [.popupDone id]
    if up.grabSeat != some key then return .gap .grabNotTop
  | _ => return .gap .parentEnds
  -- “with this popup now being the topmost popup”. Does not define how to
  -- reconcile a grab on a different branch with the existing stack.
  if w.activeChild id then return .gap .grabNotTop
  if (if start then !stack.nodes.isEmpty else stack.nodes.head? != some parent) then
    return .gap .grabNotTop
  -- “must be used in response to some sort of user action”; the serial
  -- “should be passed as 'serial'”. No invalid-serial disposition is named.
  if !valid then return .gap .invalidGrabSerial
  -- “If the compositor denies the grab, the popup will be immediately dismissed”.
  if !admit then return .accept (dismiss w id p) [.popupDone id]
  let obj := Object.popup {p with grabSeat := some key}
  if start then return .accept ((w.put id obj).setStack key (GrabStack.pushRoot p.node))
  if h : p.node.parent = stack.nodes.head? then
    if hn : stack.nodes ≠ [] then
      return .accept ((w.put id obj).setStack key (stack.push p.node h hn))
  return .gap .grabNotTop

private def consume (serial : Serial) (offered : List Serial) : Option (List Serial) :=
  match offered with
  | [] => none
  | head :: tail => if head == serial then some tail else consume serial tail

private def decide (s : State) (id : Id) (obj : Object) (op : Op) : Decision := Id.run do
  let w := s.world
  match obj, op with
  -- “create a new surface”; “Create a positioner object”.
  | .compositor v, .createSurface n =>
    return if w.fresh n then .accept (w.put n (.surface {version := v})) else badObject
  | .wm _, .positioner n =>
    return if w.fresh n then .accept (w.put n (.pos {})) else badObject
  | .wm version, .getXdg n surface =>
    let some wl := w.surface surface | return badObject
    -- “It is illegal to create an xdg_surface for a wl_surface which already
    -- has an assigned role and this will result in a role error.”
    if (s.roles surface).isSome then return wmErr id .role
    -- “has a buffer attached or committed is a client error”. No code named.
    if wl.buffer || wl.pendingBuffer == some true then return .gap .bufferedBase
    if wl.xdg.isSome then return .gap .secondBase
    if !w.fresh n then return badObject
    return .accept ((w.put surface (.surface {wl with xdg := some n})).put n
      (.xdg {wm := id, surface := surface, version := version}))
  | .xdg x, .getTop n =>
    -- “gives the associated wl_surface the xdg_toplevel role”.
    if let some fault := roleFault s id x n .toplevel then return fault
    return roleStart w id x n .toplevel (.top id)
  | .xdg x, .getPopup n parent pos =>
    let some (.pos p) := w.get pos | return badObject
    if let some fault := positionerFault x.wm p then return fault
    -- An already-constructed receiver is not a fresh node. This check
    -- precedes the parent gap; multi-fault precedence isn't specified.
    if let some fault := roleFault s id x n .popup then return fault
    -- “gives the associated wl_surface the xdg_popup role”; “If null is
    -- passed as a parent, a parent surface must be specified using some other protocol”.
    let mut node := Node.root n
    if let some parent := parent then
      let some p := w.xdg parent | return badObject
      if p.surface == x.surface then return .gap .cyclicParent
      let some pr := p.roleObject | return .gap .rolelessParent
      match w.get pr with
      | some (.top _) => node := .child n (.top pr)
      | some (.popup up) => node := .child n up.node
      | _ => return .gap .rolelessParent
    return roleStart {w with clock := w.clock + 1} id x n .popup
      (.popup {xdg := id, node, version := x.version, order := w.clock})
  | .pos p, .posSize a b =>
    -- “If a zero or negative size is set the invalid_input error is raised.”
    return if a <= 0 || b <= 0 then posErr id
      else .accept (w.put id (.pos {p with size := true}))
  | .pos p, .posAnchor a b =>
    -- “If a negative size is set the invalid_input error is raised.”
    let anchor : Anchor := if a == 0 && b == 0 then .zero
      else if a == 0 || b == 0 then .degenerate else .nonzero
    return if a < 0 || b < 0 then posErr id
      else .accept (w.put id (.pos {p with anchor}))
  | .pos _, .posEnum a max =>
    -- “If the anchor is not in the ‘anchor’ enum, an invalid_input error is raised.”
    -- “If the gravity is not in the ‘gravity’ enum, an invalid_input error is raised.”
    return if a > max then posErr id else .accept w
  | .xdg x, .ack serial =>
    -- “A role must be assigned before any other requests are made to the xdg_surface object.”
    if x.roleObject.isNone then return xErr id .not_constructed
    -- “Sending an ack_configure request consumes the serial number ... as
    -- well as serial numbers sent by all configure events ... prior to” it.
    let some rest := consume serial x.offered | return xErr id .invalid_serial
    return .accept (w.put id (.xdg {x with offered := rest, acked := true}))
  | .xdg x, .geometry a b =>
    if x.roleObject.isNone then return xErr id .not_constructed
    -- “Setting an invalid size will raise an invalid_size error.” Only explicit size modeled.
    return if a <= 0 || b <= 0 then xErr id .invalid_size else .accept w
  | .surface wl, .attach b dx dy =>
    -- “version is 5 or higher ... any non-zero x or y ... 'invalid_offset'”.
    if wl.version >= 5 && (dx != 0 || dy != 0) then return sErr id .invalid_offset
    if let some base := wl.xdg then
      -- “must acknowledge it and is then allowed to attach a buffer”.
      if b && !(w.xdg base).any (·.acked) then return xErr base .unconfigured_buffer
    -- “wl_surface.attach assigns the given wl_buffer as the pending wl_buffer”.
    return .accept (w.put id (.surface {wl with pendingBuffer := some b}))
  | .surface wl, .commit => return commitSurface w id wl
  | .surface _, .scale v =>
    -- “If the scale value is less than 1, the invalid_scale protocol error is raised.”
    return if v < 1 then sErr id .invalid_scale else .accept w
  | .surface _, .transform v =>
    -- “a value that is not in the wl_output.transform enum ... invalid_transform”.
    return if v < 0 || v > 7 then sErr id .invalid_transform else .accept w
  | .popup p, .grab seat _ valid admit =>
    let some (.seat key) := w.get seat | return badObject
    return grabPopup w id p key valid admit
  | .popup p, .reposition pos token =>
    -- <request name="reposition" since="3">; wl_display.invalid_method:
    -- “method doesn't exist on the specified interface or malformed request”.
    if p.version < 3 then return badMethod
    let some (.pos positioner) := w.get pos | return badObject
    let some x := w.xdg p.xdg | return badObject
    if p.dismissed then return .gap .dismissedPopup
    -- “Reposition an already-mapped popup.” No unmapped outcome specified.
    if !(w.surface x.surface).any (·.mapped) then return .gap .repositionUnmapped
    if let some fault := positionerFault x.wm positioner then return fault
    -- “a xdg_popup.repositioned followed by xdg_popup.configure and xdg_surface.configure”.
    return .accept w [.repositioned id p.xdg token]
  | .xdg x, .destroy =>
    -- “only be destroyed after its role object has been destroyed”.
    if x.roleObject.isSome then return xErr id .defunct_role_object
    let some wl := w.surface x.surface | return badObject
    return .accept ((w.kill id).put x.surface (.surface {wl with xdg := none}))
  | .wm _, .destroy =>
    -- “Destroying a bound xdg_wm_base object while there are surfaces still alive
    -- created by this ... instance ... will result in a defunct_surfaces error”.
    if w.live.any (fun (_, o) => match o with | .xdg x => x.wm == id | _ => false) then
      return wmErr id .defunct_surfaces
    return .accept (w.kill id)
  | .surface wl, .destroy =>
    -- “they must destroy this role object before the wl_surface, otherwise a
    -- defunct_role_object error is sent”; “xdg_surface itself is not a role”.
    if wl.foreignObject.isSome || (wl.xdg.bind w.xdg).any (·.roleObject.isSome) then
      return sErr id .defunct_role_object
    if wl.xdg.isSome then return .gap .baseOnlyDestroy
    return .accept (w.kill id)
  | .top base, .destroy =>
    -- “This request destroys the role surface and unmaps the surface”. Child fate is unstated.
    if w.activeChild id then return .gap .parentEnds
    let some x := w.xdg base | return badObject
    return .accept (finishRole w id base x)
  | .popup p, .destroy =>
    let some x := w.xdg p.xdg | return badObject
    -- “Nested popups must be destroyed in the reverse order they were created”.
    -- “A newly created xdg_popup will be stacked on top of all previously
    -- created xdg_popup surfaces associated with the same xdg_toplevel.”
    -- “If this xdg_popup is not the "topmost" popup, the
    -- xdg_wm_base.not_the_topmost_popup protocol error will be sent.”
    if w.activeChild id || (!p.dismissed && w.newerOnToplevel p) then
      return wmErr x.wm .not_the_topmost_popup
    -- “Explicitly destroying ... will also dismiss the popup, and unmap the surface”;
    -- popup_done is for compositor dismissal, not this explicit destructor.
    return .accept (finishRole (endGrab w p) id p.xdg x)
  | .foreign _, .foreignRole sid rid iface =>
    -- Boundary projection: “Surface roles are given by requests in other interfaces”.
    let some wl := w.surface sid | return badObject
    if (s.roles sid).any (· != .foreign iface) || wl.xdg.isSome then return badMethod
    if rid.any (!w.fresh ·) then return badObject
    let w := w.put sid (.surface {wl with foreignObject := rid})
    let w := rid.elim w (fun r => w.put r (.foreign iface))
    return .accept w [] (some (sid, .foreign iface))
  | .foreign _, .destroy =>
    -- “Destroying the role object does not remove the role from the wl_surface”.
    let clear (entry : Id × Object) : Id × Object := match entry with
      | (i, .surface wl) => (i, .surface (if wl.foreignObject == some id then {wl with foreignObject := none} else wl))
      | other => other
    let w := {w with live := w.live.map clear}
    return .accept (w.kill id)
  | .pos _, .destroy =>
    -- “Notify the compositor that the xdg_positioner object will no longer be used.”
    return .accept (w.kill id)
  | .seat _, .destroy =>
    -- “Using this request a client can tell the server that it is not going
    -- to use the seat object anymore.”
    return .accept (w.kill id)
  | _, .inert => return .accept w -- explicitly projected-out state/side effects
  | _, _ => return badMethod

def remember (roles : Id → Option Role) (give : Option (Id × Role)) (id : Id) : Option Role :=
  (roles id).or (give.bind fun (surface, role) => if id == surface then some role else none)

def resolve (s : State) : Decision → Outcome
  | .accept w ev role => .ok ⟨w, remember s.roles role⟩ ev
  | .reject error => .protocolError error
  | .gap reason => .unspecified reason

def step (s : State) (r : Request) : Outcome :=
  -- “Deletes the surface and invalidates its object ID”; display.invalid_object:
  -- “server couldn't find object”. Guard *before* interface/operation dispatch.
  if s.world.dead.contains r.object then resolve s badObject else
  match r.op with
  | .bind obj =>
    -- wl_registry.bind: “Binds a new, client-created object to the server using
    -- the specified name as the identifier.” Opaque prerequisite imports use the same boundary.
    match obj with
    | .compositor _ | .seat _ | .wm _ | .foreign _ =>
      if s.world.fresh r.object then resolve s (.accept (s.world.put r.object obj))
      else resolve s badObject
    | _ => resolve s badMethod
  | _ => resolve s (match s.world.get r.object with
      | some obj => if obj.iface == r.interface then decide s r.object obj r.op else badObject
      | none => badObject)

inductive Seen where
  | configure (xdg : Id) (serial : Serial)
  | popupDone (popup : Id)

-- Server-chosen serials are supplied by the configure event, not invented by
-- the executable. The request rules above still require the event sequences.
def observe (s : State) : Seen → State
  | .configure id serial =>
    match s.world.xdg id with
    | some x => {s with world := s.world.put id (.xdg {x with offered := x.offered ++ [serial]})}
    | none => s
  | .popupDone id =>
    -- “When the popup is dismissed, a popup_done event will be sent out, and
    -- at the same time the surface will be unmapped.” Keeps the protocol object alive.
    match s.world.get id with
    | some (.popup p) => if canDismiss s.world p then {s with world := dismiss s.world id p} else s
    | _ => s

end Wayland
