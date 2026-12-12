import Wayland.Core
import Wayland.Wire.XdgActivation

namespace Wayland.XdgActivation

def manager := "xdg_activation_v1"
def token := "xdg_activation_token_v1"

structure SerialClaim where
  value : Serial
  seat : Id
  observed : Bool
  deriving Repr, DecidableEq

structure Draft where
  serial : Option SerialClaim := none
  surface : Option Id := none
  appId : Option String := none
  deriving Repr, DecidableEq

inductive Stage where
  | editing
  | awaitingDone
  | done
  deriving Repr, DecidableEq, BEq

structure Token where
  draft : Draft := {}
  stage : Stage := .editing
  deriving Repr, DecidableEq

structure Issuance where
  -- No exact bytes may be available when the recorder clipped this string.
  handle : Option String
  draft : Draft
  deriving Repr

structure Data where
  tokens : Id → Option Token := fun _ => none
  issued : Id → Option Issuance := fun _ => none
  exactHandles : List String := []

abbrev AWorld := World Data
abbrev AState := State Data
abbrev ADecision := Decision Data

inductive Op where
  | getToken (newId : Id)
  | activate (handle : String) (surface : Id)
  | setSerial (value : Serial) (seat : Id)
  | setAppId (appId : String)
  | setSurface (surface : Id)
  | commit
  -- The already_used reading of a setter or commit sent after commit.
  | rejectLate (request : String)
  deriving Repr

def putToken (w : AWorld) (id : Id) (value : Option Token) : AWorld :=
  w.withData {w.data with tokens := fun k => if k = id then value else w.data.tokens k}

def retireToken (w : AWorld) (id : Id) : AWorld :=
  putToken (w.kill id) id none

def createToken (w : AWorld) (id : Id) : AWorld :=
  putToken (w.put id (.foreign token)) id (some {})

def observedSerial (s : AState) (seat : Id) (value : Serial) : Bool :=
  s.input.serials.any (fun event => event.seat == seat && event.serial == value)

private def anchor (interface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/xdg-activation/xdg-activation-v1.xml", interface, element, quote⟩

abbrev ObjectContext := AWorld × Id

def newToken : Clause ObjectContext ADecision where
  id := "xdg_activation_v1.get_activation_token.create"
  xml := anchor manager "request/get_activation_token"
    "Creates an xdg_activation_token_v1 object that will provide the initiating client with a unique token for this activation."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.fresh c.2)
  effect c := .accept (createToken c.1 c.2)

def managerDestroy : Clause ObjectContext ADecision where
  id := "xdg_activation_v1.destroy.retire_manager"
  xml := anchor manager "request/destroy"
    "The child objects created via this interface are unaffected and should be destroyed separately."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

structure Activation where
  world : AWorld
  handle : String
  surface : Id

def activateRequest : Clause Activation ADecision where
  id := "xdg_activation_v1.activate.compositor_choice"
  xml := anchor manager "request/activate"
    "The compositor may know who requested this by checking the activation token and might decide not to follow through with the activation if it's considered unwanted."
  phase := .effect
  guard := Guard.ofBool (fun c => (c.world.surface c.surface).isSome)
  -- All activation policies project to the same local token state.
  effect c := .accept c.world

structure TokenContext where
  world : AWorld
  id : Id
  value : Token

structure EditContext (α : Type) extends TokenContext where
  arg : α

def editable (c : TokenContext) : Bool := c.value.stage == .editing

def setSerial : Clause (EditContext SerialClaim) ADecision where
  id := "xdg_activation_token_v1.set_serial.configure"
  xml := anchor token "request/set_serial"
    "Provides information about the seat and serial event that requested the token."
  phase := .state
  guard := Guard.ofBool (fun c => editable c.toTokenContext)
  effect c := .accept (putToken c.world c.id (some {c.value with draft.serial := some c.arg}))

def setAppId : Clause (EditContext String) ADecision where
  id := "xdg_activation_token_v1.set_app_id.configure"
  xml := anchor token "request/set_app_id"
    "The requesting client can specify an app_id to associate the token being created with it."
  phase := .state
  guard := Guard.ofBool (fun c => editable c.toTokenContext)
  effect c := .accept (putToken c.world c.id (some {c.value with draft.appId := some c.arg}))

def setSurface : Clause (EditContext Id) ADecision where
  id := "xdg_activation_token_v1.set_surface.configure"
  xml := anchor token "request/set_surface" "This request sets the surface requesting the activation."
  phase := .state
  guard := Guard.ofBool (fun c => editable c.toTokenContext)
  effect c := .accept (putToken c.world c.id (some {c.value with draft.surface := some c.arg}))

def lateSetter (name : String) : Clause TokenContext ADecision where
  id := s!"xdg_activation_token_v1.{name}.after_commit"
  xml := anchor token s!"request/{name}" "Must be sent before commit."
  phase := .state
  guard := Guard.ofBool (fun c => !editable c)
  effect _ := .gap {name := s!"xdgActivation.{name}AfterCommit"}

