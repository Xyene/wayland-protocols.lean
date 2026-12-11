import Wayland.Core
import Wayland.Wire.SessionLock

namespace Wayland.SessionLock

def managerInterface := "ext_session_lock_manager_v1"
def lockInterface := "ext_session_lock_v1"
def surfaceInterface := "ext_session_lock_surface_v1"

inductive Phase where
  | awaiting | locked | refused | finishedLocked
  deriving Repr, BEq

def Phase.wasLocked : Phase → Bool
  | .locked | .finishedLocked => true
  | .awaiting | .refused => false

def Phase.active : Phase → Bool
  | .awaiting | .locked => true
  | .refused | .finishedLocked => false

inductive OutputKey where
  | registry (name : Nat)
  | resource (id : Id)
  deriving Repr, DecidableEq, BEq, Hashable

abbrev Size := Nat × Nat

structure Configure where
  serial : Serial
  size : Size
  deriving Repr, DecidableEq, BEq

structure Configuration where
  pending : List Configure := [] -- oldest first
  sent : List Serial := []
  lastAck : Option Configure := none
  checkNextCommit : Bool := false
  deriving Repr

def Configuration.receive (c : Configuration) (config : Configure) : Configuration :=
  {c with pending := c.pending ++ [config], sent := config.serial :: c.sent}

def Configuration.consume (c : Configuration) (serial : Serial) : Option Configuration := do
  -- “consumes the configure event referenced by the given serial, as well as
  -- all older configure events sent on this object.”
  let config :: newer := c.pending.dropWhile (·.serial != serial) | none
  return {c with pending := newer, lastAck := some config, checkNextCommit := true}

structure Child where
  object : Id
  surface : Id
  outputResource : Id
  configuration : Configuration := {}
  ready : Bool := false
  deriving Repr

abbrev Slot := Id × OutputKey

structure Geometry where
  scale : Nat := 1
  transform : Nat := 0
  viewportDestination : Option Size := none
  viewportSource : Option Size := none
  sourceIsFractional : Bool := false
  deriving Repr

structure Data where
  locks : List (Id × Phase) := []
  children : List (Slot × Child) := []
  outputKeys : List (Id × OutputKey) := []
  outputsRemoved : List OutputKey := []
  sizes : List (Id × Size) := []
  geometries : List (Id × Geometry) := []
  viewports : List (Id × Id) := []

def store [BEq α] (entries : List (α × β)) (key : α) (value : β) : List (α × β) :=
  (key, value) :: entries.filter (·.1 != key)

def Data.childOf (d : Data) (role : Id) : Option (Slot × Child) :=
  d.children.find? (·.2.object == role)

def Data.output (d : Data) (resource : Id) : OutputKey :=
  (d.outputKeys.lookup resource).getD (.resource resource)

def Slot.active (slot : Slot) (d : Data) : Bool :=
  (d.locks.lookup slot.1).any (·.active) && !d.outputsRemoved.contains slot.2

def Data.geometry (d : Data) (surface : Id) : Geometry :=
  (d.geometries.lookup surface).getD {}

def Data.setGeometry (d : Data) (surface : Id) (f : Geometry → Geometry) : Data :=
  {d with geometries := store d.geometries surface (f (d.geometry surface))}

def Data.surfaceSize (d : Data) (surface : Id) (attachment : Option Id) : Option Size := do
  let g := d.geometry surface
  let buffer ← attachment
  if let some dst := g.viewportDestination then return dst
  if g.sourceIsFractional then none
  else if let some src := g.viewportSource then some src
  else
    let (width, height) ← d.sizes.lookup buffer
    let (w, h) := if [1, 3, 5, 7].contains g.transform then (height, width) else (width, height)
    if w % g.scale != 0 || h % g.scale != 0 then none
    else some (w / g.scale, h / g.scale)

inductive Op where
  | lock (newId : Id)
  | destroyManager
  | retire (unlock : Bool) (lockedInFlight : Bool := false)
  | getSurface (role surface output : Id)
  | destroySurface
  | ack (serial : Serial)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/ext-session-lock/ext-session-lock-v1.xml", iface, element, quote⟩

