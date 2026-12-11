import Wayland.Proto.ImageCopyCapture
import Wayland.Replay

open Replay

namespace Wayland.ImageCopyCapture

private def rect (m : Message) : Rectangle :=
  ⟨integer (m.arg 0), integer (m.arg 1), integer (m.arg 2), integer (m.arg 3)⟩

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op :=
  let a i := num (m.arg i)
  match m.interface, m.name with
  | "ext_output_image_capture_source_manager_v1", "create_source" => some (.source (a 0) (.output (a 1)))
  | "ext_foreign_toplevel_image_capture_source_manager_v1", "create_source" =>
    some (.source (a 0) (.toplevel (a 1)))
  | "ext_image_copy_capture_manager_v1", "create_session" => some (.session (a 0) (a 1) (a 2))
  | "ext_image_copy_capture_manager_v1", "create_pointer_cursor_session" =>
    some (.cursor (a 0) (a 1) (a 2))
  | "ext_image_copy_capture_session_v1", "create_frame" => some (.frame (a 0))
  | "ext_image_copy_capture_cursor_session_v1", "get_capture_session" => some (.cursorSession (a 0))
  | "ext_image_copy_capture_frame_v1", "attach_buffer" => some (.attach (a 0))
  | "ext_image_copy_capture_frame_v1", "damage_buffer" => some (.damage (rect m))
  | "ext_image_copy_capture_frame_v1", "capture" => some .capture
  | _, _ => none

private def sessionEvent (m : Message) : Option SessionEvent :=
  match m.name with
  | "buffer_size" => some (.size (num (m.arg 0)) (num (m.arg 1)))
  | "shm_format" => some (.shm (num (m.arg 0)))
  | "dmabuf_format" => some (.dmabuf (num (m.arg 0)))
  | "dmabuf_device" => some .device
  | "done" => some .done
  | "stopped" => some .stopped
  | _ => none

private def frameEvent (m : Message) : Option FrameEvent :=
  match m.name with
  | "transform" => some (.transform (num (m.arg 0)))
  | "damage" => some (.damage (rect m))
  | "presentation_time" => some (.time (num (m.arg 0)) (num (m.arg 1)) (num (m.arg 2)))
  | "ready" => some .ready
  | "failed" => some (.failed (num (m.arg 0)))
  | _ => none

private def cursorEvent (m : Message) : Option CursorEvent :=
  match m.name with
  | "enter" => some .enter
  | "leave" => some .leave
  | "position" => some (.position (integer (m.arg 0)) (integer (m.arg 1)))
  | "hotspot" => some (.hotspot (integer (m.arg 0)) (integer (m.arg 1)))
  | _ => none

private def observeMessage (w : CaptureWorld) (m : Message) :
    Except String (CaptureWorld × List String) := do
  let id := m.object
  if m.interface == sessionIface then
    let some e := sessionEvent m | throw "imageCopyCapture.unknownSessionEvent"
    let some s := w.data.sessions.lookup id | throw "imageCopyCapture.unresolvedSession"
    let (state, clause) ← observeSession s e
    return (setSession w id state, [clause])
  if m.interface == frameIface then
    let some e := frameEvent m | throw "imageCopyCapture.unknownFrameEvent"
    let some f := w.data.frames.lookup id | throw "imageCopyCapture.unresolvedFrame"
    let (state, clause) ← observeFrame f e
    let updated := setFrame w id state
    match e with
    | .ready => return (advanceHotspot updated f.session, [clause])
    | _ => return (updated, [clause])
  if m.interface == cursorIface then
    let some e := cursorEvent m | throw "imageCopyCapture.unknownCursorEvent"
    let some c := w.data.cursors.lookup id | throw "imageCopyCapture.unresolvedCursor"
    let (state, clause) ← observeCursor c e
    return (setCursor w id state, [clause])
  return (w, [])

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_output", "wl_registry", "wl_pointer", "ext_foreign_toplevel_handle_v1"]
  rules
  decode
  observe w m := (observeMessage w m).toOption.map Prod.fst |>.getD w
  observeClauses w m := (observeMessage w m).toOption.map Prod.snd |>.getD []
  validateEvent s m :=
    match observeMessage s.world m with
    | .ok _ => none
    | .error message => some message

end Wayland.ImageCopyCapture
