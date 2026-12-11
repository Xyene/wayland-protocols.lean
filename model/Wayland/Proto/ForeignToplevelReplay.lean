import Wayland.Proto.ForeignToplevel
import Wayland.Replay

open Replay

namespace Wayland.ForeignToplevel

private def decode (_ : TState) (m : Message) (_ : List Message) : Option Op :=
  if (managerFamily m.interface).isSome && m.name == "stop" then some .stop
  else if handleFamily m.interface == some .wlr then
    match m.name with
    | "set_maximized" => some (.control .maximize)
    | "unset_maximized" => some (.control .unmaximize)
    | "set_minimized" => some (.control .minimize)
    | "unset_minimized" => some (.control .unminimize)
    | "activate" => (nullable (m.arg 0)).map (.control ∘ .activate)
    | "close" => some (.control .close)
    | "set_fullscreen" => some (.control (.fullscreen (nullable (m.arg 0))))
    | "unset_fullscreen" => some (.control .unfullscreen)
    | "set_rectangle" => (nullable (m.arg 0)).map fun surface =>
      .rectangle ⟨surface, integer (m.arg 1), integer (m.arg 2), integer (m.arg 3), integer (m.arg 4)⟩
    | _ => none
  else none

private def stateSize (m : Message) : Option Nat := do
  let value ← (m.arg 0).getStr?.toOption
  if !value.startsWith "array[" || !value.endsWith "]" then none
  else String.ofList (value.toList.drop 6 |>.dropLast) |>.toNat?

private def decodeEvent (m : Message) : Option ServerEvent :=
  match m.name with
  | "toplevel" => (nullable (m.arg 0)).map .toplevel
  | "finished" => some .finished
  | "identifier" => (m.arg 0).getStr?.toOption.map .identifier
  | "title" => (m.arg 0).getStr?.toOption.map .title
  | "app_id" => (m.arg 0).getStr?.toOption.map .appId
  | "state" => (stateSize m).map .stateBytes
  | "output_enter" => (nullable (m.arg 0)).map .outputEnter
  | "output_leave" => (nullable (m.arg 0)).map .outputLeave
  | "parent" => some (.parent (nullable (m.arg 0)))
  | "done" => some .done
  | "closed" => some .closed
  | _ => none

def observeMessage (w : TWorld) (m : Message) : Except String (TWorld × List String) := do
  if !interfaces.contains m.interface then return (w, [])
  let some event := decodeEvent m | throw "foreignToplevel.unresolvedEventPayload"
  ForeignToplevel.observe w m.object m.interface event

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decode
  observe w m := (observeMessage w m).toOption.map Prod.fst |>.getD w
  observeClauses w m := (observeMessage w m).toOption.map Prod.snd |>.getD []
  refuteEvent s m := (decodeEvent m).any (refutes s.world m.object m.interface)
  validateEvent s m :=
    match observeMessage s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.ForeignToplevel