private def lockFault (id : Id) (error : Wire.ext_session_lock_v1.Enum_error) : Fault :=
  ⟨id, lockInterface, error.value.toNat⟩

private def surfaceFault (id : Id) (error : Wire.ext_session_lock_surface_v1.Enum_error) : Fault :=
  ⟨id, surfaceInterface, error.value.toNat⟩

def setMapped (w : World Data) (child : Child) (mapped : Bool) : World Data :=
  match w.surface child.surface with
  | some wl => w.put child.surface (.surface {wl with mapped})
  | none => w

private def install (w : World Data) (lock role surface output : Id) : World Data :=
  let key := w.data.output output
  let child : Child := {object := role, surface, outputResource := output}
  let data := {w.data with children := store w.data.children (lock, key) child}
  ((w.put role (.foreign surfaceInterface)).setRoleObject surface (some role)).withData data

def refreshLock (w : World Data) (lock : Id) : World Data :=
  w.data.children.foldl (fun world (slot, child) =>
    if slot.1 == lock then
      let mapped := (world.data.locks.lookup lock) == some .locked && slot.active world.data && child.ready
      setMapped world child mapped
    else world) w

def retireLock (w : World Data) (lock : Id) : World Data :=
  -- “Existing objects created through this interface remain valid” and
  -- “they will no longer be used by the compositor.”
  let remaining := w.data.locks.filter (·.1 != lock)
  refreshLock ((w.kill lock).withData {w.data with locks := remaining}) lock

structure Retirement where
  world : World Data
  lock : Id
  phase : Phase
  lockedInFlight : Bool

def Retirement.lockedSent (c : Retirement) : Bool :=
  c.phase.wasLocked || (c.phase == .awaiting && c.lockedInFlight)

def invalidDestroy : Clause Retirement Fault where
  id := "ext_session_lock_v1.destroy.invalid_destroy"
  xml := anchor lockInterface "request/destroy"
    "It is a protocol error to make this request if the locked event was sent, the unlock_and_destroy request must be used instead."
  phase := .state
  guard := Guard.ofBool Retirement.lockedSent
  effect c := lockFault c.lock .invalid_destroy

def invalidUnlock : Clause Retirement Fault where
  id := "ext_session_lock_v1.unlock_and_destroy.invalid_unlock"
  xml := anchor lockInterface "request/unlock_and_destroy"
    "It is a protocol error to make this request if the locked event has not been sent."
  phase := .state
  guard := Guard.ofBool (!·.lockedSent)
  effect c := lockFault c.lock .invalid_unlock

private def destroyLock : Clause Retirement (Decision Data) where
  id := "ext_session_lock_v1.destroy.retire"
  xml := anchor lockInterface "request/destroy"
    "This informs the compositor that the lock object will no longer be used. Existing objects created through this interface remain valid."
  phase := .effect
  guard := Guard.ofBool (!·.lockedSent)
  effect c := .accept (retireLock c.world c.lock)

private def unlockLock : Clause Retirement (Decision Data) where
  id := "ext_session_lock_v1.unlock_and_destroy.retire"
  xml := anchor lockInterface "request/unlock_and_destroy"
    "This request also informs the compositor that the lock object will no longer be used and should be destroyed. Existing objects created through this interface remain valid."
  phase := .effect
  guard := Guard.ofBool Retirement.lockedSent
  effect c := .accept (retireLock c.world c.lock)

def retirement (phase : Phase) (unlock lockedInFlight : Bool) (w : World Data)
    (id : Id) : Decision Data :=
  let context : Retirement := ⟨w, id, phase, lockedInFlight⟩
  let fault := if unlock then invalidUnlock else invalidDestroy
  let retire := if unlock then unlockLock else destroyLock
  (resolveClauseFaults "sessionLock.retirementPrecedence" [fault] .state context).getD
    (Decision.ofClause retire context)

