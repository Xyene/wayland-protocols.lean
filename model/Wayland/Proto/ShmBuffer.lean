import Wayland.Core
import Wayland.Wire.ShmBuffer

namespace Wayland.ShmBuffer

open Wire

def managerInterface := "wl_shm"
def poolInterface := "wl_shm_pool"
def bufferInterface := "wl_buffer"
def interfaces := [managerInterface, poolInterface, bufferInterface]

structure Layout where
  offset : Int
  width : Int
  height : Int
  stride : Int
  format : Nat
  deriving Repr

structure Pool where
  manager : Id
  version : Nat
  size : Nat
  deriving Repr

structure Buffer where
  pool : Id
  layout : Layout
  usedOn : List Id := []
  screencopyReady : Bool := false
  deriving Repr

structure Data where
  managers : List (Id × Nat) := []
  pools : List (Id × Pool) := []
  buffers : List (Id × Buffer) := []
  -- The singleton's positive advertisements survive manager release.
  formats : List Nat := []
  screencopyBuffers : List (Id × Id) := []
  deriving Repr

abbrev ShmWorld := World Data
abbrev ShmState := State Data
abbrev ShmDecision := Decision Data

def store (entries : List (Id × α)) (id : Id) (value : α) : List (Id × α) :=
  (id, value) :: entries.filter (·.1 != id)

def putPool (w : ShmWorld) (id : Id) (pool : Pool) : ShmWorld :=
  w.withData {w.data with pools := store w.data.pools id pool}

def putBuffer (w : ShmWorld) (id : Id) (buffer : Buffer) : ShmWorld :=
  w.withData {w.data with buffers := store w.data.buffers id buffer}

def Layout.positive (l : Layout) : Bool :=
  l.offset ≥ 0 && l.width > 0 && l.height > 0 && l.stride > 0

def Layout.rowBytes (l : Layout) : Option Nat :=
  let packed := [wl_shm.Enum_format.argb8888.value.toNat, wl_shm.Enum_format.xrgb8888.value.toNat]
  if packed.contains l.format then some (l.width.toNat * 4) else none

-- Include the used bytes of the final row. Unknown formats have only a
-- lower bound here, since the XML does not give every plane layout.
def Layout.minimumExtent (l : Layout) : Nat :=
  l.offset.toNat + (l.height.toNat - 1) * l.stride.toNat + l.rowBytes.getD 1

def Layout.boundsBad (l : Layout) (pool : Pool) : Bool :=
  !l.positive || l.minimumExtent > pool.size

def Layout.overlappingRows (l : Layout) : Bool :=
  l.height > 1 && l.rowBytes.any (· > l.stride.toNat)

def Layout.extentUnresolved (l : Layout) (pool : Pool) : Bool :=
  l.rowBytes.isNone || l.offset.toNat + l.height.toNat * l.stride.toNat > pool.size ||
    l.rowBytes.any (· > l.stride.toNat)

inductive Op where
  | createPool (id : Id) (size : Int) (canMap : Bool)
  | createBuffer (id : Id) (layout : Layout) (assumeAdvertised : Bool) (layoutFits : Bool := true)
  | resize (size : Int) (canMap : Bool)
  deriving Repr

private def xml (iface element quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", iface, element, quote⟩

def bindManager : Clause (ShmWorld × Id × Nat) ShmDecision where
  id := "wl_shm.bind.resource"
  xml := xml managerInterface "description"
    "On binding the wl_shm object one or more format events are emitted to inform clients about the valid pixel formats that can be used for buffers."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let (w, id, version) := c
    .accept ((w.put id (.foreign managerInterface)).withData
      {w.data with managers := store w.data.managers id version})

structure CreatePool where
  world : ShmWorld
  manager : Id
  version : Nat
  newId : Id
  size : Int
  canMap : Bool

def invalidPoolSize : Clause CreatePool Fault where
  id := "wl_shm.create_pool.invalid_size"
  xml := xml managerInterface "enum/error/entry/invalid_stride"
    "invalid size or stride during pool creation"
  phase := .state
  guard := Guard.ofDecidable (fun c => c.size ≤ 0)
  effect c := ⟨c.manager, managerInterface, wl_shm.Enum_error.invalid_stride.value.toNat⟩

def failedPoolMap : Clause CreatePool Fault where
  id := "wl_shm.create_pool.invalid_fd"
  xml := xml managerInterface "enum/error/entry/invalid_fd" "mmapping the file descriptor failed"
  phase := .state
  guard := Guard.ofBool (fun c => !c.canMap)
  effect c := ⟨c.manager, managerInterface, wl_shm.Enum_error.invalid_fd.value.toNat⟩

def allocatePool : Clause CreatePool ShmDecision where
  id := "wl_shm.create_pool.create"
  xml := xml managerInterface "request/create_pool" "Create a new wl_shm_pool object."
  phase := .effect
  guard := Guard.ofBool (fun c => !invalidPoolSize.test c && !failedPoolMap.test c)
  effect c :=
    .accept (putPool (c.world.put c.newId (.foreign poolInterface)) c.newId
      ⟨c.manager, c.version, c.size.toNat⟩)

def releaseManager : Clause (ShmWorld × Id × Nat) ShmDecision where
  id := "wl_shm.release.retire"
  xml := xml managerInterface "request/release" "Objects created via this interface remain unaffected."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.2.2 ≥ 2)
  effect c :=
    let (w, id, _) := c
    .accept ((w.kill id).withData {w.data with managers := w.data.managers.filter (·.1 != id)})

