import Wayland.Core
import Wayland.Wire.OutputManagement

namespace Wayland.OutputManagement

open Wire

def managerIface := "zwlr_output_manager_v1"
def headIface := "zwlr_output_head_v1"
def modeIface := "zwlr_output_mode_v1"
def configurationIface := "zwlr_output_configuration_v1"
def configHeadIface := "zwlr_output_configuration_head_v1"
def interfaces := [managerIface, headIface, modeIface, configurationIface, configHeadIface]

def xml (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/wlr-output-management-unstable-v1.xml", iface, element, quote⟩

def store (id : Id) (value : α) (entries : List (Id × α)) : List (Id × α) :=
  (id, value) :: entries.filter (·.1 != id)

structure Head where
  manager : Id
  version : Nat
  present : Bool := true
  properties : List (String × List Lean.Json) := []

structure Mode where
  head : Id
  version : Nat
  present : Bool := true
  properties : List (String × List Lean.Json) := []

structure Epoch where
  serial : Serial
  heads : List (Id × Head)
  modes : List (Id × Mode)
  releasedHeads : List Id

structure Manager where
  version : Nat
  stopping : Bool := false
  epoch : Option Epoch := none

inductive Submission where
  | test | apply
  deriving Repr, BEq, DecidableEq

inductive Response where
  | succeeded | failed | cancelled
  deriving Repr, BEq, DecidableEq

def Response.name : Response → String
  | .succeeded => "succeeded"
  | .failed => "failed"
  | .cancelled => "cancelled"

structure Configuration where
  manager : Id
  version : Nat
  serial : Serial
  heads : List (Id × Option Id) := []
  submitted : Option (Submission × Response) := none
  replied : Bool := false
  deriving Repr

inductive Setting where
  | mode (mode : Id)
  | customMode (width height refresh : Int)
  | position (x y : Int)
  | transform (value : Int)
  | scale (value : Int)
  | adaptiveSync (value : Nat)
  deriving Repr

inductive Property where
  | mode | position | transform | scale | adaptiveSync
  deriving Repr, BEq, DecidableEq

def Setting.property : Setting → Property
  | .mode _ | .customMode .. => .mode
  | .position .. => .position
  | .transform _ => .transform
  | .scale _ => .scale
  | .adaptiveSync _ => .adaptiveSync

structure ConfigHead where
  parent : Id
  head : Id
  settings : List Setting := []
  deriving Repr

structure Data where
  managers : List (Id × Manager) := []
  heads : List (Id × Head) := []
  modes : List (Id × Mode) := []
  configurations : List (Id × Configuration) := []
  configHeads : List (Id × ConfigHead) := []

abbrev OWorld := World Data
abbrev OState := State Data
abbrev ODecision := Decision Data

inductive Op where
  | createConfiguration (newId : Id) (serial : Serial)
  | stop
  | enableHead (newId head : Id)
  | disableHead (head : Id)
  | submit (submission : Submission) (response : Response)
  | set (setting : Setting)
  deriving Repr

def putManager (w : OWorld) (id : Id) (manager : Manager) : OWorld :=
  w.withData {w.data with managers := store id manager w.data.managers}

def putConfig (w : OWorld) (id : Id) (config : Configuration) : OWorld :=
  w.withData {w.data with configurations := store id config w.data.configurations}

def putConfigHead (w : OWorld) (id : Id) (child : ConfigHead) : OWorld :=
  w.withData {w.data with configHeads := store id child w.data.configHeads}

def putHead (w : OWorld) (id : Id) (head : Head) : OWorld :=
  w.withData {w.data with heads := store id head w.data.heads}

def putMode (w : OWorld) (id : Id) (mode : Mode) : OWorld :=
  w.withData {w.data with modes := store id mode w.data.modes}

def gap (name : String) : ODecision := .gap {name := name}
def liveAs (w : OWorld) (id : Id) (iface : String) : Bool :=
  (w.get id).any (fun obj => obj.iface == iface)

def bindManager : Clause (OWorld × Id × Nat) ODecision where
  id := "zwlr_output_manager_v1.bind"
  xml := xml managerIface "description" "Immediately after the output manager is bound, all current heads are advertised."
  phase := .receiver
  guard := Guard.ofDecidable fun (_, _, v) => 0 < v ∧ v ≤ 4
  effect := fun (w, id, v) => .accept (putManager (w.put id (.foreign managerIface)) id ⟨v, false, none⟩)

def createConfiguration : Clause (OWorld × Id × Manager × Id × Serial) ODecision where
  id := "zwlr_output_manager_v1.create_configuration"
  xml := xml managerIface "request/create_configuration" "Create a new output configuration object."
  phase := .effect
  guard := Guard.ofBool fun (w, _, manager, id, _) => !manager.stopping && w.fresh id
  effect := fun (w, manager, state, id, serial) =>
    .accept (putConfig (w.put id (.foreign configurationIface)) id ⟨manager, state.version, serial, [], none, false⟩)

def stopManager : Clause (OWorld × Id × Manager) ODecision where
  id := "zwlr_output_manager_v1.stop"
  xml := xml managerIface "request/stop" "The client must not send any more requests after this one."
  phase := .state
  guard := Guard.ofBool fun (_, _, manager) => !manager.stopping
  effect := fun (w, id, manager) => .accept (putManager w id {manager with stopping := true})

def stoppedManager : Clause Manager ODecision where
  id := "zwlr_output_manager_v1.after_stop"
  xml := stopManager.xml
  phase := .receiver
  guard := Guard.ofBool (·.stopping)
  effect := fun _ => .gap {name := "outputManagement.requestAfterStop", requiresError := true}

structure ConfigureHead where
  world : OWorld
  config : Id
  state : Configuration
  head : Id
  child : Option Id

def configuredHead : Clause ConfigureHead ODecision where
  id := "zwlr_output_configuration_v1.configure_head.already_configured_head"
  xml := xml configurationIface "description" "It is a protocol error to send two enable_head or disable_head requests with the same head."
  phase := .state
  guard := Guard.ofBool fun c => (c.state.heads.lookup c.head).isSome
  effect c := err c.config configurationIface zwlr_output_configuration_v1.Enum_error.already_configured_head.value

def setHead (c : ConfigureHead) : OWorld :=
  let w := putConfig c.world c.config {c.state with heads := (c.head, c.child) :: c.state.heads}
  c.child.elim w (fun id =>
    putConfigHead (w.put id (.foreign configHeadIface)) id ⟨c.config, c.head, []⟩)

def enableHead : Clause ConfigureHead ODecision where
  id := "zwlr_output_configuration_v1.enable_head"
  xml := xml configurationIface "request/enable_head" "This request creates a head configuration object that can be used to change the head's properties."
  phase := .effect
  guard := Guard.ofBool fun c => c.child.isSome && (c.state.heads.lookup c.head).isNone
  effect c := .accept (setHead c)

def disableHead : Clause ConfigureHead ODecision where
  id := "zwlr_output_configuration_v1.disable_head"
  xml := xml configurationIface "request/disable_head" "Disable a head."
  phase := .effect
  guard := Guard.ofBool fun c => c.child.isNone && (c.state.heads.lookup c.head).isNone
  effect c := .accept (setHead c)

def usedConfig : Clause (Id × Configuration) ODecision where
  id := "zwlr_output_configuration_v1.already_used"
  xml := xml configurationIface "request/apply" "Sending a request that isn't the destructor is a protocol error."
  phase := .receiver
  guard := Guard.ofBool fun (_, c) => c.submitted.isSome
  effect c := err c.1 configurationIface zwlr_output_configuration_v1.Enum_error.already_used.value

structure Submit where
  world : OWorld
  id : Id
  config : Configuration
  method : Submission
  response : Response
  epoch : Option Epoch

def currentEpoch (w : OWorld) (configuration : Configuration) : Option Epoch :=
  (w.data.managers.lookup configuration.manager).bind (·.epoch)

def complete (s : Submit) : Bool :=
  s.epoch.any fun epoch => epoch.heads.all fun (id, _) => (s.config.heads.lookup id).isSome

def omitsObservedHead (s : Submit) : Bool :=
  s.epoch.any fun epoch => epoch.heads.any fun (id, _) =>
    !epoch.releasedHeads.contains id && (s.config.heads.lookup id).isNone

def current (s : Submit) : Bool := s.epoch.any (·.serial == s.config.serial)

def missingHead : Clause Submit ODecision where
  id := "zwlr_output_configuration_v1.submit.unconfigured_head"
  xml := xml configurationIface "description" "It is a protocol error to omit a head in a configuration."
  phase := .state
  guard := Guard.ofBool fun s => current s && omitsObservedHead s && s.response != .cancelled
  effect s := err s.id configurationIface zwlr_output_configuration_v1.Enum_error.unconfigured_head.value

def responseEvent (id : Id) (response : Response) : Event :=
  ⟨[⟨id, configurationIface, response.name, []⟩], none, "output configuration result"⟩

def consume (s : Submit) : ODecision :=
  let next := putConfig s.world s.id {s.config with submitted := some (s.method, s.response)}
  .accept next [responseEvent s.id s.response]

def applyConfig : Clause Submit ODecision where
  id := "zwlr_output_configuration_v1.apply"
  xml := xml configurationIface "request/apply" "After this request has been sent, the compositor must respond with an succeeded, failed or cancelled event."
  phase := .effect
  guard := Guard.ofBool fun s => s.method == .apply && current s && complete s && s.response != .cancelled
  effect := consume

def testConfig : Clause Submit ODecision where
  id := "zwlr_output_configuration_v1.test"
  xml := xml configurationIface "request/test" "The configuration won't be applied, but will only be validated."
  phase := .effect
  guard := Guard.ofBool fun s => s.method == .test && current s && complete s && s.response != .cancelled
  effect := consume

def cancelConfig : Clause Submit ODecision where
  id := "zwlr_output_configuration_v1.submit.cancelled"
  xml := xml configurationIface "event/cancelled"
    "Sent if the compositor cancels the configuration because the state of an output changed and the client has outdated information (e.g. after an output has been hotplugged)."
  phase := .effect
  guard := Guard.ofBool fun s => s.response == .cancelled
  effect := consume

def destroyConfig : Clause (OWorld × Id) ODecision where
  id := "zwlr_output_configuration_v1.destroy"
  xml := xml configurationIface "request/destroy" "This request also destroys wlr_output_configuration_head objects created via this object."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) =>
    let w := w.data.configHeads.foldl (fun world (child, configHead) =>
      if configHead.parent == id then world.kill child else world) (w.kill id)
    .accept (w.withData {w.data with
      configurations := w.data.configurations.filter (·.1 != id)
      configHeads := w.data.configHeads.filter (·.2.parent != id)})

