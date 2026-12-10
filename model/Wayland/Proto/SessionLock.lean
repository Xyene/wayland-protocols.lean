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
  attachment : Option Id := none
  scale : Nat := 1
  transform : Nat := 0
  viewportDestination : Option Size := none
  viewportSource : Option Size := none
  sourceIsFractional : Bool := false
  deriving Repr

structure Data where
  locks : List (Id × Phase) := []
  children : Std.HashMap Slot Child := {}
  outputKeys : List (Id × OutputKey) := []
  outputsRemoved : List OutputKey := []
  sizes : List (Id × Size) := []
  geometries : List (Id × Geometry) := []
  viewports : List (Id × Id) := []

def store [BEq α] (entries : List (α × β)) (key : α) (value : β) : List (α × β) :=
  (key, value) :: entries.filter (·.1 != key)

def Data.childOf (d : Data) (role : Id) : Option (Slot × Child) :=
  d.children.toList.find? (·.2.object == role)

def Data.output (d : Data) (resource : Id) : OutputKey :=
  (d.outputKeys.lookup resource).getD (.resource resource)

def Slot.active (slot : Slot) (d : Data) : Bool :=
  (d.locks.lookup slot.1).any (·.active) && !d.outputsRemoved.contains slot.2

def Data.geometry (d : Data) (surface : Id) : Geometry :=
  (d.geometries.lookup surface).getD {}

def Data.setGeometry (d : Data) (surface : Id) (f : Geometry → Geometry) : Data :=
  {d with geometries := store d.geometries surface (f (d.geometry surface))}

def Data.surfaceSize (d : Data) (surface : Id) : Option Size := do
  let g := d.geometry surface
  let buffer ← g.attachment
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
  | retire (unlock : Bool) (responseInFlight : Bool := false)
  | getSurface (role surface output : Id)
  | destroySurface
  | ack (serial : Serial)
  deriving Repr

private def lockError (id : Id) (error : Wire.ext_session_lock_v1.Enum_error) : Decision Data :=
  err id lockInterface error.value

private def roleError (id : Id) (error : Wire.ext_session_lock_surface_v1.Enum_error) : Decision Data :=
  err id surfaceInterface error.value

def setMapped (w : World Data) (child : Child) (mapped : Bool) : World Data :=
  match w.surface child.surface with
  | some wl => w.put child.surface (.surface {wl with mapped})
  | none => w

private def install (w : World Data) (lock role surface output : Id) : World Data :=
  let key := w.data.output output
  let data := {w.data with children := w.data.children.insert (lock, key) {object := role,
    surface, outputResource := output}}
  ((w.put role (.foreign surfaceInterface)).setRoleObject surface (some role)).withData data

def refreshLock (w : World Data) (lock : Id) : World Data :=
  w.data.children.toList.foldl (fun world (slot, child) =>
    if slot.1 == lock then
      let mapped := (world.data.locks.lookup lock) == some .locked && slot.active world.data && child.ready
      setMapped world child mapped
    else world) w

def retireLock (w : World Data) (lock : Id) : World Data :=
  -- “Existing objects created through this interface remain valid” and
  -- “they will no longer be used by the compositor.”
  let remaining := w.data.locks.filter (·.1 != lock)
  refreshLock ((w.kill lock).withData {w.data with locks := remaining}) lock

private def rejectMultiple (faults : List (Decision Data)) (gap : String) : Option (Decision Data) :=
  match faults with
  | [] => none
  | [fault] => some fault
  | _ => some (.gap {name := gap, requiresError := true})

def retirement (phase : Phase) (unlock responseInFlight : Bool) (w : World Data)
    (id : Id) : Decision Data :=
  -- destroy: “It is a protocol error to make this request if the locked event was sent”.
  -- unlock_and_destroy: “It is a protocol error to make this request if the locked event
  -- has not been sent.”
  if phase == .awaiting && responseInFlight then .gap {name := "sessionLock.responseInFlight"}
  else if phase.wasLocked == unlock then .accept (retireLock w id)
  else if unlock then lockError id .invalid_unlock
  else lockError id .invalid_destroy

