import Wayland.Proto.TransientSeat
import Wayland.Replay

open Replay

namespace Wayland.TransientSeat

private def decodeChoices (_ : TState) (m : Message) : List Op :=
  if m.interface == manager && m.name == "create" then
    match nullable (m.arg 0) with
    | some id => [.create id true, .create id false]
    | none => []
  else []

private def seen (m : Message) : Option Seen :=
  match m.interface, m.name with
  | "wl_registry", "global" =>
    if str (m.arg 1) == "wl_seat" then (nullable (m.arg 0)).map Seen.advertised else none
  | "wl_registry", "global_remove" => (nullable (m.arg 0)).map Seen.removed
  | "ext_transient_seat_v1", "ready" =>
    (nullable (m.arg 0)).map fun name => .notice m.object (.ready (UInt32.ofNat name))
  | "ext_transient_seat_v1", "denied" => some (.notice m.object .denied)
  | _, _ => none

private def applyNotice (w : TWorld) (m : Message) : Except String (TWorld × List String) :=
  match seen m with
  | none => .ok (w, [])
  | some event => TransientSeat.observe w event

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_registry"]
  registryGlobals := ["wl_seat"]
  rules
  decodeChoices
  refuteEvent s m := (seen m).any (refutes s.world)
  validateEvent s m :=
    match applyNotice s.world m with
    | .ok _ => none
    | .error reason => some reason
  observe w m :=
    match applyNotice w m with
    | .ok (next, _) => next
    | .error _ => w
  observeClauses w m :=
    match applyNotice w m with
    | .ok (_, clauses) => clauses
    | .error _ => []

end Wayland.TransientSeat