structure SetProperty where
  world : OWorld
  id : Id
  child : ConfigHead
  setting : Setting

def duplicateProperty : Clause SetProperty Fault where
  id := "zwlr_output_configuration_head_v1.set.already_set"
  xml := xml configHeadIface "description" "It is a protocol error to set the same property twice."
  phase := .state
  guard := Guard.ofBool fun c => c.child.settings.any (fun set => set.property == c.setting.property)
  effect c := ⟨c.id, configHeadIface, zwlr_output_configuration_head_v1.Enum_error.already_set.value.toNat⟩

def modeFault : Clause SetProperty Fault where
  id := "zwlr_output_configuration_head_v1.set_mode.invalid_mode"
  xml := xml configHeadIface "enum/error/entry/invalid_mode" "mode doesn't belong to head"
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .mode mode => (c.world.data.modes.lookup mode).any (·.head != c.child.head)
    | _ => false
  effect c := ⟨c.id, configHeadIface, zwlr_output_configuration_head_v1.Enum_error.invalid_mode.value.toNat⟩

def customModeFault : Clause SetProperty Fault where
  id := "zwlr_output_configuration_head_v1.set_custom_mode.invalid_custom_mode"
  xml := xml configHeadIface "enum/error/entry/invalid_custom_mode" "mode is invalid"
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .customMode w h refresh => decide (w ≤ 0 ∨ h ≤ 0 ∨ refresh < 0)
    | _ => false
  effect c := ⟨c.id, configHeadIface, zwlr_output_configuration_head_v1.Enum_error.invalid_custom_mode.value.toNat⟩

