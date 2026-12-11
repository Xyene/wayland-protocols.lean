import Wayland.Proto.ExportDmabuf
import Wayland.Replay

open Replay

namespace Wayland.ExportDmabuf

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op := do
  if m.interface != managerInterface || m.name != "capture_output" then none else
    return .capture (← nullable (m.arg 0)) (← (m.arg 1).getInt?.toOption) (← nullable (m.arg 2))

private def signal (m : Message) : Option Signal := do
  match m.name with
  | "frame" => return .describe (← nullable (m.arg 9))
  | "object" => return .object
  | "ready" => return .ready (← nullable (m.arg 2))
  | "cancel" => return .cancel (← CancelReason.ofWire (← nullable (m.arg 0)))
  | _ => none

private def receive (w : CaptureWorld) (m : Message) : Except String (CaptureWorld × List String) := do
  let some event := signal m | throw "exportDmabuf.incompleteFrameEvent"
  observe w m.object event

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_output", "wl_registry"]
  rules
  decode
  observe w m :=
    if m.interface == frameInterface then ((receive w m).toOption.map Prod.fst).getD w else w
  observeClauses w m :=
    if m.interface == frameInterface then ((receive w m).toOption.map Prod.snd).getD [] else []
  validateEvent s m :=
    if m.interface != frameInterface then none
    else match receive s.world m with
      | .ok _ => none
      | .error reason => some reason

end Wayland.ExportDmabuf
