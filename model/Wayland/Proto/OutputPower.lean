import Wayland.Core
import Wayland.Wire.OutputPower

namespace Wayland.OutputPower

open Wire

def managerIface := "zwlr_output_power_manager_v1"
def controlIface := "zwlr_output_power_v1"
def interfaces := [managerIface, controlIface]

abbrev Mode := zwlr_output_power_v1.Enum_mode

def modeOf (raw : Nat) : Option Mode :=
  if raw == (.off : Mode).value.toNat then some .off
  else if raw == (.on : Mode).value.toNat then some .on
  else none

inductive Status where
  | active
  | denied
  | failing
  | failed
  deriving Repr, DecidableEq

structure Control where
  output : Id
  status : Status
  commanded : Option Mode := none
  reported : Option Mode := none
  deriving Repr, DecidableEq

structure Data where
  controls : Id → Option Control := fun _ => none

abbrev PowerWorld := World Data
abbrev PowerState := State Data

def putControl (w : PowerWorld) (id : Id) (control : Option Control) : PowerWorld :=
  w.withData {controls := fun candidate => if candidate = id then control else w.data.controls candidate}

def liveAs (w : PowerWorld) (id : Id) (iface : String) : Bool :=
  (w.get id).any (fun obj => obj.iface == iface)

inductive Op where
  | getControl (newId output : Id) (authorized : Bool)
  | setMode (wireMode : Nat) (supported : Bool) (changed : Bool := false)
  deriving Repr