def transformFault : Clause SetProperty Fault where
  id := "zwlr_output_configuration_head_v1.set_transform.invalid_transform"
  xml := xml configHeadIface "enum/error/entry/invalid_transform" "transform value outside enum"
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .transform t => decide (t < 0 ∨ 7 < t)
    | _ => false
  effect c := ⟨c.id, configHeadIface, zwlr_output_configuration_head_v1.Enum_error.invalid_transform.value.toNat⟩

def scaleFault : Clause SetProperty Fault where
  id := "zwlr_output_configuration_head_v1.set_scale.invalid_scale"
  xml := xml configHeadIface "enum/error/entry/invalid_scale" "scale negative or zero"
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .scale scale => decide (scale ≤ 0)
    | _ => false
  effect c := ⟨c.id, configHeadIface, zwlr_output_configuration_head_v1.Enum_error.invalid_scale.value.toNat⟩

def adaptiveSyncFault : Clause SetProperty Fault where
  id := "zwlr_output_configuration_head_v1.set_adaptive_sync.invalid_adaptive_sync_state"
  xml := xml configHeadIface "enum/error/entry/invalid_adaptive_sync_state" "invalid enum value used in the set_adaptive_sync request"
  phase := .state
  guard := Guard.ofBool fun c => match c.setting with
    | .adaptiveSync state => decide (1 < state)
    | _ => false
  effect c := ⟨c.id, configHeadIface, zwlr_output_configuration_head_v1.Enum_error.invalid_adaptive_sync_state.value.toNat⟩

