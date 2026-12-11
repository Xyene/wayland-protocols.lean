import Wayland.Proto.GammaControl
import Wayland.Replay

open Replay

namespace Wayland.GammaControl

private def requests (s : GammaState) (m : Message) : List Op := Id.run do
  if m.interface == managerIface && m.name == "get_gamma_control" then
    let some newId := nullable (m.arg 0) | return []
    let some output := nullable (m.arg 1) | return []
    let decline := [.getControl newId output false]
    return if grantAvailable s.world output then .getControl newId output true :: decline else decline
  if m.interface == controlIface && m.name == "set_gamma" then
    -- The normalized FD is opaque. Keep the dispositions explicit without
    -- inferring validity from a future error, failed notice, or roundtrip.
    let active := (s.world.data.controls m.object).any fun c =>
      decide ((⟨s.world, m.object, c, .submit, none⟩ : Use).canSet)
    return if active then [.setGamma .submit none, .setGamma .invalid none, .setGamma .fail none]
      else [.setGamma .submit none]
  return []

private def events (w : GammaWorld) (m : Message) : Option (GammaWorld × List String) := do
  if m.interface != controlIface then none
  else if m.name == "gamma_size" then observation w m.object (.size (← nullable (m.arg 0)))
  else if m.name == "failed" then observation w m.object .failed
  else none

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_output", "wl_registry"]
  rules
  decodeChoices := requests
  observe w m := ((events w m).map Prod.fst).getD w
  observeClauses w m := ((events w m).map Prod.snd).getD []
  validateEvent s m :=
    if m.interface == controlIface && (events s.world m).isNone
    then some s!"gammaControl.unexplained.{m.name}"
    else none

end Wayland.GammaControl
