import Wayland.Core
import Wayland.Wire.TransientSeat

namespace Wayland.TransientSeat

def manager := "ext_transient_seat_manager_v1"
def handle := "ext_transient_seat_v1"
def interfaces := [manager, handle]

inductive Phase where
  | awaitReady (alreadyAdvertised : List Nat)
  | awaitDenied
  | ready (name : Nat)
  | denied
  | inert (formerName : Nat)
  deriving DecidableEq, Repr

structure Data where
  handles : Id → Option Phase := fun _ => none
  advertised : List Nat := []
  -- A registry name stays claimed until its removal is delivered. The
  -- corresponding seat can already be gone after the handle's destroy.
  claims : Nat → Option Id := fun _ => none

abbrev TWorld := World Data
abbrev TState := State Data
abbrev TDecision := Decision Data

inductive Op where
  | create (newId : Id) (allowed : Bool)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/ext-transient-seat/ext-transient-seat-v1.xml", iface, element, quote⟩

private def registryAnchor (element quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", "wl_registry", element, quote⟩

def setHandle (w : TWorld) (id : Id) (phase : Option Phase) : TWorld :=
  w.withData {w.data with handles := fun old => if old = id then phase else w.data.handles old}

def setClaim (w : TWorld) (name : Nat) (owner : Option Id) : TWorld :=
  w.withData {w.data with claims := fun old => if old = name then owner else w.data.claims old}

def ownsSeat (w : TWorld) (id : Id) (name : Nat) : Prop :=
  w.data.handles id = some (.ready name) ∧ w.data.claims name = some id

def newHandle (w : TWorld) (id : Id) (phase : Phase) : TWorld :=
  setHandle (w.put id (.foreign handle)) id (some phase)

def retireHandle (w : TWorld) (id : Id) : TWorld :=
  setHandle (w.kill id) id none

def readyWorld (w : TWorld) (id : Id) (name : Nat) : TWorld :=
  setHandle (setClaim w name (some id)) id (some (.ready name))

def removeGlobal (w : TWorld) (name : Nat) : TWorld :=
  let handles id := match w.data.handles id with
    | some (.awaitReady earlier) => some (.awaitReady (earlier.filter (· != name)))
    | other => other
  let known := w.withData {w.data with handles, advertised := w.data.advertised.filter (· != name)}
  let updated := setClaim known name none
  match w.data.claims name with
  | some id =>
    if w.data.handles id = some (.ready name) then setHandle updated id (some (.inert name))
    else updated
  | none => updated

def response (id : Id) (event : String) : List Event :=
  [{messages := [⟨id, handle, event, []⟩], description := s!"transient seat {event}"}]

def bindManager : Clause (TWorld × Id × Nat) TDecision where
  id := "ext_transient_seat_manager_v1.bind.manager"
  xml := anchor manager "description" "The transient seat manager creates short-lived seats."
  phase := .receiver
  guard := Guard.ofDecidable fun (_, _, version) => version = Wire.ext_transient_seat_manager_v1.version
  effect := fun (w, id, _) => .accept (w.put id (.foreign manager))

structure Create where
  world : TWorld
  newId : Id
  allowed : Bool

def createAllowed : Clause Create TDecision where
  id := "ext_transient_seat_manager_v1.create.allowed"
  xml := anchor handle "event/ready"
    "It is sent exactly once, immediately after the transient seat is created and the new \"wl_seat\" global is advertised, if and only if the creation of the transient seat was allowed."
  phase := .state
  guard := Guard.ofDecidable fun c => c.world.fresh c.newId = true ∧ c.allowed = true
  effect c := .accept (newHandle c.world c.newId (.awaitReady c.world.data.advertised)) (response c.newId "ready")

def createDenied : Clause Create TDecision where
  id := "ext_transient_seat_manager_v1.create.denied"
  xml := anchor handle "event/denied"
    "It is sent exactly once, immediately after the transient seat object is created, if and only if the creation of the transient seat was denied."
  phase := .state
  guard := Guard.ofDecidable fun c => c.world.fresh c.newId = true ∧ c.allowed = false
  effect c := .accept (newHandle c.world c.newId .awaitDenied) (response c.newId "denied")

def destroyManager : Clause (TWorld × Id) TDecision where
  id := "ext_transient_seat_manager_v1.destroy.frame_handles"
  xml := anchor manager "request/destroy"
    "All objects created by the manager will remain valid until they are destroyed themselves."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept (w.kill id)

def destroyHandle : Clause (TWorld × Id) TDecision where
  id := "ext_transient_seat_v1.destroy.remove_seat"
  xml := anchor handle "request/destroy"
    "When the transient seat object is destroyed by the client, the associated seat created by the compositor is also destroyed."
  phase := .state
  guard := Guard.ofBool fun (w, id) => (w.data.handles id).isSome
  effect := fun (w, id) => .accept (retireHandle w id)

def rules : Rules Data Op := fun s id object action => do
  let .foreign iface := object | none
  let w := s.world
  if iface == manager then
    match action with
    | .core (.bind _ version) =>
      let c := (w, id, version)
      return if bindManager.test c then Decision.ofClause bindManager c
        else .gap {name := "transientSeat.unknownManagerVersion"}
    | .protocol (.create newId allowed) =>
      let c : Create := ⟨w, newId, allowed⟩
      match Clause.active [createAllowed, createDenied] .state [] c with
      -- A roundtrip confirms the request, but only the outcome notice
      -- confirms which authorization choice the compositor made.
      | [clause] => return clause.effect c
      | [] => return badObject
      | _ => return .gap {name := "transientSeat.authorizationOverlap"}
    | .core .destroy => return Decision.ofClause destroyManager (w, id)
    | _ => return badMethod
  else if iface == handle then
    match action with
    | .core .destroy =>
      return if destroyHandle.test (w, id) then Decision.ofClause destroyHandle (w, id) else badObject
    | _ => return badMethod
  else none

def step := Wayland.step rules

structure Ready where
  world : TWorld
  object : Id
  name : Nat
  alreadyAdvertised : List Nat

def readyClause : Clause Ready TWorld where
  id := "ext_transient_seat_v1.ready.advertised_seat"
  xml := anchor handle "event/ready"
    "This event advertises the global name for the wl_seat to be used with wl_registry_bind."
  phase := .state
  guard := Guard.ofDecidable fun c =>
    c.world.liveRecipient ⟨c.object, handle, "ready", []⟩ = true ∧
    c.world.data.handles c.object = some (.awaitReady c.alreadyAdvertised) ∧
    c.name ∈ c.world.data.advertised ∧ c.name ∉ c.alreadyAdvertised ∧
    c.world.data.claims c.name = none
  effect c := readyWorld c.world c.object c.name

def deniedClause : Clause (TWorld × Id) TWorld where
  id := "ext_transient_seat_v1.denied.once"
  xml := anchor handle "event/denied"
    "It is sent exactly once, immediately after the transient seat object is created, if and only if the creation of the transient seat was denied."
  phase := .state
  guard := Guard.ofDecidable fun (w, id) =>
    w.liveRecipient ⟨id, handle, "denied", []⟩ = true ∧ w.data.handles id = some .awaitDenied
  effect := fun (w, id) => setHandle w id (some .denied)

def advertiseSeat : Clause (TWorld × Nat) TWorld where
  id := "wl_registry.global.transient_seat_advertisement"
  xml := registryAnchor "event/global" "Notify the client of global objects."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, name) => w.withData {w.data with advertised := name :: w.data.advertised.filter (· != name)}