def settingFaults := [duplicateProperty, modeFault, customModeFault, transformFault, scaleFault, adaptiveSyncFault]

def acceptedSetting (id element quote : String) (property : Property) : Clause SetProperty ODecision where
  id
  xml := xml configHeadIface element quote
  phase := .effect
  guard := Guard.ofBool fun c => c.setting.property == property && !duplicateProperty.test c
  effect c := .accept (putConfigHead c.world c.id {c.child with settings := c.setting :: c.child.settings})

def setMode := acceptedSetting (id := "zwlr_output_configuration_head_v1.set_mode") "request/set_mode" "This request sets the head's mode." .mode
def setCustomMode := acceptedSetting (id := "zwlr_output_configuration_head_v1.set_custom_mode") "request/set_custom_mode" "This request assigns a custom mode to the head." .mode
def setPosition := acceptedSetting (id := "zwlr_output_configuration_head_v1.set_position") "request/set_position" "This request sets the head's position in the global compositor space." .position
def setTransform := acceptedSetting (id := "zwlr_output_configuration_head_v1.set_transform") "request/set_transform" "This request sets the head's transform." .transform
def setScale := acceptedSetting (id := "zwlr_output_configuration_head_v1.set_scale") "request/set_scale" "This request sets the head's scale." .scale
def setAdaptiveSync := acceptedSetting (id := "zwlr_output_configuration_head_v1.set_adaptive_sync") "request/set_adaptive_sync" "This request enables/disables adaptive sync." .adaptiveSync

def acceptedSetter : Setting → Clause SetProperty ODecision
  | .mode _ => setMode
  | .customMode .. => setCustomMode
  | .position .. => setPosition
  | .transform _ => setTransform
  | .scale _ => setScale
  | .adaptiveSync _ => setAdaptiveSync

def releaseHead : Clause (OWorld × Id × Head) ODecision where
  id := "zwlr_output_head_v1.release"
  xml := xml headIface "request/release" "This request indicates that the client will no longer use this head object."
  phase := .effect
  guard := Guard.ofDecidable fun (_, _, h) => 3 ≤ h.version
  effect := fun (w, id, _) => .accept (w.kill id)

