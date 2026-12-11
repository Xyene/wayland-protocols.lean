import Wayland.Proto.LayerShell
import Wayland.Replay

open Replay

namespace Wayland.LayerShell

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op :=
  let a := fun i => num (m.arg i)
  let i := fun j => integer (m.arg j)
  match m.interface, m.name with
  | "zwlr_layer_shell_v1", "get_layer_surface" =>
    some (.getLayerSurface (a 0) (a 1) (nullable (m.arg 2)) (a 3) (str (m.arg 4))
      (m.version.getD 1))
  | "zwlr_layer_surface_v1", "set_size" => some (.setSize (a 0) (a 1))
  | "zwlr_layer_surface_v1", "set_anchor" => some (.setAnchor (a 0))
  | "zwlr_layer_surface_v1", "set_exclusive_zone" => some (.setExclusiveZone (i 0))
  | "zwlr_layer_surface_v1", "set_margin" => some (.setMargin (i 0) (i 1) (i 2) (i 3))
  | "zwlr_layer_surface_v1", "set_keyboard_interactivity" => some (.setKeyboardInteractivity (a 0))
  | "zwlr_layer_surface_v1", "get_popup" => some (.getPopup (a 0))
  | "zwlr_layer_surface_v1", "ack_configure" => some (.ackConfigure (a 0))
  | "zwlr_layer_surface_v1", "set_layer" => some (.setLayer (a 0))
  | "zwlr_layer_surface_v1", "set_exclusive_edge" => some (.setExclusiveEdge (a 0))
  | _, _ => none

private def inheritedLayer (w : World Data) (role : Id) : Option LayerSurface := do
  let popup ← w.popup role
  let parent ← popup.externalParent
  let layer ← w.roleOf parent
  findLayer w layer

private def validateObservation (s : State Data) (m : Message) : Option String := do
  if m.interface == "wl_keyboard" && m.name == "enter" then
    let role ← s.world.roleOf (num (m.arg 1))
    let layer ← (findLayer s.world role).or (inheritedLayer s.world role)
    -- keyboard_interactivity.none: “the compositor should never assign it
    -- the keyboard focus.” Direct layer-parented popups inherit this setting.
    if layer.current.keyboardInteractivity == 0 then
      some "keyboard.enter on layer or its popup with keyboard mode none"
    else none
  else none

private def decodeObservation (m : Message) : Option Observation :=
  match m.interface, m.name with
  | "zwlr_layer_surface_v1", "configure" => some (.configure m.object (num (m.arg 0)))
  | "zwlr_layer_surface_v1", "closed" => some (.closed m.object)
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [managerIface, surfaceIface]
  traceInterfaces := ["wl_keyboard"]
  rules
  decode
  observe w m := (decodeObservation m).elim w (observeWorld w)
  observeClauses w m :=
    match decodeObservation m, findLayer w m.object with
    | some (.configure id serial), some l =>
      if receiveConfigure.test (⟨w, id, l⟩, serial) then [receiveConfigure.id] else []
    | some (.closed _), some _ => [closeLayer.id]
    | _, _ => []
  validateEvent := validateObservation
  cancelOn m e :=
    m.interface == surfaceIface && m.name == "closed" && subject e == some m.object

end Wayland.LayerShell
