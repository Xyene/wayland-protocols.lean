import Wayland.Core
import Wayland.Wire.SecurityContext

namespace Wayland.SecurityContext

def manager := "wp_security_context_manager_v1"
def contextInterface := "wp_security_context_v1"
def interfaces := [manager, contextInterface]

inductive Field where
  | sandboxEngine | appId | instanceId
  deriving Repr, DecidableEq

def Field.request : Field → String
  | .sandboxEngine => "set_sandbox_engine"
  | .appId => "set_app_id"
  | .instanceId => "set_instance_id"

structure Metadata where
  sandboxEngine : Option String := none
  appId : Option String := none
  instanceId : Option String := none
  deriving Repr

def Metadata.read (m : Metadata) : Field → Option String
  | .sandboxEngine => m.sandboxEngine
  | .appId => m.appId
  | .instanceId => m.instanceId

def Metadata.write (m : Metadata) (field : Field) (value : String) : Metadata :=
  match field with
  | .sandboxEngine => {m with sandboxEngine := some value}
  | .appId => {m with appId := some value}
  | .instanceId => {m with instanceId := some value}

structure Context where
  metadata : Metadata := {}
  committed : Bool := false
  deriving Repr

structure Registration where
  metadata : Metadata
  accepting : Bool := true
  deriving Repr

structure Data where
  contexts : List (Id × Context) := []
  registrations : List (Id × Registration) := []
  originSandboxed : Option Bool := none

abbrev ContextWorld := World Data
abbrev ContextState := State Data

inductive Op where
  | create (newId : Id) (sandboxed listenReady : Bool) (lastFault : Bool := false)
  | setMetadata (field : Field) (value : String) (lastFault : Bool := false)
  | commit
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/security-context/security-context-v1.xml", iface, element, quote⟩

def context (w : ContextWorld) (id : Id) : Option Context := w.data.contexts.lookup id
def registration (w : ContextWorld) (id : Id) : Option Registration := w.data.registrations.lookup id

def putContext (w : ContextWorld) (id : Id) (value : Context) : ContextWorld :=
  w.withData {w.data with contexts := (id, value) :: w.data.contexts.filter (·.1 != id)}

def retire (w : ContextWorld) (id : Id) : ContextWorld :=
  (w.kill id).withData {w.data with contexts := w.data.contexts.filter (·.1 != id)}

def bindManager : Clause (ContextWorld × Id × Nat) (Decision Data) where
  id := "wp_security_context_manager_v1.bind.manager"
  xml := anchor manager "description"
    "This interface allows a client to register a new Wayland connection to the compositor and attach a security context to it."
  phase := .receiver
  guard := Guard.ofDecidable fun (_, _, version) =>
    version = Wire.wp_security_context_manager_v1.version
  effect := fun (w, id, _) => .accept (w.put id (.foreign manager))

def destroyManager : Clause (ContextWorld × Id) (Decision Data) where
  id := "wp_security_context_manager_v1.destroy.keep_children"
  xml := anchor manager "request/destroy"
    "Destroy the manager. This doesn't destroy objects created with the manager."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept (w.kill id)

structure Creation where
  world : ContextWorld
  receiver : Id
  newId : Id
  sandboxed : Bool
  listenReady : Bool

def createContext : Clause Creation (Decision Data) where
  id := "wp_security_context_manager_v1.create_listener.create"
  xml := anchor manager "request/create_listener" "Creates a new security context with a socket listening FD."
  phase := .state
  guard := Guard.ofBool fun c => !c.sandboxed && c.listenReady
  effect c :=
    let w := c.world.withData {c.world.data with originSandboxed := some false}
    .accept (putContext (w.put c.newId (.foreign contextInterface)) c.newId {})

def invalidListen : Clause Creation Fault where
  id := "wp_security_context_manager_v1.create_listener.invalid_listen_fd"
  xml := anchor manager "request/create_listener"
    "listen_fd must be ready to accept new connections when this request is sent by the client."
  phase := .state
  guard := Guard.ofBool fun c => !c.listenReady
  effect c :=
    ⟨c.receiver, manager, Wire.wp_security_context_manager_v1.Enum_error.invalid_listen_fd.value.toNat⟩

def nestedContext : Clause Creation Fault where
  id := "wp_security_context_manager_v1.create_listener.nested"
  xml := anchor manager "description"
    "Compositors should forbid nesting multiple security contexts by not exposing wp_security_context_manager_v1 global to clients with a security context attached, or by sending the nested protocol error."
  phase := .state
  guard := Guard.ofBool (·.sandboxed)
  effect c := ⟨c.receiver, manager, Wire.wp_security_context_manager_v1.Enum_error.nested.value.toNat⟩

structure Receiver where
  world : ContextWorld
  id : Id
  current : Context

def alreadyUsed : Clause Receiver Fault where
  id := "wp_security_context_v1.request.already_used"
  xml := anchor contextInterface "request/commit"
    "It's a protocol error to send any request other than \"destroy\" after this request. In this case, the already_used error is sent."
  phase := .state
  guard := Guard.ofBool fun r => r.current.committed
  effect r := ⟨r.id, contextInterface, Wire.wp_security_context_v1.Enum_error.already_used.value.toNat⟩

def alreadySet (field : Field) : Clause Receiver Fault where
  id := match field with
    | .sandboxEngine => "wp_security_context_v1.set_sandbox_engine.already_set"
    | .appId => "wp_security_context_v1.set_app_id.already_set"
    | .instanceId => "wp_security_context_v1.set_instance_id.already_set"
  xml := anchor contextInterface s!"request/{field.request}"
    "It is a protocol error to call this request twice. The already_set error is sent in this case."
  phase := .state
  guard := Guard.ofBool fun r => (r.current.metadata.read field).isSome
  effect r := ⟨r.id, contextInterface, Wire.wp_security_context_v1.Enum_error.already_set.value.toNat⟩

