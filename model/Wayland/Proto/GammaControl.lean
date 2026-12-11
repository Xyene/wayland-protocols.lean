import Wayland.Core
import Wayland.Wire.GammaControl

namespace Wayland.GammaControl

def managerIface := "zwlr_gamma_control_manager_v1"
def controlIface := "zwlr_gamma_control_v1"
def interfaces := [managerIface, controlIface]

inductive Status where
  | granted | declined | revoked | failed
  deriving Repr, DecidableEq

structure Control where
  output : Id
  status : Status
  size : Option Nat := none
  deriving Repr, DecidableEq

inductive Table where
  | submitted (control : Id)
  | restored (control : Id)
  | unspecified
  deriving Repr, DecidableEq

structure Data where
  controls : Id → Option Control := fun _ => none
  owners : Id → Option Id := fun _ => none
  tables : Id → Table := fun _ => .unspecified

abbrev GammaWorld := World Data
abbrev GammaState := State Data

/-- Retain one key across observed aliases of an active registry global.
Re-advertisement begins a new group because removal marks all older bindings.
An unknown registry association can only establish equality of the same proxy. -/
def outputIdentity (w : GammaWorld) (output : Id) : Id :=
  match w.outputGlobals.lookup output with
  | none => output
  | some global =>
    let alias := w.outputGlobals.reverse.find? fun entry =>
      entry.2 == global && !w.outputRemoved entry.1
    (alias.map Prod.fst).getD output

inductive SetOutcome where
  | submit | invalid | fail
  deriving Repr, DecidableEq

inductive Op where
  | getControl (newId output : Id) (grant : Bool)
  | setGamma (outcome : SetOutcome) (elements : Option Nat)

def Data.putControl (d : Data) (id : Id) (value : Option Control) : Data :=
  {d with controls := fun key => if key = id then value else d.controls key}

def Data.setOwner (d : Data) (output : Id) (value : Option Id) : Data :=
  {d with owners := fun key => if key = output then value else d.owners key}

def Data.setTable (d : Data) (output : Id) (value : Table) : Data :=
  {d with tables := fun key => if key = output then value else d.tables key}

def Data.relinquish (d : Data) (id output : Id) : Data :=
  if d.owners output = some id then d.setOwner output none else d

def grantAvailable (w : GammaWorld) (output : Id) : Bool :=
  !w.outputRemoved output && (w.data.owners (outputIdentity w output)).isNone

private def xml (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/wlr-gamma-control-unstable-v1.xml", iface, element, quote⟩

private def notice (id : Id) (name : String) : Event :=
  {messages := [⟨id, controlIface, name, []⟩]}

structure Create where
  world : GammaWorld
  id : Id
  output : Id
  grant : Bool

def createControl (c : Create) (status : Status) : GammaWorld :=
  let key := outputIdentity c.world c.output
  let data := c.world.data.putControl c.id (some ⟨key, status, none⟩)
  let data := if status = .granted then data.setOwner key (some c.id) else data
  (c.world.put c.id (.foreign controlIface)).withData data

def acquire : Clause Create (Decision Data) where
  id := "zwlr_gamma_control_manager_v1.get_gamma_control.acquire"
  xml := xml controlIface "description"
    "There can only be at most one gamma control object per output, which has exclusive access to this particular output."
  phase := .state
  guard := Guard.ofBool fun c => c.grant && grantAvailable c.world c.output
  effect c := .accept (createControl c .granted) [notice c.id "gamma_size"]

def decline : Clause Create (Decision Data) where
  id := "zwlr_gamma_control_manager_v1.get_gamma_control.decline"
  xml := xml controlIface "event/failed"
    "Another client already has exclusive gamma control for this output"
  phase := .state
  guard := Guard.ofBool fun c => !c.grant
  effect c := .accept (createControl c .declined) [notice c.id "failed"]

structure Use where
  world : GammaWorld
  id : Id
  control : Control
  outcome : SetOutcome
  elements : Option Nat

def Use.canSet (c : Use) : Prop :=
  c.control.status = .granted ∧ c.world.data.owners c.control.output = some c.id

instance (c : Use) : Decidable c.canSet :=
  inferInstanceAs (Decidable (_ ∧ _))

def Use.lengthMatches (c : Use) : Option Bool := do
  let rampSize ← c.control.size
  let elements ← c.elements
  return elements == 3 * rampSize

def submit : Clause Use (Decision Data) where
  id := "zwlr_gamma_control_v1.set_gamma.submit"
  xml := xml controlIface "request/set_gamma"
    "The file descriptor data must have the same length as three times the gamma size."
  phase := .state
  guard := Guard.ofDecidable fun c => c.canSet ∧ c.outcome = .submit ∧ c.lengthMatches ≠ some false
  effect c := .accept (c.world.withData (c.world.data.setTable c.control.output (.submitted c.id)))

def invalidGamma : Clause Use (Decision Data) where
  id := "zwlr_gamma_control_v1.set_gamma.invalid_gamma"
  xml := xml controlIface "enum/error/entry/invalid_gamma" "invalid gamma tables"
  phase := .state
  guard := Guard.ofDecidable fun c => c.canSet ∧ c.outcome = .invalid
  effect c := err c.id controlIface Wire.zwlr_gamma_control_v1.Enum_error.invalid_gamma.value

def revoke (w : GammaWorld) (id : Id) (c : Control) (status : Status) : GammaWorld :=
  let d := (w.data.putControl id (some {c with status})).relinquish id c.output
  w.withData (if w.data.owners c.output = some id then d.setTable c.output .unspecified else d)

def settingFailed : Clause Use (Decision Data) where
  id := "zwlr_gamma_control_v1.set_gamma.failed"
  xml := xml controlIface "event/failed" "Setting the gamma tables failed"
  phase := .state
  guard := Guard.ofDecidable fun c => c.canSet ∧ c.outcome = .fail
  effect c := .accept (revoke c.world c.id c.control .revoked) [notice c.id "failed"]

def setAfterFailure : Clause Use (Decision Data) where
  id := "zwlr_gamma_control_v1.set_gamma.inactive"
  xml := xml controlIface "event/failed" "This event indicates that the gamma control is no longer valid."
  phase := .state
  guard := Guard.ofDecidable fun c => ¬ c.canSet
  effect _ := .gap {name := "gammaControl.setInactive"}

def settingClauses := [submit, invalidGamma, settingFailed, setAfterFailure]

def destroyManager : Clause (GammaWorld × Id) (Decision Data) where
  id := "zwlr_gamma_control_manager_v1.destroy.preserve_controls"
  xml := xml managerIface "request/destroy"
    "All objects created by the manager will still remain valid, until their appropriate destroy request has been called."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id) => .accept (w.kill id)

