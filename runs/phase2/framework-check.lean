import Wayland.Replay

open Lean Wayland Replay

def register (role : String) : Protocol Nat Unit where
  initial := 0
  interfaces := [role]
  rules s id obj action :=
    match obj, action with
    | .surface _, .protocol () =>
      if s.roleConflicts id role then some (surfaceError id .defunct_role_object)
      else some (.accept (s.world.withData (s.world.data + 1)) [] (some (id, role)))
    | _, _ => none

def checkProduct : Bool := Id.run do
  let p := (register "first_role").product (register "second_role")
  let run := step p.rules
  let init := initial p.initial
  let .ok s _ := run init ⟨2, "wl_compositor", .core (.bind (.compositor 6) 6)⟩ | return false
  let .ok s _ := run s ⟨2, "wl_compositor", .core (.createSurface 3)⟩ | return false
  let .ok s _ := run s ⟨3, "wl_surface", .protocol (.inr ())⟩ | return false
  let .protocolError _ := run s ⟨3, "wl_surface", .protocol (.inl ())⟩ | return false
  let .ok s _ := run s ⟨3, "wl_surface", .core .destroy⟩ | return false
  let .protocolError _ := run s ⟨3, "wl_surface", .protocol (.inr ())⟩ | return false
  return s.world.data == (0, 1) && s.roles 3 == some "second_role"

def inputMsg (iface name : String) (args : Array Json) : Message :=
  ⟨"event", 1, 2, iface, name, args, some 42, none, .null⟩

def checkInput : Bool := Id.run do
  let state := inputEvent {} (inputMsg "wl_pointer" "enter" #[toJson (9 : Nat), toJson (5 : Nat)])
  let state := inputEvent state (inputMsg "wl_pointer" "button"
    (#[10, 0, 0, 1].map (fun n : Nat => toJson n)))
  let state := inputEvent state (inputMsg "wl_touch" "down"
    (#[11, 0, 6, 2].map (fun n : Nat => toJson n)))
  let active := state.focused 42 .pointer == some 5 && state.touchSurface 42 2 == some 6
  let state := inputEvent state (inputMsg "wl_touch" "cancel" #[])
  return active && (state.touchSurface 42 2).isNone &&
    state.sawPress 42 10 && state.sawPress 42 11 && !(state.sawPress 43 11)

#guard checkProduct
#guard checkInput
