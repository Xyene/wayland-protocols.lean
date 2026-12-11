import Wayland.Proto.OutputManagement
import Wayland.Replay

open Replay

namespace Wayland.OutputManagement

def decode (_ : OState) (m : Message) (_ : List Message) : Option Op :=
  let n := fun i => nullable (m.arg i)
  let i := fun j => (m.arg j).getInt?.toOption
  match m.interface, m.name with
  | "zwlr_output_manager_v1", "create_configuration" => return .createConfiguration (← n 0) (← n 1)
  | "zwlr_output_manager_v1", "stop" => some .stop
  | "zwlr_output_configuration_v1", "enable_head" => return .enableHead (← n 0) (← n 1)
  | "zwlr_output_configuration_v1", "disable_head" => return .disableHead (← n 0)
  | "zwlr_output_configuration_head_v1", "set_mode" => return .set (.mode (← n 0))
  | "zwlr_output_configuration_head_v1", "set_custom_mode" => return .set (.customMode (← i 0) (← i 1) (← i 2))
  | "zwlr_output_configuration_head_v1", "set_position" => return .set (.position (← i 0) (← i 1))
  | "zwlr_output_configuration_head_v1", "set_transform" => return .set (.transform (← i 0))
  | "zwlr_output_configuration_head_v1", "set_scale" => return .set (.scale (← i 0))
  | "zwlr_output_configuration_head_v1", "set_adaptive_sync" => return .set (.adaptiveSync (← n 0))
  | _, _ => none

def choices (s : OState) (m : Message) : List Op :=
  if m.interface != configurationIface then [] else Id.run do
    let method ← if m.name == "test" then pure Submission.test
      else if m.name == "apply" then pure Submission.apply else return []
    let some config := s.world.data.configurations.lookup m.object | return [.submit method .failed]
    if config.submitted.isSome then return [.submit method .failed]
    if (currentEpoch s.world config).any (·.serial == config.serial) then
      return [.submit method .succeeded, .submit method .failed, .submit method .cancelled]
    if (currentEpoch s.world config).isSome then return [.submit method .cancelled]
    return [.submit method .failed, .submit method .cancelled]

def decodeResponse (name : String) : Option Response :=
  match name with
  | "succeeded" => some .succeeded
  | "failed" => some .failed
  | "cancelled" => some .cancelled
  | _ => none

def decodeEvent (m : Message) : Option Seen :=
  let id := m.object
  let args := m.args.toList
  let first := nullable (m.arg 0)
  match m.interface, m.name with
  | "zwlr_output_manager_v1", "head" => first.map (.head id)
  | "zwlr_output_manager_v1", "done" => first.map (.done id)
  | "zwlr_output_manager_v1", "finished" => some (.managerFinished id)
  | "zwlr_output_head_v1", "mode" => first.map (.mode id)
  | "zwlr_output_head_v1", "finished" => some (.headFinished id)
  | "zwlr_output_mode_v1", "finished" => some (.modeFinished id)
  | "zwlr_output_head_v1", "current_mode" =>
    first.map fun mode => .headProperty id m.name args (some mode)
  | "zwlr_output_head_v1", name =>
    if ["name", "description", "physical_size", "make", "model", "serial_number",
        "enabled", "position", "transform", "scale", "adaptive_sync"].contains name then
      some (.headProperty id name args)
    else none
  | "zwlr_output_mode_v1", name =>
    if ["size", "refresh", "preferred"].contains name then some (.modeProperty id name args) else none
  | "zwlr_output_configuration_v1", name => (decodeResponse name).map (.response id)
  | _, _ => none

def observeMessage (w : OWorld) (m : Message) : Except String (OWorld × List String) := do
  if !interfaces.contains m.interface then return (w, [])
  let some event := decodeEvent m | throw s!"outputManagement.unresolvedEvent.{m.name}"
  observe w event

def refuteResponse (s : OState) (m : Message) : Bool :=
  m.interface == configurationIface &&
    (decodeResponse m.name).any fun response =>
      (s.world.data.configurations.lookup m.object).any fun config =>
        !responseMatches ⟨s.world, m.object, config, response⟩

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  rules
  decode
  decodeChoices := choices
  observe w m := (observeMessage w m).toOption.map Prod.fst |>.getD w
  observeClauses w m := (observeMessage w m).toOption.map Prod.snd |>.getD []
  refuteEvent := refuteResponse
  validateEvent s m :=
    match observeMessage s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.OutputManagement
