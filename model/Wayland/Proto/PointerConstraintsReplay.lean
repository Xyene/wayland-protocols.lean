import Wayland.Proto.PointerConstraints
import Wayland.Replay
import Wayland.Wire.Seat

open Replay

namespace Wayland.PointerConstraints

private def decode (_ : ConstraintState) (m : Message) (_ : List Message) : Option Op :=
  let number i := num (m.arg i)
  let object i := nullable (m.arg i)
  match m.interface, m.name with
  | "zwp_pointer_constraints_v1", "lock_pointer" =>
    some (.create .lock (number 0) (number 1) (number 2) (object 3) (number 4))
  | "zwp_pointer_constraints_v1", "confine_pointer" =>
    some (.create .confine (number 0) (number 1) (number 2) (object 3) (number 4))
  | "zwp_locked_pointer_v1", "set_region" | "zwp_confined_pointer_v1", "set_region" =>
    some (.setRegion (object 0))
  | "zwp_locked_pointer_v1", "set_cursor_position_hint" =>
    some (.setHint (integer (m.arg 0), integer (m.arg 1)))
  | _, _ => none

-- These core requests currently project out region geometry. Capture the
-- revision copied into a constraint so edits or destruction of the region
-- proxy do not retroactively change pending or committed constraint state.
private def observeRequest (w : ConstraintWorld) (m : Message) : ConstraintWorld :=
  match m.interface, m.name with
  | "wl_compositor", "create_region" =>
    (nullable (m.arg 0)).elim w (fun id => w.withData (w.data.noteRegion id (some 0)))
  | "wl_region", "add" | "wl_region", "subtract" =>
    let revision := (w.data.regionRevision m.object).map (· + 1)
    w.withData (w.data.noteRegion m.object revision)
  | "wl_region", "destroy" =>
    w.withData (w.data.noteRegion m.object none)
  | "wl_surface", "commit" =>
    if commitConstraintState.test (w, m.object) then commitConstraintState.effect (w, m.object) else w
  | "wl_surface", "destroy" =>
    if surfaceRetiresWaitingLock.test (w, m.object) then surfaceRetiresWaitingLock.effect (w, m.object)
    else w.withData (w.data.detach m.object)
  | _, _ => w

private def requestClauses (w : ConstraintWorld) (m : Message) : List String :=
  let clause := match m.interface, m.name with
    | "wl_surface", "commit" => some commitConstraintState
    | "wl_surface", "destroy" => some surfaceRetiresWaitingLock
    | _, _ => none
  (clause.filter (·.test (w, m.object))).toList.map (·.id)

private def afterRequest (before : ConstraintState) (m : Message) (after : ConstraintState) :
    ConstraintState :=
  let d := after.world.data
  match m.interface, m.name with
  | "wl_seat", "get_pointer" =>
    match before.world.seatKey m.object, nullable (m.arg 0) with
    | some seat, some pointer =>
      if (after.world.get pointer).any (fun entry => entry.iface == "wl_pointer") then
        after.withData (d.notePointer pointer seat)
      else after
    | _, _ => after
  | _, _ => after

private def receiveSignal (m : Message) : Option (Kind × Signal) :=
  match m.interface, m.name with
  | "zwp_locked_pointer_v1", "locked" => some (.lock, .activate)
  | "zwp_locked_pointer_v1", "unlocked" => some (.lock, .deactivate)
  | "zwp_confined_pointer_v1", "confined" => some (.confine, .activate)
  | "zwp_confined_pointer_v1", "unconfined" => some (.confine, .deactivate)
  | _, _ => none

private def observation (w : ConstraintWorld) (m : Message) :
    Except String (ConstraintWorld × List String) :=
  match receiveSignal m with
  | some (kind, signal) => (observeSignal w m.object kind signal).map fun (next, id) => (next, [id])
  | none =>
    match m.interface, m.name with
    | "wl_seat", "capabilities" =>
      let mask := Wayland.Wire.wl_seat.Enum_capability.pointer.value.toNat
      let present := (num (m.arg 0) &&& mask) != 0
      let data := (w.seatKey m.object).elim w.data (fun seat => w.data.notePointerCapability seat present)
      .ok (w.withData data, [])
    | "wl_pointer", "motion" =>
      let guard := lockBlocksMotion
      if guard.test (w, m.object) then .error (guard.effect (w, m.object)) else .ok (w, [])
    | _, _ => .ok (w, [])

def protocol : Protocol Data Op where
  initial := {}
  interfaces := PointerConstraints.interfaces
  traceInterfaces := ["wl_seat", "wl_pointer", "wl_region"]
  rules
  decode
  afterRequest
  observeRequest
  observeRequestClauses := requestClauses
  observe w m := ((observation w m).toOption.map Prod.fst).getD w
  observeClauses w m := ((observation w m).toOption.map Prod.snd).getD []
  validateEvent s m :=
    match observation s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.PointerConstraints