structure Construction where
  state : State Data
  lock : Id
  role : Id
  surface : Id
  output : Id
  wl : Surface

private def constructGuardQuote :=
  "Providing a wl_surface which already has a role or already has a buffer attached or committed is a protocol error, as is attaching/committing a buffer before the first ext_session_lock_surface_v1.configure event."

def existingRole : Clause Construction Fault where
  id := "ext_session_lock_v1.get_lock_surface.role"
  xml := anchor lockInterface "request/get_lock_surface" constructGuardQuote
  phase := .state
  guard := Guard.ofBool (fun c => (c.state.roles c.surface).isSome)
  effect c := lockFault c.lock .role

def bufferedSurface : Clause Construction Fault where
  id := "ext_session_lock_v1.get_lock_surface.already_constructed"
  xml := anchor lockInterface "request/get_lock_surface" constructGuardQuote
  phase := .state
  guard := Guard.ofBool (fun c => c.wl.buffer || c.wl.pendingBuffer == some true)
  effect c := lockFault c.lock .already_constructed

def duplicateOutput : Clause Construction Fault where
  id := "ext_session_lock_v1.get_lock_surface.duplicate_output"
  xml := anchor lockInterface "request/get_lock_surface"
    "Attempting to create more than one lock surface for a given output is a duplicate_output protocol error."
  phase := .state
  guard := Guard.ofBool (fun c =>
    let d := c.state.world.data
    (d.children.lookup (c.lock, d.output c.output)).isSome)
  effect c := lockFault c.lock .duplicate_output

def constructionFaults := [existingRole, bufferedSurface, duplicateOutput]

private def constructSurface : Clause Construction (Decision Data) where
  id := "ext_session_lock_v1.get_lock_surface.configure"
  xml := anchor surfaceInterface "description"
    "On binding this interface the compositor will immediately send the first configure event."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c := .accept (install c.state.world c.lock c.role c.surface c.output)
    [{messages := [⟨c.role, surfaceInterface, "configure", []⟩],
      description := "initial lock configure"}] (some (c.surface, surfaceInterface))

def createSurface (s : State Data) (lock id surface output : Id) : Decision Data := Id.run do
  let w := s.world
  let some phase := w.data.locks.lookup lock | return badObject
  let some wl := w.surface surface | return badObject
  if !(w.get output).any (·.iface == "wl_output") || !w.fresh id then return badObject
  let context : Construction := ⟨s, lock, id, surface, output, wl⟩
  if let some fault := resolveClauseFaults "sessionLock.constructorPrecedence"
      constructionFaults .state context then return fault
  if !phase.active || w.data.outputsRemoved.contains (w.data.output output) then
    return .gap {name := "sessionLock.constructAfterDefunct"}
  return Decision.ofClause constructSurface context

structure Commit where
  world : World Data
  surface : Id
  next : Surface
  slot : Slot
  child : Child

def commitBeforeAck : Clause Commit Fault where
  id := "ext_session_lock_surface_v1.commit.commit_before_first_ack"
  xml := anchor surfaceInterface "description"
    "Committing the surface before acking the first configure is a protocol error."
  phase := .state
  guard := Guard.ofBool (fun c => c.child.configuration.lastAck.isNone)
  effect c := surfaceFault c.child.object .commit_before_first_ack

def commitNull : Clause Commit Fault where
  id := "ext_session_lock_surface_v1.commit.null_buffer"
  xml := anchor surfaceInterface "description"
    "Committing the surface with a null buffer at any time is a protocol error."
  phase := .state
  guard := Guard.ofBool (!·.next.buffer)
  effect c := surfaceFault c.child.object .null_buffer

def commitMismatch : Clause Commit Fault where
  id := "ext_session_lock_surface_v1.commit.dimensions_mismatch"
  xml := anchor surfaceInterface "event/configure"
    "Failing to match these surface dimensions in the next commit after acking a configure is a protocol error."
  phase := .state
  guard := Guard.ofBool (fun c =>
    let config := c.child.configuration
    c.next.buffer && config.checkNextCommit &&
      config.lastAck.any (fun ack => (c.world.data.surfaceSize c.surface c.next.bufferId).any (· != ack.size)))
  effect c := surfaceFault c.child.object .dimensions_mismatch

