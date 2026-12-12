import Wayland.Proto.ShmBuffer
import Wayland.Proto.Screencopy
import Wayland.Replay

open Replay

namespace Wayland.ShmBuffer

private def decodeChoices (s : ShmState) (m : Message) : List Op :=
  let n i := num (m.arg i)
  let i j := integer (m.arg j)
  match m.interface, m.name with
  | "wl_shm", "create_pool" => [.createPool (n 0) (i 2) true, .createPool (n 0) (i 2) false]
  | "wl_shm_pool", "create_buffer" =>
    let layout : Layout := ⟨i 1, i 2, i 3, i 4, n 5⟩
    let possible := [.createBuffer (n 0) layout true]
    let possible := if s.world.data.formats.contains layout.format then possible
      else possible ++ [.createBuffer (n 0) layout false]
    if (s.world.data.pools.lookup m.object).any fun pool =>
        !layout.boundsBad pool && !layout.overlappingRows && layout.extentUnresolved pool then
      possible ++ [.createBuffer (n 0) layout true false]
    else possible
  | "wl_shm_pool", "resize" =>
    -- A failed remap needs a size the pool's mapping does not already cover:
    -- "It is the client's responsibility to ensure that the file is at least
    -- as big as the new pool size." A non-growing size is decided as mappable.
    let growing := (s.world.data.pools.lookup m.object).all fun pool => i 0 > (pool.size : Int)
    if growing then [.resize (i 0) true, .resize (i 0) false] else [.resize (i 0) true]
  | _, _ => []

private def committedShmBuffer (before : ShmState) (m : Message) (after : ShmState) :
    Option (Id × Buffer) := do
  if m.interface != "wl_surface" || m.name != "commit" then none else do
    let wl ← before.world.surface m.object
    let bufferId ← wl.pendingBufferId
    let buffer ← after.world.data.buffers.lookup bufferId
    return (bufferId, buffer)

private def observation (w : ShmWorld) (m : Message) :
    Option (Clause (ShmWorld × Id × Nat) ShmWorld × (ShmWorld × Id × Nat)) := do
  if m.interface == managerInterface && m.name == "format" then
    let format ← nullable (m.arg 0)
    let context := (w, m.object, format)
    if observeFormat.test context then some (observeFormat, context) else none
  else none

private def release (w : ShmWorld) (m : Message) : Option Release :=
  if m.interface == bufferInterface && m.name == "release" then do
    let buffer ← w.data.buffers.lookup m.object
    return ⟨w, m.object, buffer⟩
  else none

private def selectedRelease (context : Release) : Option (Clause Release ShmWorld) :=
  if releaseSingle.test context then some releaseSingle
  else if releaseMultiple.test context then some releaseMultiple
  else none

private def finishScreencopy (w : ShmWorld) (frame : Id) (successful : Bool) : ShmWorld := Id.run do
  let some buffer := w.data.screencopyBuffers.lookup frame | return w
  let next := w.withData
    {w.data with screencopyBuffers := w.data.screencopyBuffers.filter (·.1 != frame)}
  if successful then
    if let some entry := next.data.buffers.lookup buffer then
      return putBuffer next buffer {entry with screencopyReady := true}
  return next

-- Screencopy's own replay rules validate the copy request and ready
-- event. Its successful ready event corroborates the use of this
-- particular buffer without assigning it any surface use.
private def observeScreencopyRequest (w : ShmWorld) (m : Message) : ShmWorld := Id.run do
  if m.interface != Screencopy.frameInterface then return w
  match m.name with
  | "copy" | "copy_with_damage" =>
    let some buffer := nullable (m.arg 0) | return w
    if (w.data.buffers.lookup buffer).isNone then return w
    return w.withData {w.data with screencopyBuffers := store w.data.screencopyBuffers m.object buffer}
  | "destroy" => return finishScreencopy w m.object false
  | _ => return w

private def finishRelease (c : Release) : ShmWorld :=
  let next := (selectedRelease c).elim c.world (·.effect c)
  if !c.buffer.screencopyReady then next
  else
    let buffer := (next.data.buffers.lookup c.bufferId).getD c.buffer
    putBuffer next c.bufferId {buffer with screencopyReady := false}

private def destroyedPending : Clause (ShmState × Id) ShmDecision where
  id := "wl_surface.commit.destroyed_pending_buffer"
  xml := ⟨"wayland/wayland.xml", "wl_surface", "request/attach",
    "If a pending wl_buffer has been destroyed, the result is not specified."⟩
  phase := .state
  guard := Guard.ofBool fun (s, surface) =>
    ((s.world.surface surface).bind (·.pendingBufferId)).any s.world.dead.contains
  effect _ := .gap {name := "shm.destroyedPendingBuffer"}

def protocol : Protocol Data Op where
  initial := {}
  interfaces := interfaces
  rules
  decodeChoices
  -- The commit-site gap can be merged with another protocol's required
  -- error on the same commit, so it does not narrow the error's interface.
  gapErrorInterfaces reason :=
    if reason.name.startsWith "shm." && reason.name != "shm.destroyedPendingBuffer" then
      [managerInterface, poolInterface, "wl_display"]
    else []
  beforeRequest s m :=
    if m.interface == "wl_surface" && m.name == "commit" && destroyedPending.test (s, m.object) then
      some (Decision.ofClause destroyedPending (s, m.object))
    else none
  afterRequest before m after :=
    match committedShmBuffer before m after with
    | none => after
    | some (id, buffer) => {after with world := trackUse.effect (after.world, id, m.object, buffer)}
  afterRequestClauses before m after :=
    if (committedShmBuffer before m after).isSome then [trackUse.id] else []
  observeRequest := observeScreencopyRequest
  observe w m :=
    if m.interface == Screencopy.frameInterface && (m.name == "ready" || m.name == "failed") then
      finishScreencopy w m.object (m.name == "ready")
    else if let some (clause, context) := observation w m then clause.effect context
    else ((release w m).map finishRelease).getD w
  observeClauses w m :=
    if let some (clause, _) := observation w m then [clause.id]
    else ((release w m).bind selectedRelease).toList.map (·.id)
  validateEvent s m := do
    let context ← release s.world m
    if (selectedRelease context).isNone && !context.buffer.screencopyReady then
      some "shm.releaseUseEvidence"
    else none

end Wayland.ShmBuffer