structure CreateBuffer where
  world : ShmWorld
  poolId : Id
  pool : Pool
  newId : Id
  layout : Layout
  assumeAdvertised : Bool
  layoutFits : Bool

def invalidBufferBounds : Clause CreateBuffer Fault where
  id := "wl_shm_pool.create_buffer.invalid_bounds"
  xml := xml poolInterface "enum/error/entry/invalid_stride"
    "invalid size or stride during buffer creation"
  phase := .state
  guard := Guard.ofBool (fun c => c.layout.boundsBad c.pool)
  effect c := ⟨c.poolId, poolInterface, wl_shm_pool.Enum_error.invalid_stride.value.toNat⟩

def invalidBufferFormat : Clause CreateBuffer Fault where
  id := "wl_shm_pool.create_buffer.unadvertised_format"
  xml := xml poolInterface "request/create_buffer"
    "The format is the pixel format of the buffer and must be one of those advertised through the wl_shm.format event."
  phase := .state
  guard := Guard.ofBool (fun c => !c.assumeAdvertised && !c.world.data.formats.contains c.layout.format)
  effect c := ⟨c.poolId, poolInterface, wl_shm_pool.Enum_error.invalid_format.value.toNat⟩

def overlappingStride : Clause CreateBuffer ShmDecision where
  id := "wl_shm_pool.create_buffer.overlapping_rows"
  xml := xml poolInterface "request/create_buffer"
    "The stride argument specifies the number of bytes from the beginning of one row to the beginning of the next."
  phase := .state
  guard := Guard.ofBool (fun c => !invalidBufferBounds.test c && !invalidBufferFormat.test c &&
    c.layout.overlappingRows)
  effect _ := .gap {name := "shm.overlappingRows"}

def uncertainBufferExtent : Clause CreateBuffer ShmDecision where
  id := "wl_shm_pool.create_buffer.extent_unresolved"
  xml := xml poolInterface "request/create_buffer"
    "The buffer is created offset bytes into the pool and has width and height as specified."
  phase := .state
  guard := Guard.ofBool (fun c => !invalidBufferBounds.test c && !invalidBufferFormat.test c &&
    !overlappingStride.test c && !c.layoutFits && c.layout.extentUnresolved c.pool)
  effect _ := .gap {name := "shm.bufferExtentUnresolved", requiresError := true}

def allocateBuffer : Clause CreateBuffer ShmDecision where
  id := "wl_shm_pool.create_buffer.create"
  xml := xml poolInterface "request/create_buffer" "Create a wl_buffer object from the pool."
  phase := .effect
  guard := Guard.ofBool (fun c => !invalidBufferBounds.test c && !invalidBufferFormat.test c &&
    !overlappingStride.test c && !uncertainBufferExtent.test c)
  effect c :=
    let buffer : Buffer := {pool := c.poolId, layout := c.layout}
    let w := putBuffer (c.world.put c.newId (.foreign bufferInterface)) c.newId buffer
    let w := w.setBufferExtent c.newId (c.layout.width.toNat, c.layout.height.toNat)
    .accept (w.setBufferFormat c.newId (.shm c.layout.format))

def decideBuffer (c : CreateBuffer) : ShmDecision :=
  let clauses := [invalidBufferBounds, invalidBufferFormat]
  let active := Clause.active clauses .state [] c
  if !active.isEmpty && c.pool.version < 3 then
    .gap {name := "shm.legacyPoolError", requiresError := true} (active.map (·.id))
  else if let some fault := resolveClauseFaults "shm.bufferFaultPrecedence" clauses .state c then fault
  else if overlappingStride.test c then Decision.ofClause overlappingStride c
  else if uncertainBufferExtent.test c then Decision.ofClause uncertainBufferExtent c
  else Decision.ofClause allocateBuffer c

structure Resize where
  world : ShmWorld
  receiver : Id
  pool : Pool
  size : Int
  canMap : Bool

def nonGrowingResize : Clause Resize ShmDecision where
  id := "wl_shm_pool.resize.non_growing"
  xml := xml poolInterface "request/resize" "This request can only be used to make the pool bigger."
  phase := .state
  guard := Guard.ofDecidable (fun c => c.size ≤ (c.pool.size : Int))
  effect _ := .gap {name := "shm.nonGrowingResize"}

def failedResize : Clause Resize ShmDecision where
  id := "wl_shm_pool.resize.unmapped_extent"
  xml := xml poolInterface "request/resize"
    "It is the client's responsibility to ensure that the file is at least as big as the new pool size."
  phase := .state
  guard := Guard.ofBool (fun c => !c.canMap)
  effect _ := .gap {name := "shm.resizeExtentUnknown", requiresError := true}