def releaseMode : Clause (OWorld × Id × Mode) ODecision where
  id := "zwlr_output_mode_v1.release"
  xml := xml modeIface "request/release" "This request indicates that the client will no longer use this mode object."
  phase := .effect
  guard := Guard.ofDecidable fun (_, _, m) => 3 ≤ m.version
  effect := fun (w, id, _) => .accept (w.kill id)

private def configureHead (w : OWorld) (id : Id) (config : Configuration)
    (head : Id) (child : Option Id) : ODecision := Id.run do
  let some state := w.data.heads.lookup head | return badObject
  if !liveAs w head headIface || child.any (!w.fresh ·) then return badObject
  if !state.present || state.manager != config.manager then return gap "outputManagement.headOutsideManager"
  let context : ConfigureHead := ⟨w, id, config, head, child⟩
  if configuredHead.test context then return Decision.ofClause configuredHead context
  let clause := if child.isSome then enableHead else disableHead
  return Decision.ofClause clause context

private def setProperty (w : OWorld) (id : Id) (setting : Setting) : ODecision := Id.run do
  let some child := w.data.configHeads.lookup id | return badObject
  let some parent := w.data.configurations.lookup child.parent | return badObject
  if parent.submitted.isSome then return gap "outputManagement.childAfterSubmit"
  if let .adaptiveSync _ := setting then
    if parent.version < 4 then return badMethod
  if let .mode mode := setting then
    if !liveAs w mode modeIface then return badObject
    if !(w.data.modes.lookup mode).any (·.present) then return gap "outputManagement.finishedMode"
  let context : SetProperty := ⟨w, id, child, setting⟩
  if let some decision := resolveClauseFaults "outputManagement.setterErrorOrder" settingFaults .state context then
    return decision
  return Decision.ofClause (acceptedSetter setting) context

def rules : Rules Data Op := fun state id obj action => Id.run do
  let w := state.world
  match obj.iface, action with
  | "zwlr_output_manager_v1", .core (.bind _ version) =>
    let context := (w, id, version)
    return some (if bindManager.test context then Decision.ofClause bindManager context else badObject)
  | "zwlr_output_manager_v1", .protocol op =>
    let some manager := w.data.managers.lookup id | return some badObject
    if stoppedManager.test manager then return some (Decision.ofClause stoppedManager manager)
    match op with
    | .createConfiguration fresh serial =>
      let context := (w, id, manager, fresh, serial)
      return some (if createConfiguration.test context then Decision.ofClause createConfiguration context else badObject)
    | .stop => return some (Decision.ofClause stopManager (w, id, manager))
    | _ => return none
  | "zwlr_output_configuration_v1", .core .destroy =>
    return some (Decision.ofClause destroyConfig (w, id))
  | "zwlr_output_configuration_v1", .protocol op =>
    let some config := w.data.configurations.lookup id | return some badObject
    if usedConfig.test (id, config) then return some (Decision.ofClause usedConfig (id, config))
    match op with
    | .enableHead child head => return some (configureHead w id config head (some child))
    | .disableHead head => return some (configureHead w id config head none)
    | .submit method response =>
      let context : Submit := ⟨w, id, config, method, response, currentEpoch w config⟩
      if missingHead.test context then return some (Decision.ofClause missingHead context)
      if response != .cancelled && current context && !complete context then
        return some (gap "outputManagement.releasedHeadPresence")
      let clause := if response == .cancelled then cancelConfig else if method == .test then testConfig else applyConfig
      return some (if clause.test context then Decision.ofClause clause context else gap "outputManagement.unobservedEpoch")
    | _ => return none
  | "zwlr_output_configuration_head_v1", .protocol (.set setting) =>
    return some (setProperty w id setting)
  | "zwlr_output_head_v1", .core .destroy =>
    let some head := w.data.heads.lookup id | return some badObject
    let context := (w, id, head)
    return some (if releaseHead.test context then Decision.ofClause releaseHead context else badMethod)
  | "zwlr_output_mode_v1", .core .destroy =>
    let some mode := w.data.modes.lookup id | return some badObject
    let context := (w, id, mode)
    return some (if releaseMode.test context then Decision.ofClause releaseMode context else badMethod)
  | _, _ => return none

