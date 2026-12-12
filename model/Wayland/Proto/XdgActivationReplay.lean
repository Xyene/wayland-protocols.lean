import Wayland.Proto.XdgActivation
import Wayland.Replay

namespace Wayland.XdgActivation

open Replay

private def decode (_ : AState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "xdg_activation_v1", "get_activation_token" => some (.getToken (num (m.arg 0)))
  | "xdg_activation_v1", "activate" => some (.activate (str (m.arg 0)) (num (m.arg 1)))
  | "xdg_activation_token_v1", "set_serial" => some (.setSerial (num (m.arg 0)) (num (m.arg 1)))
  | "xdg_activation_token_v1", "set_app_id" => some (.setAppId (str (m.arg 0)))
  | "xdg_activation_token_v1", "set_surface" => some (.setSurface (num (m.arg 0)))
  | "xdg_activation_token_v1", "commit" => some .commit
  | _, _ => none

private def alternatives (s : AState) (m : Message) : List Op :=
  if m.interface == token && (s.world.data.tokens m.object).any (·.stage != .editing) then
    match decode s m [] with
    | some action =>
      let eligible := match action with
        | .setSerial _ seat => (s.world.seatKey seat).isSome
        | .setSurface surface => (s.world.surface surface).isSome
        | .setAppId .. | .commit => true
        | _ => false
      -- The enum permits this reading. Keep the open response as well.
      if eligible then [.rejectLate m.name, action] else []
    | none => []
  else []

private def isDone (m : Message) : Bool :=
  m.interface == token && m.name == "done"

private def knownHandle (m : Message) : Option String := do
  let known ← (field (field m.raw "known") "args").getArr?.toOption
  let exact ← known[0]?.bind (·.getBool?.toOption)
  if exact then (m.arg 0).getStr?.toOption else none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [manager, token]
  rules
  decode
  decodeChoices := alternatives
  observe w m :=
    if isDone m then (observeDone w m.object (knownHandle m)).getD w else w
  observeClauses w m :=
    if isDone m && (observeDone w m.object (knownHandle m)).isSome then [receiveDone.id] else []
  validateEvent s m :=
    if !isDone m then none
    else match doneContext s.world m.object (knownHandle m) with
      | none => some "xdgActivation.doneWithoutTokenRequest"
      | some ctx =>
        if ctx.value.stage != .awaitingDone || (ctx.world.data.issued ctx.id).isSome then
          some "xdgActivation.doneOutsideCommit"
        else if !receiveDone.test ctx then some "xdgActivation.repeatedTokenString"
        else none

end Wayland.XdgActivation
