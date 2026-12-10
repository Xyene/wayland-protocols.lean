import Wayland.Proto.XdgShell
import Wayland.Replay

open Replay

namespace Wayland.XdgShell

private def grabRequest (m : Message) : Bool :=
  m.interface == "xdg_popup" && m.name == "grab"

private def decode (s : XState) (m : Message) (look : List Message) : Option Op :=
  let a := fun i => num (m.arg i)
  let i := fun j => integer (m.arg j)
  let o := fun j => nullable (m.arg j)
  match m.interface, m.name with
  | "xdg_wm_base", "create_positioner" => some (.positioner (a 0))
  | "xdg_wm_base", "get_xdg_surface" => some (.getXdg (a 0) (a 1))
  | "xdg_surface", "get_toplevel" => some (.getTop (a 0))
  | "xdg_surface", "get_popup" => some (.getPopup (a 0) (o 1) (a 2))
  | "xdg_positioner", "set_size" => some (.posSize (i 0) (i 1))
  | "xdg_positioner", "set_anchor_rect" => some (.posAnchor (i 2) (i 3))
  | "xdg_positioner", "set_anchor" | "xdg_positioner", "set_gravity" => some (.posEnum (a 0) 8)
  | "xdg_surface", "ack_configure" => some (.ack (a 0))
  | "xdg_surface", "set_window_geometry" => some (.geometry (i 2) (i 3))
  | "xdg_popup", "grab" =>
    let valid := (s.world.seatKey (a 0)).any fun seat => s.input.sawPress seat (a 1)
    -- An immediate popup_done can witness a policy denial.
    let admit := !look.any (fun e => e.tag == "event" && e.interface == "xdg_popup" &&
      e.name == "popup_done" && e.object == m.object)
    some (.grab (a 0) (a 1) valid admit)
  | "xdg_popup", "reposition" => some (.reposition (a 0) (a 1))
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := ["xdg_wm_base", "xdg_positioner", "xdg_surface", "xdg_toplevel", "xdg_popup"]
  rules
  decode
  lookAhead := grabRequest
  observe w m :=
    match m.interface, m.name with
    | "xdg_surface", "configure" => observeWorld w (.configure m.object (num (m.arg 0)))
    | "xdg_popup", "popup_done" => observeWorld w (.popupDone m.object)
    | _, _ => w
  coverage m :=
    if m.interface == "zwlr_layer_surface_v1" && m.name == "get_popup" then
      some "parent supplied by layer-shell, outside the XDG parent projection"
    else none
  cancelOn m e :=
    m.interface == "xdg_popup" && m.name == "popup_done" && subject e == some m.object

end Wayland.XdgShell