def snapshot (w : OWorld) (manager : Id) (serial : Serial) : Epoch :=
  let heads := w.data.heads.filter fun (_, h) => h.manager == manager && h.present
  let modes := w.data.modes.filter fun (_, m) => m.present && (heads.lookup m.head).isSome
  -- After proxy release, a disappearance can go unobserved at this binding.
  let releasedHeads := (heads.map Prod.fst).filter fun id => (w.get id).isNone
  ⟨serial, heads, modes, releasedHeads⟩

def announceHead : Clause (OWorld × Id × Id × Manager) OWorld where
  id := "zwlr_output_manager_v1.head"
  xml := xml managerIface "event/head" "This event introduces a new head."
  phase := .state
  guard := Guard.ofBool fun (w, _, id, _) => w.fresh id
  effect := fun (w, manager, id, state) =>
    putHead (w.put id (.foreign headIface)) id ⟨manager, state.version, true, []⟩

def announceMode : Clause (OWorld × Id × Id × Head) OWorld where
  id := "zwlr_output_head_v1.mode"
  xml := xml headIface "event/mode" "This event introduces a mode for this head."
  phase := .state
  guard := Guard.ofBool fun (w, _, id, head) => head.present && w.fresh id
  effect := fun (w, head, id, state) =>
    putMode (w.put id (.foreign modeIface)) id ⟨head, min state.version 3, true, []⟩

def publishEpoch : Clause (OWorld × Id × Manager × Serial) OWorld where
  id := "zwlr_output_manager_v1.done.publish"
  xml := xml managerIface "event/done" "This allows changes to the output configuration to be seen as atomic, even if they happen via multiple events."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id, manager, serial) => putManager w id {manager with epoch := some (snapshot w id serial)}

def stageHead : Clause (OWorld × Id × Head × String × List Lean.Json) OWorld where
  id := "zwlr_output_head_v1.property.stage"
  xml := xml headIface "description" "Properties sent via this interface are applied atomically via the wlr_output_manager.done event."
  phase := .state
  guard := Guard.ofBool fun (_, _, h, _, _) => h.present
  effect := fun (w, id, h, property, args) =>
    putHead w id {h with properties := (property, args) :: h.properties.filter (·.1 != property)}

def stageMode : Clause (OWorld × Id × Mode × String × List Lean.Json) OWorld where
  id := "zwlr_output_mode_v1.property.stage"
  xml := xml modeIface "description" "Properties sent via this interface are applied atomically via the wlr_output_manager.done event."
  phase := .state
  guard := Guard.ofBool fun (_, _, m, _, _) => m.present
  effect := fun (w, id, m, property, args) =>
    putMode w id {m with properties := (property, args) :: m.properties.filter (·.1 != property)}

def finishHead : Clause (OWorld × Id × Head) OWorld where
  id := "zwlr_output_head_v1.finished.inert"
  xml := xml headIface "event/finished" "The head object becomes inert."
  phase := .state
  guard := Guard.ofBool fun (_, _, h) => h.present
  effect := fun (w, id, h) => putHead w id {h with present := false}

def finishMode : Clause (OWorld × Id × Mode) OWorld where
  id := "zwlr_output_mode_v1.finished.inert"
  xml := xml modeIface "event/finished" "The mode object becomes inert."
  phase := .state
  guard := Guard.ofBool fun (_, _, m) => m.present
  effect := fun (w, id, m) => putMode w id {m with present := false}

def finishManager : Clause (OWorld × Id) OWorld where
  id := "zwlr_output_manager_v1.finished.retire"
  xml := xml managerIface "event/finished" "The compositor will destroy the object immediately after sending this event, so it will become invalid and the client should release any resources associated with it."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => w.kill id

structure Reply where
  world : OWorld
  id : Id
  config : Configuration
  response : Response

def responseMatches (r : Reply) : Bool :=
  !r.config.replied && r.config.submitted.any (·.2 == r.response)