def liveClaim (w : TWorld) (name : Nat) : Bool :=
  (w.data.claims name).any fun id => decide (w.data.handles id = some (.ready name))

def removeSeat : Clause (TWorld × Nat) TWorld where
  id := "wl_registry.global_remove.transient_seat_inert"
  xml := anchor manager "request/create"
    "The actual seat may be removed sooner, in which case the transient seat object shall become inert."
  phase := .state
  guard := Guard.ofBool fun (w, name) => liveClaim w name
  effect := fun (w, name) => removeGlobal w name

def forgetSeat : Clause (TWorld × Nat) TWorld where
  id := "wl_registry.global_remove.transient_seat_advertisement"
  xml := registryAnchor "event/global_remove" "Notify the client of removed global objects."
  phase := .state
  guard := Guard.ofDecidable fun (w, name) => name ∈ w.data.advertised ∧ liveClaim w name = false
  effect := fun (w, name) => removeGlobal w name

inductive Seen where
  | advertised (name : Nat)
  | removed (name : Nat)
  | notice (object : Id) (event : Wire.ext_transient_seat_v1.Event)

def selectObservation (clause : Clause Context TWorld) (context : Context) (reason : String) :
    Except String (TWorld × List String) :=
  if clause.test context then .ok (clause.effect context, [clause.id]) else .error reason

def observe (w : TWorld) : Seen → Except String (TWorld × List String)
  | .advertised name => selectObservation advertiseSeat (w, name) "transientSeat.unrecognizedSeatAdvertisement"
  | .removed name =>
    match Clause.active [removeSeat, forgetSeat] .state [] (w, name) with
    | [] => .ok (w, [])
    | [clause] => .ok (clause.effect (w, name), [clause.id])
    | _ => .error "transientSeat.registryRemovalOverlap"
  | .notice id (.ready name) => do
    let some (.awaitReady earlier) := w.data.handles id | throw "transientSeat.readyPhase"
    let (next, clauses) ← selectObservation readyClause ⟨w, id, name.toNat, earlier⟩
      "transientSeat.readyNeedsNewAdvertisement"
    return (next, createAllowed.id :: clauses)
  | .notice id .denied => do
    let (next, clauses) ← selectObservation deniedClause (w, id) "transientSeat.deniedPhase"
    return (next, createDenied.id :: clauses)

def refutes (w : TWorld) : Seen → Bool
  | .notice id (.ready name) =>
    match w.data.handles id with
    | none => false
    | some (.awaitReady earlier) => earlier.contains name.toNat || liveClaim w name.toNat
    | some _ => true
  | .notice id .denied =>
    match w.data.handles id with
    | none | some .awaitDenied => false
    | some _ => true
  | _ => false

end Wayland.TransientSeat