def commitFaults := [commitBeforeAck, commitNull, commitMismatch]

private def commitContent : Clause Commit (Decision Data) where
  id := "ext_session_lock_surface_v1.commit.content"
  xml := anchor surfaceInterface "description"
    "After making the ack_configure request in response to this event the client should attach and commit the first buffer."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c :=
    let w := c.world
    let mapped := (w.data.locks.lookup c.slot.1) == some .locked
    let configure := {c.child.configuration with checkNextCommit := false}
    let child := {c.child with ready := true, configuration := configure}
    let data := {w.data with children := store w.data.children c.slot child}
    .accept ((w.put c.surface (.surface {c.next with mapped})).withData data)

def commitSurface (s : State Data) (surface : Id) (wl : Surface) (slot : Slot)
    (child : Child) : Decision Data := Id.run do
  let w := s.world
  let next := wl.commit
  let context : Commit := ⟨w, surface, next, slot, child⟩
  let fault := resolveClauseFaults "sessionLock.commitPrecedence" commitFaults .state context
  if !slot.active w.data then
    if fault.isSome then return .gap {name := "sessionLock.commitAfterDefunct"}
    return .accept (w.put surface (.surface {next with mapped := false}))
  if let some error := fault then return error
  if child.configuration.checkNextCommit && (w.data.surfaceSize surface next.bufferId).isNone then
    return .gap {name := "sessionLock.unknownDimensions"}
  return Decision.ofClause commitContent context

private def destroyManager : Clause (World Data × Id) (Decision Data) where
  id := "ext_session_lock_manager_v1.destroy.retire"
  xml := anchor managerInterface "request/destroy"
    "Existing objects created through this interface remain valid."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c := .accept (c.1.kill c.2)

private def createLock : Clause (World Data × Id) (Decision Data) where
  id := "ext_session_lock_manager_v1.lock.create"
  xml := anchor managerInterface "request/lock"
    "This request creates a session lock and asks the compositor to lock the session."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c :=
    let (w, id) := c
    let data := {w.data with locks := store w.data.locks id .awaiting}
    .accept ((w.put id (.foreign lockInterface)).withData data)

structure ChildRequest where
  world : World Data
  slot : Slot
  child : Child

private def destroyChild : Clause ChildRequest (Decision Data) where
  id := "ext_session_lock_surface_v1.destroy.retire"
  xml := anchor surfaceInterface "request/destroy"
    "This informs the compositor that the lock surface object will no longer be used."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c :=
    let data := {c.world.data with children := c.world.data.children.filter (·.1 != c.slot)}
    let w := (setMapped c.world c.child false).setRoleObject c.child.surface none
    .accept ((w.kill c.child.object).withData data)

def invalidSerial : Clause (Id × Bool) (Decision Data) where
  id := "ext_session_lock_surface_v1.ack_configure.invalid_serial"
  xml := anchor surfaceInterface "enum/error/entry/invalid_serial"
    "serial provided in ack_configure is invalid"
  phase := .state
  guard := Guard.ofBool (·.2)
  effect c := .reject (surfaceFault c.1 .invalid_serial)

