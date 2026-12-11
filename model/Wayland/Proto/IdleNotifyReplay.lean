import Wayland.Proto.IdleNotify
import Wayland.Replay

namespace Wayland.IdleNotify

open Replay

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op := do
  if m.interface != managerIface then none else
    let mode ← match m.name with
      | "get_idle_notification" => some Mode.ordinary
      | "get_input_idle_notification" => some Mode.inputOnly
      | _ => none
    let notification ← nullable (m.arg 0)
    let timeoutMs ← nullable (m.arg 1)
    let seat ← nullable (m.arg 2)
    if timeoutMs < UInt32.size then return .create mode notification timeoutMs.toUInt32 seat
    else none

private def output (m : Message) : Option Output :=
  if m.interface != notificationIface then none else
    match m.name with
    | "idled" => some .idled
    | "resumed" => some .resumed
    | _ => none

-- A positive output has an abstract environment witness. This supplies
-- neither a measured elapsed time nor an observed physical input.
def explainOutput (w : IdleWorld) (object : Id) (observed : Output) : Option (String × Emission) := do
  let notification ← w.data.notifications object
  let environment := match observed with
    | .idled => .quiet notification.seat notification.timeoutMs false
    | .resumed => .activity notification.seat .input
  let (clause, transition) ← fire ⟨w, object, notification, environment, .keepPhase⟩
  if transition.output == observed then some (clause, transition) else none

private def explain (w : IdleWorld) (m : Message) : Option (String × Emission) :=
  (output m).bind (explainOutput w m.object)

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decode
  observe w m := ((explain w m).map (·.2.next)).getD w
  observeClauses w m := ((explain w m).map Prod.fst).toList
  validateEvent s m :=
    if (output m).isSome && (explain s.world m).isNone then
      some "idleNotify.event lacks a live notification or breaks idled/resumed alternation"
    else none

end Wayland.IdleNotify