private def createSurface (s : State Data) (lock id surface output : Id) : Decision Data := Id.run do
  let w := s.world
  let some phase := w.data.locks.lookup lock | return badObject
  let some wl := w.surface surface | return badObject
  if (w.get output).all (·.iface != "wl_output") || (w.get output).isNone || !w.fresh id then
    return badObject
  -- “Providing a wl_surface which already has a role or already has a buffer
  -- attached or committed is a protocol error.”
  -- “Attempting to create more than one lock surface for a given output is a
  -- duplicate_output protocol error.”
  let faults := (if (s.roles surface).isSome then [lockError lock .role] else []) ++
    (if wl.buffer || wl.pendingBuffer == some true then [lockError lock .already_constructed] else []) ++
    (if w.data.children.contains (lock, w.data.output output) then
      [lockError lock .duplicate_output] else [])
  if let some fault := rejectMultiple faults "sessionLock.constructorPrecedence" then return fault
  if !phase.active || w.data.outputsRemoved.contains (w.data.output output) then
    return .gap {name := "sessionLock.constructAfterDefunct"}
  -- “On binding this interface the compositor will immediately send the first
  -- configure event.” Model its send as part of the constructor. The event
  -- observed later delivers the serial and size.
  return .accept (install w lock id surface output)
    [{messages := [⟨id, surfaceInterface, "configure", []⟩], description := "initial lock configure"}]
    (some (surface, surfaceInterface))

def commitSurface (s : State Data) (surface : Id) (wl : Surface) (slot : Slot)
    (child : Child) : Decision Data := Id.run do
  let w := s.world
  let next := wl.commit
  if !slot.active w.data then
    -- The role object survives but the compositor no longer uses the child.
    return .accept (w.put surface (.surface {next with mapped := false}))
  let config := child.configuration
  -- “Committing the surface before acking the first configure is a protocol
  -- error. Committing the surface with a null buffer at any time is a protocol
  -- error.”
  if !next.buffer && config.lastAck.isNone then
    return .gap {name := "sessionLock.commitPrecedence", requiresError := true}
  if !next.buffer then return roleError child.object .null_buffer
  let some ack := config.lastAck | return roleError child.object .commit_before_first_ack
  -- “Failing to match these surface dimensions in the next commit after acking
  -- a configure is a protocol error.”
  if config.checkNextCommit && (w.data.surfaceSize surface).any (· != ack.size) then
    return roleError child.object .dimensions_mismatch
  let mapped := (w.data.locks.lookup slot.1) == some .locked
  let child := {child with ready := true, configuration := {config with checkNextCommit := false}}
  let data := {w.data with children := w.data.children.insert slot child}
  return .accept ((w.put surface (.surface {next with mapped})).withData data)

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  match obj, action with
  | .foreign iface, .protocol .destroyManager =>
    -- “Existing objects created through this interface remain valid.”
    return if iface == managerInterface then some (.accept (w.kill id)) else none
  | .foreign iface, .protocol (.lock n) =>
    if iface != managerInterface then return none
    if !w.fresh n then return some badObject
    -- “creates a session lock and asks the compositor to lock the session.”
    -- Initial locked vs finished is a compositor decision; observe it.
    let data := {w.data with locks := store w.data.locks n .awaiting}
    return some (.accept ((w.put n (.foreign lockInterface)).withData data))
  | .foreign iface, .protocol (.retire unlock responseInFlight) =>
    if iface != lockInterface then return none
    let some phase := w.data.locks.lookup id | return some badObject
    return some (retirement phase unlock responseInFlight w id)
  | .foreign iface, .protocol (.getSurface n surface output) =>
    return if iface == lockInterface then some (createSurface s id n surface output) else none
  | .foreign iface, .protocol .destroySurface =>
    if iface != surfaceInterface then return none
    let some (slot, child) := w.data.childOf id | return some badObject
    -- “This informs the compositor that the lock surface object will no
    -- longer be used”; while locked, the output falls back to solid color.
    let data := {w.data with children := w.data.children.erase slot}
    let w := (setMapped w child false).setRoleObject child.surface none
    return some (.accept ((w.kill id).withData data))
  | .foreign iface, .protocol (.ack serial) =>
    if iface != surfaceInterface then return none
    let some (slot, child) := w.data.childOf id | return some badObject
    if !slot.active w.data then return some (.gap {name := "sessionLock.ackAfterDefunct"})
    -- “It is a protocol error” to re-ack the same or any older configure.
    let some configuration := child.configuration.consume serial |
      return some (roleError id .invalid_serial)
    return some (.accept (w.withData {w.data with children :=
      w.data.children.insert slot {child with configuration}}))
  | .surface wl, .core .commit =>
    let some role := wl.roleObject | return none
    let some (slot, child) := w.data.childOf role | return none
    return some (commitSurface s id wl slot child)
  | _, _ => return none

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
    if !slot.active w.data then throw "configure on a lock surface the compositor no longer uses"
    if child.configuration.sent.contains cfg.serial then throw "configure repeats a serial on the same lock surface"
    let configuration := child.configuration.receive cfg
    return w.withData {w.data with children := w.data.children.insert slot {child with configuration}}

end Wayland.SessionLock
