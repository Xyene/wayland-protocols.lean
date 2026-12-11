import Wayland.Proto.PointerGestures
import Wayland.Replay

open Lean Replay

namespace Wayland.PointerGestures

private def decode (_ : GState) (m : Message) (_ : List Message) : Option Op := do
  if m.interface != managerInterface then none else
    let kind ← match m.name with
      | "get_swipe_gesture" => some Kind.swipe
      | "get_pinch_gesture" => some Kind.pinch
      | "get_hold_gesture" => some Kind.hold
      | _ => none
    return .getGesture kind (← nullable (m.arg 0)) (← nullable (m.arg 1))

private def observeMessage (w : GWorld) (m : Message) :
    Except String (GWorld × List String) := do
  if !interfaces.contains m.interface then return (w, [])
  let s ← match m.name with
    | "begin" => do
      let some surface := nullable (m.arg 2) | throw "pointerGestures.unknownBeginSurface"
      let some fingers := nullable (m.arg 3) | throw "pointerGestures.unknownFingerCount"
      let some serial := nullable (m.arg 0) | throw "pointerGestures.unknownBeginSerial"
      pure (Signal.begin ⟨surface, fingers, serial⟩)
    | "update" => pure .update
    | "end" => do
      let some cancelled := (m.arg 2).getInt?.toOption | throw "pointerGestures.unknownCancellation"
      pure (.end cancelled)
    | _ => throw "pointerGestures.unsupportedEvent"
  observe w m.object m.interface s

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_seat", "wl_pointer"]
  rules
  decode
  observeRequest w m :=
    if m.interface == "wl_seat" && m.name == "get_pointer" then
      (nullable (m.arg 0)).elim w (learnPointer w m.object)
    else w
  observe w m := ((observeMessage w m).map Prod.fst).toOption.getD w
  observeClauses w m := ((observeMessage w m).map Prod.snd).toOption.getD []
  validateEvent s m :=
    match observeMessage s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.PointerGestures