def xml (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/wlr-output-power-management-unstable-v1.xml", iface, element, quote⟩

def modeNotice (id : Id) (mode : Option Mode) : Event :=
  {messages := [⟨id, controlIface, "mode", mode.toList.map (fun m => (0, Lean.toJson m.value))⟩],
   description := "output power mode"}

def failedNotice (id : Id) : Event :=
  {messages := [⟨id, controlIface, "failed", []⟩], description := "output power control failed"}

structure Acquisition where
  world : PowerWorld
  id : Id
  output : Id
  authorized : Bool

def create (c : Acquisition) (status : Status) : PowerWorld :=
  putControl (c.world.put c.id (.foreign controlIface)) c.id (some ⟨c.output, status, none, none⟩)

def grantControl : Clause Acquisition (Decision Data) where
  id := "zwlr_output_power_manager_v1.get_output_power.authorized"
  xml := xml managerIface "request/get_output_power"
    "Create an output power management mode control that can be used to adjust the power management mode for a given output."
  phase := .state
  guard := Guard.ofBool fun c => c.authorized && !c.world.outputRemoved c.output
  effect c := .accept (create c .active) [modeNotice c.id none]

def denyControl : Clause Acquisition (Decision Data) where
  id := "zwlr_output_power_manager_v1.get_output_power.unavailable"
  xml := xml controlIface "event/failed"
    "This event indicates that the output power management mode control is no longer valid."
  phase := .state
  guard := Guard.ofBool fun c => !c.authorized || c.world.outputRemoved c.output
  effect c := .accept (create c .denied) [failedNotice c.id]

def retireManager : Clause (PowerWorld × Id) (Decision Data) where
  id := "zwlr_output_power_manager_v1.destroy.keeps_controls"
  xml := xml managerIface "request/destroy"
    "All objects created by the manager will still remain valid, until their appropriate destroy request has been called."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => liveAs w id managerIface
  effect := fun (w, id) => .accept (w.kill id)

def retireControl : Clause (PowerWorld × Id) (Decision Data) where
  id := "zwlr_output_power_v1.destroy.control"
  xml := xml controlIface "request/destroy" "Destroys the output power management mode control object."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => liveAs w id controlIface
  effect := fun (w, id) => .accept (putControl (w.kill id) id none)

structure Setting where
  world : PowerWorld
  id : Id
  control : Control
  raw : Nat
  supported : Bool
  changed : Bool

def invalidMode : Clause Setting (Decision Data) where
  id := "zwlr_output_power_v1.set_mode.invalid_mode"
  xml := xml controlIface "enum/error/entry/invalid_mode" "nonexistent power save mode"
  phase := .arguments
  guard := Guard.ofDecidable fun c => modeOf c.raw = none ∧
    (c.control.status = .active ∨ c.supported = true)
  effect c := err c.id controlIface zwlr_output_power_v1.Enum_error.invalid_mode.value

def applyMode : Clause Setting (Decision Data) where
  id := "zwlr_output_power_v1.set_mode.supported"
  xml := xml controlIface "request/set_mode" "The mode change is effective immediately."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.control.status = .active ∧
    (modeOf c.raw).isSome = true ∧ c.supported = true ∧ c.world.outputRemoved c.control.output = false
  effect c :=
    let mode := modeOf c.raw
    let notices := if c.changed then [modeNotice c.id mode] else []
    .accept (putControl c.world c.id (some {c.control with commanded := mode})) notices

def unsupportedMode : Clause Setting (Decision Data) where
  id := "zwlr_output_power_v1.set_mode.unsupported"
  xml := xml controlIface "request/set_mode" "If the output does not support the given mode a failed event is sent."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.control.status = .active ∧
    (modeOf c.raw).isSome = true ∧ c.supported = false ∧ c.world.outputRemoved c.control.output = false
  effect c :=
    .accept (putControl c.world c.id (some {c.control with status := .failing})) [failedNotice c.id]

def disappearedMode : Clause Setting (Decision Data) where
  id := "zwlr_output_power_v1.set_mode.output_disappeared"
  xml := xml controlIface "event/failed" "The output disappeared"
  phase := .effect
  guard := Guard.ofDecidable fun c => c.control.status = .active ∧
    (modeOf c.raw).isSome = true ∧ c.world.outputRemoved c.control.output = true
  effect := unsupportedMode.effect

def ignoreInvalidated : Clause Setting (Decision Data) where
  id := "zwlr_output_power_v1.set_mode.invalidated"
  xml := xml controlIface "event/failed" "Upon receiving this event, the client should destroy this object."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.control.status ≠ .active ∧
    ((modeOf c.raw).isSome = true ∨ c.supported = false)
  effect c := .accept c.world

def setClauses := [applyMode, unsupportedMode, disappearedMode, ignoreInvalidated]

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  if obj.iface == managerIface then
    match action with
    | .protocol (.getControl child output authorized) =>
      if !(w.fresh child && liveAs w output "wl_output") then return some badObject
      let c : Acquisition := ⟨w, child, output, authorized⟩
      if grantControl.test c then return some (Decision.ofClause grantControl c)
      return some (Decision.ofClause denyControl c)
    | .core .destroy => return some (Decision.ofClause retireManager (w, id))
    | _ => return none
  else if obj.iface == controlIface then
    match action with
    | .protocol (.setMode raw supported changed) =>
      let some control := w.data.controls id | return some badObject
      let c : Setting := ⟨w, id, control, raw, supported, changed⟩
      if invalidMode.test c then return some (Decision.ofClause invalidMode c)
      match Clause.active setClauses .effect [] c with
      | [clause] => return some (Decision.ofClause clause c)
      | _ => return some (.gap {name := "outputPower.unspecifiedSetMode"})
    | .core .destroy => return some (Decision.ofClause retireControl (w, id))
    | _ => return none
  else return none

inductive Signal where
  | mode (value : Mode)
  | failed
  deriving Repr, DecidableEq

def Signal.isMode : Signal → Bool
  | .mode _ => true
  | .failed => false

structure Notice where
  world : PowerWorld
  id : Id
  control : Control
  signal : Signal

def initialMode : Clause Notice PowerWorld where
  id := "zwlr_output_power_v1.mode.initial"
  xml := xml controlIface "event/mode"
    "This event is also sent immediately when the object is created so the client is informed about the current power management mode."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.signal.isMode = true ∧
    (c.control.status = .active ∨ c.control.status = .failing) ∧ c.control.reported = none
  effect c := match c.signal with
    | .mode value => putControl c.world c.id (some {c.control with reported := some value})
    | .failed => c.world

def updatedMode : Clause Notice PowerWorld where
  id := "zwlr_output_power_v1.mode.update"
  xml := xml controlIface "event/mode" "The mode event is sent after an output changed its power management mode."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.signal.isMode = true ∧
    (c.control.status = .active ∨ c.control.status = .failing) ∧ c.control.reported ≠ none
  effect := initialMode.effect

def failed : Clause Notice PowerWorld where
  id := "zwlr_output_power_v1.failed.invalidates"
  xml := xml controlIface "event/failed"
    "This event indicates that the output power management mode control is no longer valid."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.signal = .failed ∧ c.control.status ≠ .failed
  effect c := putControl c.world c.id (some {c.control with status := .failed})

def noticeClauses := [initialMode, updatedMode, failed]

def observe (w : PowerWorld) (id : Id) (signal : Signal) : Except String (PowerWorld × String) := do
  if !liveAs w id controlIface then throw "outputPower.unprovenControl"
  let some control := w.data.controls id | throw "outputPower.unprovenControl"
  let c : Notice := ⟨w, id, control, signal⟩
  match Clause.active noticeClauses .effect [] c with
  | [clause] => return (clause.effect c, clause.id)
  | _ => throw "outputPower.noticeAfterFailure"

end Wayland.OutputPower