def replyClause (id element quote : String) (response : Response) : Clause Reply OWorld where
  id
  xml := xml configurationIface element quote
  phase := .state
  guard := Guard.ofBool fun r => r.response == response && responseMatches r
  effect r := putConfig r.world r.id {r.config with replied := true}

def replySucceeded := replyClause (id := "zwlr_output_configuration_v1.succeeded") "event/succeeded"
  "Sent after the compositor has successfully applied the changes or tested them." .succeeded

def replyFailed := replyClause (id := "zwlr_output_configuration_v1.failed") "event/failed"
  "Sent if the compositor rejects the changes or failed to apply them." .failed

def replyCancelled := replyClause (id := "zwlr_output_configuration_v1.cancelled") "event/cancelled"
  "The client can create a new configuration with a newer serial and try again." .cancelled

def responseClause : Response → Clause Reply OWorld
  | .succeeded => replySucceeded
  | .failed => replyFailed
  | .cancelled => replyCancelled

inductive Seen where
  | head (manager newId : Id)
  | mode (head newId : Id)
  | done (manager : Id) (serial : Serial)
  | managerFinished (id : Id)
  | headFinished (id : Id)
  | modeFinished (id : Id)
  | headProperty (id : Id) (name : String) (args : List Lean.Json) (mode : Option Id := none)
  | modeProperty (id : Id) (name : String) (args : List Lean.Json)
  | response (id : Id) (response : Response)

def Seen.receiver : Seen → Id × String
  | .head id _ | .done id _ | .managerFinished id => (id, managerIface)
  | .mode id _ | .headFinished id | .headProperty id .. => (id, headIface)
  | .modeFinished id | .modeProperty id .. => (id, modeIface)
  | .response id _ => (id, configurationIface)

private def useClause (clause : Clause α OWorld) (context : α) : Except String (OWorld × List String) :=
  if clause.test context then .ok (clause.effect context, [clause.id])
  else .error clause.id

def observe (w : OWorld) (event : Seen) : Except String (OWorld × List String) := do
  let (id, iface) := event.receiver
  if !liveAs w id iface then throw "outputManagement.eventReceiver"
  match event with
  | .head manager child =>
    let some state := w.data.managers.lookup manager | throw "outputManagement.managerEvidence"
    useClause announceHead (w, manager, child, state)
  | .mode head child =>
    let some state := w.data.heads.lookup head | throw "outputManagement.headEvidence"
    useClause announceMode (w, head, child, state)
  | .done manager serial =>
    let some state := w.data.managers.lookup manager | throw "outputManagement.managerEvidence"
    useClause publishEpoch (w, manager, state, serial)
  | .managerFinished id => useClause finishManager (w, id)
  | .headFinished id =>
    let some state := w.data.heads.lookup id | throw "outputManagement.headEvidence"
    useClause finishHead (w, id, state)
  | .modeFinished id =>
    let some state := w.data.modes.lookup id | throw "outputManagement.modeEvidence"
    useClause finishMode (w, id, state)
  | .headProperty id name args currentMode =>
    let some head := w.data.heads.lookup id | throw "outputManagement.headEvidence"
    let version := if name == "adaptive_sync" then 4
      else if ["make", "model", "serial_number"].contains name then 2 else 1
    if head.version < version then throw "outputManagement.headEventVersion"
    if ["name", "description", "physical_size", "make", "model", "serial_number"].contains name &&
        head.properties.any (·.1 == name) then throw "outputManagement.repeatedImmutableProperty"
    if let some modeId := currentMode then
      let some mode := w.data.modes.lookup modeId | throw "outputManagement.currentModeEvidence"
      if mode.head != id then throw "outputManagement.currentModeOwnership"
    useClause stageHead (w, id, head, name, args)
  | .modeProperty id name args =>
    let some mode := w.data.modes.lookup id | throw "outputManagement.modeEvidence"
    useClause stageMode (w, id, mode, name, args)
  | .response id response =>
    let some config := w.data.configurations.lookup id | throw "outputManagement.configEvidence"
    useClause (responseClause response) ⟨w, id, config, response⟩

end Wayland.OutputManagement