def retire (w : GammaWorld) (id : Id) (c : Control) (restore : Bool) : GammaWorld :=
  let d := (w.data.putControl id none).relinquish id c.output
  (w.kill id).withData (if restore then d.setTable c.output (.restored id) else d)

def restoreOnDestroy : Clause Use (Decision Data) where
  id := "zwlr_gamma_control_v1.destroy.restore"
  xml := xml controlIface "request/destroy" "If the object is still valid, this restores the original gamma tables."
  phase := .state
  guard := Guard.ofDecidable Use.canSet
  effect c := .accept (retire c.world c.id c.control true)

def destroyInactive : Clause Use (Decision Data) where
  id := "zwlr_gamma_control_v1.destroy.inactive"
  xml := xml controlIface "request/destroy" "Destroys the gamma control object."
  phase := .state
  guard := Guard.ofDecidable fun c => ¬ c.canSet
  effect c := .accept (retire c.world c.id c.control false)

private def selectClause (clauses : List (Clause context (Decision Data))) (c : context) :
    Decision Data :=
  match Clause.active clauses .state [] c with
  | [clause] => Decision.ofClause clause c
  | _ => .gap {name := "gammaControl.unresolvedClause"}

def rules : Rules Data Op := fun s id object action => do
  let w := s.world
  match object, action with
  | .foreign iface, .protocol (.getControl newId output grant) =>
    if iface != managerIface then none
    else if !w.fresh newId || !(w.get output).any (·.iface == "wl_output") then some badObject
    else some (selectClause [acquire, decline] ⟨w, newId, output, grant⟩)
  | .foreign iface, .protocol (.setGamma outcome elements) =>
    if iface != controlIface then none
    else
      let some c := w.data.controls id | some badObject
      some (selectClause settingClauses ⟨w, id, c, outcome, elements⟩)
  | .foreign iface, .core .destroy =>
    if iface == managerIface then some (Decision.ofClause destroyManager (w, id))
    else if iface == controlIface then
      let some c := w.data.controls id | some badObject
      some (selectClause [restoreOnDestroy, destroyInactive] ⟨w, id, c, .submit, none⟩)
    else none
  | _, _ => none

inductive Seen where
  | size (value : Nat) | failed
  deriving Repr, DecidableEq

structure Delivery where
  world : GammaWorld
  id : Id
  control : Control
  event : Seen

def gammaSize : Clause Delivery GammaWorld where
  id := "zwlr_gamma_control_v1.gamma_size.advertise"
  xml := xml controlIface "event/gamma_size" "This event is sent immediately when the gamma control object is created."
  phase := .effect
  guard := Guard.ofBool fun c =>
    match c.event with
    | .size _ => (c.control.status == .granted || c.control.status == .revoked) && c.control.size.isNone
    | .failed => false
  effect c :=
    match c.event with
    | .size value =>
      c.world.withData (c.world.data.putControl c.id (some {c.control with size := some value}))
    | .failed => c.world

def failed : Clause Delivery GammaWorld where
  id := "zwlr_gamma_control_v1.failed.release"
  xml := xml controlIface "event/failed" "This event indicates that the gamma control is no longer valid."
  phase := .effect
  guard := Guard.ofBool fun c =>
    match c.event with
    | .size _ => false
    | .failed =>
      c.control.status == .declined ||
        ((c.control.status == .granted || c.control.status == .revoked) && c.control.size.isSome)
  effect c := revoke c.world c.id c.control .failed

def observation (w : GammaWorld) (id : Id) (event : Seen) : Option (GammaWorld × List String) := do
  if !(w.get id).any (·.iface == controlIface) then none
  else
    let control ← w.data.controls id
    let context := ⟨w, id, control, event⟩
    match Clause.active [gammaSize, failed] .effect [] context with
    | [clause] => some (clause.effect context, [clause.id])
    | _ => none

end Wayland.GammaControl
