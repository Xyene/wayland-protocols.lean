import Wayland.Proto.XdgShell
import Wayland.Replay

open Replay

namespace Wayland.XdgShell

def decodeGrabChoices (s : XState) (m : Message) : List Op :=
  if m.interface == "xdg_popup" && m.name == "grab" then
    let seat := num (m.arg 0)
    let serial := num (m.arg 1)
    let observedPress := (s.world.seatKey seat).any (fun key => s.input.sawPress key serial)
    -- The request conveys no decision about policy. Without positive input
    -- evidence, the model can report the invalidGrabSerial gap.
    if observedPress then [.grab seat serial true true, .grab seat serial true false]
    else [.grab seat serial false false]
  else []

theorem decodedAdmittedGrab_hasPress
    (h : Op.grab seat serial true true ∈ decodeGrabChoices s m) :
    ∃ key press, s.world.seatKey seat = some key ∧ press ∈ s.input.presses ∧
      press.seat = key ∧ press.serial = serial := by
  unfold decodeGrabChoices at h
  split at h
  · dsimp only at h
    split at h
    · rename_i observed
      simp at h
      obtain ⟨rfl, rfl⟩ := h
      cases lookup : s.world.seatKey (num (m.arg 0)) with
      | none => simp [lookup] at observed
      | some key =>
        simp only [lookup, Option.any_some, InputState.sawPress] at observed
        obtain ⟨press, present, fields⟩ := List.any_eq_true.mp observed
        have pair := Bool.and_eq_true_iff.mp fields
        exact ⟨key, press, rfl, present, beq_iff_eq.mp pair.1, beq_iff_eq.mp pair.2⟩
    · simp at h
  · simp at h

#print axioms decodedAdmittedGrab_hasPress

private def decode (_ : XState) (m : Message) (_ : List Message) : Option Op :=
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
  | "xdg_positioner", "set_anchor" => some (.posAnchorValue (a 0))
  | "xdg_positioner", "set_gravity" => some (.posGravity (a 0))
  | "xdg_positioner", "set_constraint_adjustment" => some (.posConstraints (a 0))
  | "xdg_surface", "ack_configure" => some (.ack (a 0))
  | "xdg_surface", "set_window_geometry" => some (.geometry (i 0) (i 1) (i 2) (i 3))
  | "xdg_toplevel", "set_min_size" => some (.limit .minimum (i 0) (i 1) false)
  | "xdg_toplevel", "set_max_size" => some (.limit .maximum (i 0) (i 1) false)
  | "xdg_toplevel", "resize" => some (.resize (a 0) (a 1) (a 2))
  | "xdg_popup", "reposition" => some (.reposition (a 0) (a 1))
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := ["xdg_wm_base", "xdg_positioner", "xdg_surface", "xdg_toplevel", "xdg_popup"]
  rules
  decode
  decodeChoices s m := Id.run do
    if m.interface != "xdg_toplevel" then return decodeGrabChoices s m
    let some (.limit side a b _) := decode s m [] | return []
    let some (.top id) := resource s.world m.object | return []
    let some x := base s.world id | return []
    if !(x.hints.stage side (a, b)).pending.invalid then return []
    return [.limit side a b false, .limit side a b true]
  observeRequest w m := Id.run do
    -- These successful constructors can change the bounds used by XDG.
    -- They need not occur after get_xdg_surface.
    let surface := match m.interface, m.name with
      | "wl_subcompositor", "get_subsurface" => some (num (m.arg 2))
      | "wp_viewporter", "get_viewport" => some (num (m.arg 1))
      | _, _ => none
    let some id := surface | return w
    return {w with data := {w.data with compositeBounds := id :: w.data.compositeBounds}}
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
