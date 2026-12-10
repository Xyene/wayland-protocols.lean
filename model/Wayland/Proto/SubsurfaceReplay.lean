import Wayland.Proto.Subsurface
import Wayland.Replay

open Replay

namespace Wayland.Subsurface

private def decode (s : State Data) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wl_subcompositor", "get_subsurface" =>
    some (.getSubsurface (num (m.arg 0)) (num (m.arg 1)) (num (m.arg 2)))
  | "wl_subsurface", "set_position" => some (.setPosition (integer (m.arg 0)) (integer (m.arg 1)))
  | "wl_subsurface", "place_above" => some (.place (num (m.arg 0)) true)
  | "wl_subsurface", "place_below" => some (.place (num (m.arg 0)) false)
  | "wl_subsurface", "set_sync" => some (.setSync true)
  | "wl_subsurface", "set_desync" => some (.setSync false)
  | "wl_surface", "offset" =>
    if (linkFrom s.world.data.topology.links m.object).isSome then some .offset else none
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := ["wl_subcompositor", "wl_subsurface"]
  traceInterfaces := ["wl_keyboard"]
  rules
  decode
  afterRequest _ msg next :=
    match msg.interface, msg.name with
    | "wl_surface", "commit" => {next with world := afterRootCommit next.world msg.object}
    | "wl_surface", "destroy" => {next with world := afterParentDestroy next.world msg.object}
    | _, _ => {next with world := refresh next.world}
  observe w _ := refresh w
  validateEvent s m :=
    -- “A sub-surface never has the keyboard focus of any seat.”
    if m.interface == "wl_keyboard" && m.name == "enter" &&
        (linkFrom s.world.data.topology.links (num (m.arg 1))).isSome then
      some "keyboard.enter names a subsurface"
    else none

end Wayland.Subsurface
