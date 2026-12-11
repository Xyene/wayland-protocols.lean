import Wayland.Core
import Wayland.Wire.RelativePointer

namespace Wayland.RelativePointer

def managerIface := "zwp_relative_pointer_manager_v1"
def pointerIface := "zwp_relative_pointer_v1"
def interfaces := [managerIface, pointerIface]

structure Listener where
  sourcePointer : Id
  seat : Id
  deriving DecidableEq, Repr

structure Data where
  pointerSeats : Id → Option Id := fun _ => none
  listeners : Id → Option Listener := fun _ => none

abbrev RelativeWorld := World Data
abbrev RelativeState := State Data

inductive Op where
  | getRelativePointer (newId pointer : Id)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/relative-pointer/relative-pointer-unstable-v1.xml",
    iface, element, quote⟩

def livePointer (w : RelativeWorld) (id : Id) : Bool :=
  w.liveRecipient ⟨id, "wl_pointer", "get_relative_pointer", []⟩

-- An accepted wl_seat.get_pointer contributes provenance through the replay
-- hook. The extension keeps the seat on each child after that pointer retires.
def learnPointer (w : RelativeWorld) (seatObject pointer : Id) : RelativeWorld :=
  match w.seatKey seatObject with
  | some seat =>
    if livePointer w pointer then
      w.withData {w.data with pointerSeats := fun id =>
        if id = pointer then some seat else w.data.pointerSeats id}
    else w
  | none => w

def forgetPointer (w : RelativeWorld) (pointer : Id) : RelativeWorld :=
  w.withData {w.data with pointerSeats := fun id =>
    if id = pointer then none else w.data.pointerSeats id}

def setListener (w : RelativeWorld) (id : Id) (entry : Option Listener) : RelativeWorld :=
  w.withData {w.data with listeners := fun i => if i = id then entry else w.data.listeners i}

structure BindContext where
  world : RelativeWorld
  manager : Id
  version : Nat

def bindClause : Clause BindContext (Decision Data) where
  id := "zwp_relative_pointer_manager_v1.bind.manager"
  xml := anchor managerIface "description"
    "A global interface used for getting the relative pointer object for a given pointer."
  phase := .receiver
  guard := Guard.ofDecidable (fun c => c.version = Wire.zwp_relative_pointer_manager_v1.version)
  effect c := .accept (c.world.put c.manager (.foreign managerIface))

structure Construction where
  world : RelativeWorld
  newId : Id
  pointer : Id
  seat : Id

def createClause : Clause Construction (Decision Data) where
  id := "zwp_relative_pointer_manager_v1.get_relative_pointer.create"
  xml := anchor managerIface "request/get_relative_pointer"
    "Create a relative pointer interface given a wl_pointer object."
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.world.fresh c.newId = true ∧
    livePointer c.world c.pointer = true ∧ c.world.data.pointerSeats c.pointer = some c.seat
  effect c := .accept
    (setListener (c.world.put c.newId (.foreign pointerIface)) c.newId
      (some ⟨c.pointer, c.seat⟩))

structure Retirement where
  world : RelativeWorld
  object : Id

def retireManagerClause : Clause Retirement (Decision Data) where
  id := "zwp_relative_pointer_manager_v1.destroy.retire"
  xml := anchor managerIface "request/destroy"
    "Used by the client to notify the server that it will no longer use this relative pointer manager object."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.world.kill c.object)

def retirePointerClause : Clause Retirement (Decision Data) where
  id := "zwp_relative_pointer_v1.destroy.retire"
  xml := anchor pointerIface "request/destroy" "release the relative pointer object"
  phase := .state
  guard := Guard.ofBool (fun c => (c.world.data.listeners c.object).isSome)
  effect c := .accept (setListener (c.world.kill c.object) c.object none)

def rules : Rules Data Op := fun s id object action => do
  let .foreign iface := object | none
  let w := s.world
  if iface == managerIface then
    match action with
    | .core (.bind _ version) =>
      let c : BindContext := ⟨w, id, version⟩
      return if bindClause.test c then Decision.ofClause bindClause c
        else .gap {name := "relativePointer.unsupportedBindVersion"}
    | .protocol (.getRelativePointer newId pointer) =>
      if !w.fresh newId || !livePointer w pointer then
        return .gap {name := "relativePointer.invalidConstructorArguments", requiresError := true}
      let some seat := w.data.pointerSeats pointer |
        return .gap {name := "relativePointer.unknownSeat"}
      let c : Construction := ⟨w, newId, pointer, seat⟩
      return if createClause.test c then Decision.ofClause createClause c else badObject
    | .core .destroy => return Decision.ofClause retireManagerClause ⟨w, id⟩
    | _ => return badMethod
  else if iface == pointerIface then
    match action with
    | .core .destroy =>
      let c : Retirement := ⟨w, id⟩
      return if retirePointerClause.test c then Decision.ofClause retirePointerClause c else badObject
    | _ => return badMethod
  else none

def step := Wayland.step rules

abbrev Motion := Wire.zwp_relative_pointer_v1.Event

def Motion.microseconds : Motion → Nat
  | .relative_motion hi lo _ _ _ _ => hi.toNat * 2^32 + lo.toNat

structure MotionContext where
  state : RelativeState
  object : Id
  listener : Listener
  focus : Id
  motion : Motion

def focusedMotionClause : Clause MotionContext Motion where
  id := "zwp_relative_pointer_v1.relative_motion.seat_focus"
  xml := anchor pointerIface "description"
    "It shares the same focus as wl_pointer objects of the same seat and will only emit events when it has focus."
  phase := .state
  guard := Guard.ofDecidable fun c =>
    c.state.world.liveRecipient ⟨c.object, pointerIface, "relative_motion", []⟩ = true ∧
      c.state.world.data.listeners c.object = some c.listener ∧
      c.state.input.focused c.listener.seat .pointer = some c.focus
  effect c := c.motion

-- This is an observation guard. A missing focus witness does not imply
-- the server sent an unfocused event.
def observeMotion (s : RelativeState) (object : Id) (motion : Motion) :
    Except String (Id × Motion) := do
  let some listener := s.world.data.listeners object | throw "relativePointer.unknownListener"
  let some focus := s.input.focused listener.seat .pointer | throw "relativePointer.unknownSeatFocus"
  let c : MotionContext := ⟨s, object, listener, focus, motion⟩
  if focusedMotionClause.test c then
    return (focus, focusedMotionClause.effect c)
  throw "relativePointer.invalidMotionReceiver"

end Wayland.RelativePointer