private def acknowledge : Clause (ChildRequest × Configuration) (Decision Data) where
  id := "ext_session_lock_surface_v1.ack_configure.consume"
  xml := anchor surfaceInterface "request/ack_configure"
    "Sending an ack_configure request consumes the configure event referenced by the given serial, as well as all older configure events sent on this object."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c :=
    let (req, config) := c
    let world := req.world
    let children := store world.data.children req.slot {req.child with configuration := config}
    .accept (world.withData {world.data with children})

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  match obj, action with
  | .foreign iface, .protocol .destroyManager =>
    return if iface == managerInterface then some (Decision.ofClause destroyManager (w, id)) else none
  | .foreign iface, .protocol (.lock n) =>
    if iface != managerInterface then return none
    if !w.fresh n then return some badObject
    return some (Decision.ofClause createLock (w, n))
  | .foreign iface, .protocol (.retire unlock lockedInFlight) =>
    if iface != lockInterface then return none
    let some phase := w.data.locks.lookup id | return some badObject
    return some (retirement phase unlock lockedInFlight w id)
  | .foreign iface, .protocol (.getSurface n surface output) =>
    return if iface == lockInterface then some (createSurface s id n surface output) else none
  | .foreign iface, .protocol .destroySurface =>
    if iface != surfaceInterface then return none
    let some (slot, child) := w.data.childOf id | return some badObject
    return some (Decision.ofClause destroyChild ⟨w, slot, child⟩)
  | .foreign iface, .protocol (.ack serial) =>
    if iface != surfaceInterface then return none
    let some (slot, child) := w.data.childOf id | return some badObject
    if !slot.active w.data then return some (.gap {name := "sessionLock.ackAfterDefunct"})
    match child.configuration.consume serial with
    | none =>
      let context := (id, child.configuration.sent.contains serial)
      if invalidSerial.test context then return some (Decision.ofClause invalidSerial context)
      return some (.gap {name := "sessionLock.unobservedSerial"})
    | some configuration =>
      return some (Decision.ofClause acknowledge (⟨w, slot, child⟩, configuration))
  | .surface wl, .core .commit =>
    let some role := wl.roleObject | return none
    let some (slot, child) := w.data.childOf role | return none
    return some (commitSurface s id wl slot child)
  | _, _ => return none

theorem rulesOutsideInterfaces {receiver : Id} (manager : iface ≠ managerInterface)
    (lock : iface ≠ lockInterface) (surface : iface ≠ surfaceInterface) :
    rules s receiver (.foreign iface) action = none := by
  cases action with
  | core op => cases op <;> rfl
  | protocol op => cases op <;> simp [rules, manager, lock, surface]

theorem rulesOutsideLockCommit {receiver : Id}
    (outside : wl.roleObject.bind s.world.data.childOf = none) :
    rules s receiver (.surface wl) (.core .commit) = none := by
  cases resource : wl.roleObject with
  | none => simp [rules, resource]
  | some role =>
    simp [resource] at outside
    simp [rules, resource, outside]

#print axioms rulesOutsideInterfaces
#print axioms rulesOutsideLockCommit

inductive ServerEvent where
  | locked (lock : Id)
  | finished (lock : Id)
  | configure (role : Id) (payload : Configure)
  deriving Repr

def Phase.receiveLocked : Phase → Option Phase
  | .awaiting => some .locked
  | _ => none

def Phase.receiveFinished : Phase → Option Phase
  | .awaiting => some .refused
  | .locked => some .finishedLocked
  | _ => none

def observe (w : World Data) (event : ServerEvent) : Except String (World Data) := do
  match event with
  | .locked id | .finished id =>
    let some phase := w.data.locks.lookup id | throw "lock event without a live lock object"
    let nextPhase := match event with
      | .locked _ => phase.receiveLocked
      | _ => phase.receiveFinished
    -- “either the locked or finished event”; finished “must never be sent
    -- more than once” and may follow locked later in the object's lifetime.
    let some next := nextPhase | throw "lock event contradicts the earlier creation response"
    return refreshLock (w.withData {w.data with locks := store w.data.locks id next}) id
  | .configure id cfg =>
    let some (slot, child) := w.data.childOf id | throw "configure without a live lock surface"
    -- Output removal unmaps the child. Its resource lives until the client
    -- destroys it, and the configure event permits output geometry changes.
    if !(w.data.locks.lookup slot.1).any (·.active) then
      throw "configure on a lock surface the compositor no longer uses"
    if child.configuration.sent.contains cfg.serial then throw "configure repeats a serial on the same lock surface"
    let configuration := child.configuration.receive cfg
    return w.withData {w.data with children := store w.data.children slot {child with configuration}}

end Wayland.SessionLock