def growPool : Clause Resize ShmDecision where
  id := "wl_shm_pool.resize.grow"
  xml := xml poolInterface "request/resize"
    "This request will cause the server to remap the backing memory for the pool from the file descriptor passed when the pool was created, but using the new size."
  phase := .effect
  guard := Guard.ofBool (fun c => !nonGrowingResize.test c && !failedResize.test c)
  effect c := .accept (putPool c.world c.receiver {c.pool with size := c.size.toNat})

def destroyPool : Clause (ShmWorld × Id) ShmDecision where
  id := "wl_shm_pool.destroy.retire"
  xml := xml poolInterface "request/destroy"
    "The mmapped memory will be released when all buffers that have been created from this pool are gone."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  -- The client handle retires while existing buffers retain their origin.
  effect c := .accept (c.1.kill c.2)

def destroyBuffer : Clause (ShmWorld × Id) ShmDecision where
  id := "wl_buffer.destroy.retire"
  xml := xml bufferInterface "request/destroy" "Destroy a buffer."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let (w, id) := c
    .accept ((w.kill id).withData
      {w.data with
        buffers := w.data.buffers.filter (·.1 != id)
        screencopyBuffers := w.data.screencopyBuffers.filter (·.2 != id)})

def trackUse : Clause (ShmWorld × Id × Id × Buffer) ShmWorld where
  id := "wl_surface.commit.shm_buffer_use"
  xml := xml "wl_surface" "request/attach"
    "Committing a pending wl_buffer allows the compositor to read the pixels in the wl_buffer."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let (w, bufferId, surfaceId, buffer) := c
    let surfaces := if buffer.usedOn.contains surfaceId then buffer.usedOn else surfaceId :: buffer.usedOn
    putBuffer w bufferId {buffer with usedOn := surfaces}

def observeFormat : Clause (ShmWorld × Id × Nat) ShmWorld where
  id := "wl_shm.format.advertise"
  xml := xml managerInterface "event/format"
    "Informs the client about a valid pixel format that can be used for buffers."
  phase := .effect
  guard := Guard.ofBool (fun c => (c.1.data.managers.lookup c.2.1).isSome)
  effect c :=
    let (w, _, format) := c
    w.withData {w.data with formats :=
      if w.data.formats.contains format then w.data.formats else format :: w.data.formats}

structure Release where
  world : ShmWorld
  bufferId : Id
  buffer : Buffer

def releaseSingle : Clause Release ShmWorld where
  id := "wl_buffer.release.single_surface"
  xml := xml bufferInterface "event/release" "Sent when this wl_buffer is no longer used by the compositor."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.buffer.usedOn.length = 1)
  effect c := putBuffer c.world c.bufferId {c.buffer with usedOn := []}

def releaseMultiple : Clause Release ShmWorld where
  id := "wl_buffer.release.multiple_surfaces"
  xml := xml "wl_surface" "request/attach"
    "If a pending wl_buffer has been committed to more than one wl_surface, the delivery of wl_buffer.release events becomes undefined."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.buffer.usedOn.length > 1)
  effect c := c.world

def decideResize (c : Resize) : ShmDecision :=
  if nonGrowingResize.test c then
    let decision := Decision.ofClause nonGrowingResize c
    if failedResize.test c then
      .gap {name := "shm.resizeFaultPrecedence"} (decision.clauses ++ [failedResize.id])
    else decision
  else if failedResize.test c then Decision.ofClause failedResize c
  else Decision.ofClause growPool c

def rules : Rules Data Op := fun s id obj action =>
  let w := s.world
  match obj.iface, action with
  | "wl_shm", .core (.bind _ version) => some (Decision.ofClause bindManager (w, id, version))
  | "wl_shm", .core .destroy => do
    let version ← w.data.managers.lookup id
    let context := (w, id, version)
    return if releaseManager.test context then Decision.ofClause releaseManager context else badMethod
  | "wl_shm", .protocol (.createPool newId size canMap) => do
    let version ← w.data.managers.lookup id
    if !w.fresh newId then return badObject
    let context := ⟨w, id, version, newId, size, canMap⟩
    return (resolveClauseFaults "shm.poolFaultPrecedence"
      [invalidPoolSize, failedPoolMap] .state context).getD (Decision.ofClause allocatePool context)
  | "wl_shm_pool", .protocol (.createBuffer newId layout advertised layoutFits) => do
    let pool ← w.data.pools.lookup id
    if !w.fresh newId then return badObject
    return decideBuffer ⟨w, id, pool, newId, layout, advertised, layoutFits⟩
  | "wl_shm_pool", .protocol (.resize size canMap) => do
    let pool ← w.data.pools.lookup id
    return decideResize ⟨w, id, pool, size, canMap⟩
  | "wl_shm_pool", .core .destroy => some (Decision.ofClause destroyPool (w, id))
  | "wl_buffer", .core .destroy => some (Decision.ofClause destroyBuffer (w, id))
  | _, _ => none

end Wayland.ShmBuffer