def commitToken : Clause TokenContext ADecision where
  id := "xdg_activation_token_v1.commit.issue_request"
  xml := anchor token "description" "The compositor shall then issue a done event with the token."
  phase := .state
  guard := Guard.ofBool editable
  effect c :=
    .accept (putToken c.world c.id (some {c.value with stage := .awaitingDone}))
      [{messages := [⟨c.id, token, "done", []⟩], description := "activation token issuance"}]

def repeatCommit : Clause TokenContext ADecision where
  id := "xdg_activation_token_v1.commit.after_commit"
  xml := anchor token "enum/error/entry/already_used" "The token has already been used previously"
  phase := .state
  guard := Guard.ofBool (fun c => !editable c)
  effect _ := .gap {name := "xdgActivation.repeatCommit"}

def alreadyUsed : Clause TokenContext ADecision where
  id := "xdg_activation_token_v1.error.already_used"
  xml := anchor token "enum/error/entry/already_used" "The token has already been used previously"
  phase := .state
  guard := Guard.ofBool (fun c => !editable c)
  effect c := err c.id token Wire.xdg_activation_token_v1.Enum_error.already_used.value

def tokenDestroy : Clause ObjectContext ADecision where
  id := "xdg_activation_token_v1.destroy.retire_resource"
  xml := anchor token "request/destroy" "The received token stays valid."
  phase := .effect
  guard := Guard.ofBool (fun c => (c.1.data.tokens c.2).isSome)
  effect c := .accept (retireToken c.1 c.2)

-- The shared incarnation and interface checks run before these rules.
def rules : Rules Data Op := fun s id obj action =>
  let w := s.world
  if obj.iface == manager then
    match action with
    | .protocol (.getToken n) =>
      some (if newToken.test (w, n) then Decision.ofClause newToken (w, n) else badObject)
    | .protocol (.activate handle sid) =>
      let c := ⟨w, handle, sid⟩
      some (if activateRequest.test c then Decision.ofClause activateRequest c else badObject)
    | .core .destroy => some (Decision.ofClause managerDestroy (w, id))
    | _ => none
  else if obj.iface == token then do
    let t ← w.data.tokens id
    let c := ⟨w, id, t⟩
    match action with
    | .protocol (.setSerial serial seat) =>
      let some key := w.seatKey seat | return badObject
      if (lateSetter "set_serial").test c then return Decision.ofClause (lateSetter "set_serial") c
      return Decision.ofClause setSerial ⟨c, ⟨serial, key, observedSerial s key serial⟩⟩
    | .protocol (.setAppId name) =>
      if (lateSetter "set_app_id").test c then return Decision.ofClause (lateSetter "set_app_id") c
      return Decision.ofClause setAppId ⟨c, name⟩
    | .protocol (.setSurface surface) =>
      if (w.surface surface).isNone then return badObject
      if (lateSetter "set_surface").test c then return Decision.ofClause (lateSetter "set_surface") c
      return Decision.ofClause setSurface ⟨c, surface⟩
    | .protocol .commit =>
      return if commitToken.test c then Decision.ofClause commitToken c else Decision.ofClause repeatCommit c
    | .protocol (.rejectLate request) =>
      if !alreadyUsed.test c then return badMethod
      let late := if request == "commit" then repeatCommit.id else (lateSetter request).id
      return (Decision.ofClause alreadyUsed c).withClauses [late]
    | .core .destroy => return Decision.ofClause tokenDestroy (w, id)
    | _ => none
  else none

structure DoneContext extends TokenContext where
  handle : Option String

def receiveDone : Clause DoneContext AWorld where
  id := "xdg_activation_token_v1.done.issue"
  xml := anchor token "event/done"
    "The 'done' event contains the unique token of this activation request and notifies that the provider is done."
  phase := .state
  guard := Guard.ofBool (fun c => c.value.stage == .awaitingDone &&
    (c.world.data.issued c.id).isNone &&
    !(c.handle.any (fun name => c.world.data.exactHandles.contains name)))
  effect c :=
    let w := putToken c.world c.id (some {c.value with stage := .done})
    w.withData
      {w.data with
        issued := fun id => if id = c.id then some ⟨c.handle, c.value.draft⟩ else w.data.issued id
        exactHandles := c.handle.toList ++ w.data.exactHandles}

def doneContext (w : AWorld) (id : Id) (handle : Option String) : Option DoneContext :=
  (w.data.tokens id).map (fun value => ⟨⟨w, id, value⟩, handle⟩)

def observeDone (w : AWorld) (id : Id) (handle : Option String) : Option AWorld :=
  match doneContext w id handle with
  | some ctx => if receiveDone.test ctx then some (receiveDone.effect ctx) else none
  | none => none

end Wayland.XdgActivation