def setMetadataClause (field : Field) : Clause (Receiver × String) (Decision Data) where
  id := match field with
    | .sandboxEngine => "wp_security_context_v1.set_sandbox_engine.set"
    | .appId => "wp_security_context_v1.set_app_id.set"
    | .instanceId => "wp_security_context_v1.set_instance_id.set"
  xml := anchor contextInterface s!"request/{field.request}" (match field with
    | .sandboxEngine => "Attach a unique sandbox engine name to the security context."
    | .appId => "Attach an application ID to the security context."
    | .instanceId => "Attach an instance ID to the security context.")
  phase := .state
  guard := Guard.ofBool fun (r, _) => !r.current.committed && (r.current.metadata.read field).isNone
  effect := fun (r, value) =>
    .accept (putContext r.world r.id {r.current with metadata := r.current.metadata.write field value})

def commitContext : Clause Receiver (Decision Data) where
  id := "wp_security_context_v1.commit.register"
  xml := anchor contextInterface "request/commit" "Atomically register the new client and attach the security context metadata."
  phase := .state
  guard := Guard.ofBool fun r => !r.current.committed
  effect r :=
    let next := putContext r.world r.id {r.current with committed := true}
    .accept (next.withData {next.data with registrations :=
      (r.id, ⟨r.current.metadata, true⟩) :: next.data.registrations.filter (·.1 != r.id)})

def destroyContext : Clause Receiver (Decision Data) where
  id := "wp_security_context_v1.destroy.retire_proxy"
  xml := anchor contextInterface "request/destroy" "Destroy the security context object."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect r := .accept (retire r.world r.id)

def invalidMetadata : Clause (Receiver × Bool) Fault where
  id := "wp_security_context_v1.commit.eventual_invalid_metadata"
  xml := anchor contextInterface "request/commit" "the invalid_metadata error may be sent eventually."
  phase := .effect
  guard := Guard.ofBool fun (r, mismatch) =>
    r.current.committed && mismatch && (r.world.get r.id).any (·.iface == contextInterface)
  effect := fun (r, _) =>
    ⟨r.id, contextInterface, Wire.wp_security_context_v1.Enum_error.invalid_metadata.value.toNat⟩

def closeRegistration : Clause (ContextWorld × Id × Registration) ContextWorld where
  id := "wp_security_context_manager_v1.close_fd.stop_accepting"
  xml := anchor manager "request/create_listener"
    "close_fd is a FD that will signal hangup when the compositor should stop accepting new connections on listen_fd."
  phase := .effect
  guard := Guard.ofBool fun (_, _, reg) => reg.accepting
  effect := fun (w, id, reg) => w.withData {w.data with registrations :=
    (id, {reg with accepting := false}) :: w.data.registrations.filter (·.1 != id)}

def disconnectedCreator : Clause ContextWorld ContextWorld where
  id := "wp_security_context_manager_v1.creator_disconnect.keep_accepting"
  xml := anchor manager "request/create_listener"
    "The compositor must continue to accept connections on listen_fd when the Wayland client which created the security context disconnects."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := id

-- The ordering bit is an explicit compositor choice. Both members of an
-- enabled pair have precise fault identities, even when the XML orders neither.
def selectFault (clauses : List (Clause C Fault)) (ctx : C) (last : Bool) :
    Option (Decision Data) := do
  let active := Clause.active clauses .state [] ctx
  let chosen ← if last then active.getLast? else active.head?
  return .reject (chosen.effect ctx) [chosen.id]

def rules : Rules Data Op := fun s id receiver action =>
  let w := s.world
  if receiver.iface == manager then
    some (match action with
    | .core (.bind _ version) =>
      if bindManager.test (w, id, version) then Decision.ofClause bindManager (w, id, version)
      else .gap {name := "securityContext.unsupportedVersion"}
    | .core .destroy => Decision.ofClause destroyManager (w, id)
    | .protocol (.create fresh sandboxed ready last) =>
      let c : Creation := ⟨w, id, fresh, sandboxed, ready⟩
      if !w.fresh fresh then badObject
      else if !w.data.originSandboxed.all (· == sandboxed) then
        .gap {name := "securityContext.originEvidenceConflict"}
      else match selectFault [invalidListen, nestedContext] c last with
      | some fault => fault
      | none => Decision.ofClause createContext c
    | _ => badMethod)
  else if receiver.iface == contextInterface then do
    let current ← context w id
    let r : Receiver := ⟨w, id, current⟩
    return match action with
    | .core .destroy => Decision.ofClause destroyContext r
    | .protocol .commit =>
      (selectFault [alreadyUsed] r false).getD (Decision.ofClause commitContext r)
    | .protocol (.setMetadata field value last) =>
      (selectFault [alreadyUsed, alreadySet field] r last).getD
        (Decision.ofClause (setMetadataClause field) (r, value))
    | _ => badMethod
  else none

def step := Wayland.step rules

-- These are environmental and server possibilities. Replay has no observed
-- descriptor hangup, metadata validator, or client-origin correlation.
def signalHangup (w : ContextWorld) (id : Id) : Option ContextWorld := do
  let reg ← registration w id
  let c := (w, id, reg)
  if closeRegistration.test c then some (closeRegistration.effect c) else none

def lateFault (w : ContextWorld) (id : Id) (mismatch : Bool) : Option Fault := do
  let current ← context w id
  let entry := (⟨w, id, current⟩, mismatch)
  if invalidMetadata.test entry then some (invalidMetadata.effect entry) else none

end Wayland.SecurityContext
