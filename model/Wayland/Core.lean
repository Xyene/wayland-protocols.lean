import Lean.Data.Json
import Wayland.Wire.Core

namespace Wayland

-- IDs denote incarnations. Reusing a wire number creates a different ID.
abbrev Id := Nat
abbrev Serial := Nat
abbrev Role := String

structure RoleReservation where
  allowed : List Role
  deriving Repr

structure Surface where
  version : Nat
  roleObject : Option Id := none
  roleReservation : Option RoleReservation := none
  pendingBuffer : Option Bool := none -- none = no attach, some false = null
  buffer : Bool := false
  mapped : Bool := false
  deriving Repr

def Surface.commit (s : Surface) : Surface :=
  {s with pendingBuffer := none, buffer := s.pendingBuffer.getD s.buffer}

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

def World.get (w : World σ) (id : Id) : Option Object := w.live.lookup id

def World.put (w : World σ) (id : Id) (obj : Object) : World σ :=
  {w with live := (id, obj) :: w.live.filter (fun entry => entry.1 != id)}

def World.kill (w : World σ) (id : Id) : World σ :=
  {w with live := w.live.filter (fun entry => entry.1 != id), dead := id :: w.dead}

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

def World.withData (w : World σ) (data : τ) : World τ :=
  ⟨w.live, w.dead, data⟩

inductive InputKind where
  | pointer | keyboard | touch
  deriving Repr, BEq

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
  focus : List ((Id × InputKind) × Id) := []
  contacts : List ((Id × Int) × Id) := []
  pointerGrabs : List (Id × PointerGrab) := []

def InputState.sawPress (s : InputState) (seat : Id) (serial : Serial) : Bool :=
  s.presses.any fun p => p.seat == seat && p.serial == serial

def InputState.focused (s : InputState) (seat : Id) (kind : InputKind) : Option Id :=
  s.focus.lookup (seat, kind)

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
  | createSurface (newId : Id)
  | attach (nonNull : Bool) (x y : Int) | commit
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
  | reject (fault : Fault)
  | gap (reason : GapReason)

def Decision.withData (d : Decision σ) (f : σ → τ) : Decision τ :=
  match d with
  | .accept w events give => .accept (w.withData (f w.data)) events give
  | .reject fault => .reject fault
  | .gap reason => .gap reason

def err (id : Id) (iface : String) (code : Int) : Decision σ :=
  .reject ⟨id, iface, code.toNat⟩

-- wl_display.error: “object_id: object where the error occurred”. A stale
-- incarnation has no live wire recipient; normalize that error to display.
def badObject : Decision σ := err 1 "wl_display" 0
def badMethod : Decision σ := err 1 "wl_display" 1

def surfaceError (id : Id) (e : Wire.wl_surface.Enum_error) : Decision σ :=
  err id "wl_surface" e.value

def attachError (id : Id) (s : Surface) (x y : Int) : Option (Decision σ) :=
  -- “version is 5 or higher ... any non-zero x or y ... 'invalid_offset'”
  if s.version >= 5 && (x != 0 || y != 0) then some (surfaceError id .invalid_offset)
  else none

def coreDecision (s : State σ) (id : Id) (obj : Object) (op : CoreOp) : Decision σ := Id.run do
  let w := s.world
  match obj, op with
  | .compositor v, .createSurface n =>
    -- “create a new surface”
    return if w.fresh n then .accept (w.put n (.surface {version := v})) else badObject
  | .surface wl, .attach b x y =>
    if let some fault := attachError id wl x y then return fault
    -- “wl_surface.attach assigns the given wl_buffer as the pending wl_buffer”
    return .accept (w.put id (.surface {wl with pendingBuffer := some b}))
  | .surface wl, .commit =>
    -- “wl_surface.commit makes the pending wl_buffer the new surface contents”
    return .accept (w.put id (.surface wl.commit))
  | .surface _, .scale v =>
    -- “If the scale value is less than 1, the invalid_scale protocol error is raised.”
    return if v < 1 then surfaceError id .invalid_scale else .accept w
  | .surface _, .transform v =>
    -- “a value that is not in the wl_output.transform enum ... invalid_transform”
    return if v < 0 || v > 7 then surfaceError id .invalid_transform else .accept w
  | .surface wl, .destroy =>
    -- “they must destroy this role object before the wl_surface, otherwise a
    -- defunct_role_object error is sent”
    return if wl.roleObject.isSome then surfaceError id .defunct_role_object else .accept (w.kill id)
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
  | .accept w ev role => .ok {s with world := w, roles := remember s.roles role} ev
  | .reject error => .protocolError error
  | .gap reason => .unspecified reason

private def checkRoleReservation (s : State σ) (d : Decision σ) : Decision σ := Id.run do
  let .accept _ _ (some (surface, role)) := d | return d
  let some reservation := (s.world.surface surface).bind (·.roleReservation) | return d
  -- xdg_surface: “may not be assigned any role not based on xdg_surface”.
  -- The XML names no disposition when another protocol attempts assignment.
  return if reservation.allowed.contains role then d else .gap {name := "core.roleReserved"}

def decideRequest (rules : Rules σ α) (s : State σ) (r : Request α) : Decision σ := Id.run do
  -- “Deletes the surface and invalidates its object ID”; display.invalid_object:
  -- “server couldn't find object”. The guard precedes all protocol dispatch.
  if s.world.dead.contains r.object then return badObject
  if let .core (.bind obj _) := r.action then
    -- wl_registry.bind: “Binds a new, client-created object to the server using
    -- the specified name as the identifier.” Also used for opaque prerequisites.
    if !s.world.fresh r.object || obj.iface != r.interface then return badObject
    match obj with
    | .surface _ => return badMethod
    | _ =>
      let decision := (rules s r.object obj r.action).getD (.accept (s.world.put r.object obj))
      return checkRoleReservation s decision
  let some obj := s.world.get r.object | return badObject
  if obj.iface != r.interface then return badObject
  if let some decision := rules s r.object obj r.action then return checkRoleReservation s decision
  return checkRoleReservation s (match r.action with
    | .core op => coreDecision s r.object obj op
    | .protocol _ => badMethod)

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
  simp only [step, decideRequest, dead, ite_true, Id.run, pure, resolve, badObject, err] at h
  cases h

#print axioms stepKeepsRole
#print axioms stepRejectsDead

end Wayland
