import Wayland.Core
import Wayland.Wire.Subsurface

namespace Wayland.Subsurface

structure Link where
  resource : Id
  surface : Id
  parent : Id
  deriving Repr

-- The runtime check computes a depth bound for each edge. Keeping the
-- certificate with the graph lets deletion preserve it without a second scan.
structure Topology where
  links : List Link := []
  rank : Id → Nat := fun _ => 0
  decreasing : ∀ link ∈ links, rank link.parent < rank link.surface := by simp

def linkFrom (links : List Link) (surface : Id) : Option Link :=
  links.find? (fun link => link.surface == surface)

def depth (links : List Link) : Nat → Id → Nat
  | 0, _ => 0
  | n + 1, surface => match linkFrom links surface with
    | none => 0
    | some link => 1 + depth links n link.parent

def Topology.add (g : Topology) (link : Link) : Option Topology :=
  let links := link :: g.links
  let rank := depth links links.length
  if valid : links.all (fun edge => decide (rank edge.parent < rank edge.surface)) then
    have decreasing : ∀ edge ∈ links, rank edge.parent < rank edge.surface := by
      intro edge member
      have h := List.all_eq_true.mp valid edge member
      exact of_decide_eq_true h
    some {links, rank, decreasing}
  else none

def Topology.remove (g : Topology) (resource : Id) : Topology where
  links := g.links.filter (fun edge => edge.resource != resource)
  rank := g.rank
  decreasing edge member := g.decreasing edge (List.mem_filter.mp member).1

def Topology.byResource (g : Topology) (resource : Id) : Option Link :=
  g.links.find? (fun edge => edge.resource == resource)

structure Layout where
  -- Bottom to top. The parent surface ID separates below and above children.
  stack : List Id
  positions : List (Id × (Int × Int)) := []
  deriving Repr

def Layout.remove (l : Layout) (resource : Id) : Layout :=
  ⟨l.stack.filter (· != resource), l.positions.filter (·.1 != resource)⟩

def Layout.place (l : Layout) (resource reference : Id) (above : Bool) : Layout :=
  let rest := l.stack.filter (· != resource)
  let (below, atOrAbove) := rest.span (· != reference)
  let pair := if above then [reference, resource] else [resource, reference]
  {l with stack := below ++ pair ++ atOrAbove.drop 1}

structure Update where
  key : Nat
  surface : Id
  sync : Bool
  dependencies : List Nat
  attach : Option Bool
  attachment : Option Id
  layout : Option Layout
  properties : List SurfaceProperty := []
  deriving Repr

structure Data where
  topology : Topology := {}
  desynchronized : List Id := []
  pending : List (Id × Layout) := []
  applied : List (Id × Layout) := []
  queue : List Update := [] -- In commit order, oldest first.
  nextUpdate : Nat := 0

inductive Op where
  | getSubsurface (resource surface parent : Id)
  | setPosition (x y : Int)
  | place (reference : Id) (above : Bool)
  | setSync (enabled : Bool)
  | offset
  deriving Repr

private def writeEntry (entries : List (Id × α)) (id : Id) (value : α) : List (Id × α) :=
  (id, value) :: entries.filter (·.1 != id)

def Data.layout (d : Data) (parent : Id) : Layout :=
  (d.pending.lookup parent).getD ⟨[parent], []⟩

private def changeLayout (w : World Data) (parent : Id) (f : Layout → Layout) : World Data :=
  w.withData {w.data with pending := writeEntry w.data.pending parent (f (w.data.layout parent))}

def synchronized (d : Data) (surface : Id) : Bool :=
  let rec go : Nat → Id → Bool
    | 0, _ => false
    | n + 1, current =>
      match linkFrom d.topology.links current with
      | none => false
      | some edge => !d.desynchronized.contains edge.resource || go n edge.parent
  go d.topology.links.length surface

def visible (w : World Data) (surface : Id) : Bool :=
  let rec go : Nat → Id → Bool
    | 0, current => (w.surface current).any (·.mapped)
    | n + 1, current =>
      match linkFrom w.data.topology.links current with
      | none => (w.surface current).any (·.mapped)
      | some edge =>
        (w.surface current).any (·.buffer) &&
          (w.data.applied.lookup edge.parent).any (·.stack.contains edge.resource) &&
          go n edge.parent
  go w.data.topology.links.length surface

def refresh (w : World Data) : World Data :=
  -- “These rules apply recursively through the tree of surfaces.”
  w.data.topology.links.foldl (fun world edge =>
    match world.surface edge.surface with
    | none => world
    | some wl => world.put edge.surface (.surface {wl with mapped := visible w edge.surface})) w

private def applyUpdate (w : World Data) (cu : Update) : World Data :=
  -- “When a CU is applied, the wl_buffer is applied before all other state.”
  let w := if cu.attach.isNone && cu.properties.isEmpty then w else
    match w.surface cu.surface with
    | none => w
    | some wl =>
      let bufferId := match cu.attach with
        | none => wl.bufferId
        | some true => cu.attachment
        | some false => none
      w.put cu.surface (.surface {wl with
        buffer := cu.attach.getD wl.buffer
        bufferId
        properties := applySurfaceProperties wl.properties cu.properties})
  let applied := cu.layout.elim w.data.applied (writeEntry w.data.applied cu.surface)
  w.withData {w.data with applied}

-- New CUs can only refer to earlier CUs. Walk backwards to discover the
-- dependencies and apply the resulting set in forward order.
def activate (w : World Data) (key : Nat) : World Data :=
  let (_, ready, waiting) := w.data.queue.foldr (fun cu (need, ready, waiting) =>
    if need.contains cu.key then (cu.dependencies ++ need, cu :: ready, waiting)
    else (need, ready, cu :: waiting)) ([key], [], [])
  ready.foldl applyUpdate (w.withData {w.data with queue := waiting})

private def latest (queue : List Update) (surface : Id) : Option Update :=
  queue.findSomeRev? fun cu => if cu.surface == surface then some cu else none

def enqueue (w : World Data) (surface : Id) (attach : Option Bool)
    (attachment : Option Id := none) (properties : List SurfaceProperty := []) : World Data :=
  let d := w.data
  -- “the CU has a dependency on the CU in front of it and to the SCU at end
  -- of the queue of every direct child surface if that SCU exists and does
  -- not have another dependent.”
  let own := ((latest d.queue surface).map (·.key)).toList
  let children := d.topology.links.filterMap fun edge => do
    if edge.parent != surface then none else
      let cu ← latest d.queue edge.surface
      if cu.sync && !d.queue.any (·.dependencies.contains cu.key) then some cu.key else none
  let sync := synchronized d surface
  let key := d.nextUpdate
  let cu : Update := ⟨key, surface, sync, own ++ children, attach, attachment,
    d.pending.lookup surface, properties⟩
  let next := w.withData {d with queue := d.queue ++ [cu], nextUpdate := key + 1}
  -- Projection with no external CU constraints. Every DCU ready when
  -- enqueued applies immediately with its dependency graph.
  refresh (if sync then next else activate next key)

def changeSync (w : World Data) (old : Data) : World Data :=
  let d := w.data
  -- Under the unconstrained projection no outstanding CU is reachable by a
  -- DCU. “all SCUs in its queue which are not reachable by any DCU become
  -- DCUs and dependency edges from outside the queue to these CUs are removed.”
  let promotes (cu : Update) := cu.sync && synchronized old cu.surface && !synchronized d cu.surface
  let promoted := d.queue.filter promotes
  let queue := d.queue.map fun cu =>
    {cu with
      sync := cu.sync && !promotes cu
      dependencies := cu.dependencies.filter fun key =>
        !promoted.any (fun target => target.key == key && target.surface != cu.surface)}
  let next := w.withData {d with queue}
  refresh (promoted.foldl (fun world cu => activate world cu.key) next)

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", iface, element, quote⟩

structure Construction where
  state : State Data
  manager : Id
  edge : Link

def parentCandidate (c : Construction) : Option Topology :=
  let graph := c.state.world.data.topology
  -- Assess the proposed parent independently of a duplicate child resource.
  let old := linkFrom graph.links c.edge.surface
  let withoutChild := old.elim graph (fun edge => graph.remove edge.resource)
  withoutChild.add c.edge

private def childFault (c : Construction) : Fault :=
  ⟨c.manager, "wl_subcompositor", Wire.wl_subcompositor.Enum_error.bad_surface.value.toNat⟩

private def childRequirement : XmlAnchor :=
  anchor "wl_subcompositor" "request/get_subsurface"
    "The to-be sub-surface must not already have another role, and it must not have an existing wl_subsurface object. Otherwise the bad_surface protocol error is raised."

def childRoleClause : Clause Construction Fault where
  id := "wl_subcompositor.get_subsurface.conflicting_role"
  xml := childRequirement
  phase := .state
  guard := Guard.ofBool fun c => c.state.roleConflicts c.edge.surface "wl_subsurface"
  effect := childFault

def liveChildRoleClause : Clause Construction Fault where
  id := "wl_subcompositor.get_subsurface.live_role"
  xml := childRequirement
  phase := .state
  guard := Guard.ofBool fun c =>
    let w := c.state.world
    (linkFrom w.data.topology.links c.edge.surface).isSome ||
      (w.roleOf c.edge.surface).any fun id => (w.get id).any (·.iface == "wl_subsurface")
  effect := childFault

def parentClause : Clause Construction Fault where
  id := "wl_subcompositor.get_subsurface.invalid_parent"
  xml := anchor "wl_subcompositor" "request/get_subsurface"
    "The parent surface must not be one of the child surface's descendants, and the parent must be different from the child surface, otherwise the bad_parent protocol error is raised."
  phase := .state
  guard := Guard.ofBool fun c => (parentCandidate c).isNone
  effect c := ⟨c.manager, "wl_subcompositor", Wire.wl_subcompositor.Enum_error.bad_parent.value.toNat⟩

def constructorFaults (c : Construction) : Option (Decision Data) :=
  resolveClauseFaults "multipleConstructorErrors" [childRoleClause, liveChildRoleClause, parentClause] .state c

private def invalidConstructorObjects : Clause Construction (Decision Data) where
  id := "wl_subcompositor.get_subsurface.invalid_object"
  xml := anchor "wl_display" "enum/error/entry/invalid_object" "server couldn't find object"
  phase := .arguments
  guard := Guard.ofBool fun c =>
    !c.state.world.fresh c.edge.resource || (c.state.world.surface c.edge.surface).isNone ||
      (c.state.world.surface c.edge.parent).isNone
  effect := fun _ => badObject

private def constructClause : Clause (Construction × Topology) (Decision Data) where
  id := "wl_subcompositor.get_subsurface.create"
  xml := anchor "wl_subcompositor" "request/get_subsurface"
    "Create a sub-surface interface for the given surface, and associate it with the given parent surface."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (c, topology) =>
    let w := c.state.world
    let edge := c.edge
    let d := {w.data with topology}
    -- “A new sub-surface is initially added as the top-most in the stack”.
    let next := changeLayout (w.withData d) edge.parent (fun l => {l with stack := l.stack ++ [edge.resource]})
    let next := (next.setRoleObject edge.surface (some edge.resource)).put edge.resource (.foreign "wl_subsurface")
    .accept next [] (some (edge.surface, "wl_subsurface"))

private def getSubsurface (s : State Data) (id resource surface parent : Id) : Decision Data := Id.run do
  let c : Construction := ⟨s, id, ⟨resource, surface, parent⟩⟩
  if invalidConstructorObjects.test c then return Decision.ofClause invalidConstructorObjects c
  if let some e := constructorFaults c then return e
  let some topology := parentCandidate c | return .reject (parentClause.effect c) [parentClause.id]
  return Decision.ofClause constructClause (c, topology)

private def removeSubsurface (w : World Data) (edge : Link) : World Data :=
  -- “The wl_surface's association to the parent is deleted. The wl_surface
  -- is unmapped immediately.”
  let old := w.data
  let unlink := fun (layout : Layout) => layout.remove edge.resource
  let strip := fun (e : Id × Layout) => (e.1, unlink e.2)
  let d := {w.data with
    topology := w.data.topology.remove edge.resource
    desynchronized := w.data.desynchronized.filter (· != edge.resource)
    pending := w.data.pending.map strip
    applied := w.data.applied.map strip
    queue := w.data.queue.map fun cu => {cu with layout := cu.layout.map unlink}}
  let w := ((w.withData d).setRoleObject edge.surface none).kill edge.resource
  let w := match w.surface edge.surface with
    | some wl => w.put edge.surface (.surface {wl with mapped := false})
    | none => w
  changeSync w old

private def roleDestroy : Clause (World Data × Link) (Decision Data) where
  id := "wl_subsurface.destroy.unlink"
  xml := anchor "wl_subsurface" "request/destroy"
    "The wl_surface's association to the parent is deleted. The wl_surface is unmapped immediately."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, edge) => .accept (removeSubsurface w edge)

private def setPosition : Clause (World Data × Link × (Int × Int)) (Decision Data) where
  id := "wl_subsurface.set_position.pending"
  xml := anchor "wl_subsurface" "request/set_position"
    "Position is double-buffered state on the parent surface, see wl_subsurface and wl_surface.commit for more information."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, edge, coordinates) =>
    let positions := fun (l : Layout) => {l with positions := writeEntry l.positions edge.resource coordinates}
    .accept (changeLayout w edge.parent positions)

private structure Placement where
  world : World Data
  edge : Link
  reference : Id

private def placementTarget (p : Placement) : Option Id := do
  if p.reference == p.edge.surface then none else
    let target ← if p.reference == p.edge.parent then some p.reference
      else (linkFrom p.world.data.topology.links p.reference).map (·.resource)
    if (p.world.data.layout p.edge.parent).stack.contains target then some target else none

private def badPlacement : Clause Placement (Decision Data) where
  id := "wl_subsurface.place.bad_surface"
  xml := anchor "wl_subsurface" "request/place_above"
    "The reference surface must be one of the sibling surfaces, or the parent surface. Using any other surface, including this sub-surface, will cause a protocol error."
  phase := .state
  guard := Guard.ofBool fun p =>
    (p.world.surface p.edge.parent).isSome && (placementTarget p).isNone
  effect p := err p.edge.resource "wl_subsurface" Wire.wl_subsurface.Enum_error.bad_surface.value

private abbrev PlacementEffect := Placement × Id

private def placeAbove : Clause PlacementEffect (Decision Data) where
  id := "wl_subsurface.place_above.pending"
  xml := anchor "wl_subsurface" "request/place_above"
    "This sub-surface is taken from the stack, and put back just above the reference surface, changing the z-order of the sub-surfaces."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (p, target) => .accept (changeLayout p.world p.edge.parent (·.place p.edge.resource target true))

private def placeBelow : Clause PlacementEffect (Decision Data) where
  id := "wl_subsurface.place_below.pending"
  xml := anchor "wl_subsurface" "request/place_below"
    "The sub-surface is placed just below the reference surface."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (p, target) => .accept (changeLayout p.world p.edge.parent (·.place p.edge.resource target false))

private def setMode (w : World Data) (id : Id) (enabled : Bool) : Decision Data :=
  let rest := w.data.desynchronized.filter (· != id)
  let desynchronized := if enabled then rest else id :: rest
  .accept (changeSync (w.withData {w.data with desynchronized}) w.data)

private def setSync : Clause (World Data × Id) (Decision Data) where
  id := "wl_subsurface.set_sync.synchronize"
  xml := anchor "wl_subsurface" "request/set_sync"
    "Change the commit behaviour of the sub-surface to synchronized mode."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id) => setMode w id true

private def setDesync : Clause (World Data × Id) (Decision Data) where
  id := "wl_subsurface.set_desync.desynchronize"
  xml := anchor "wl_subsurface" "request/set_desync"
    "Change the commit behaviour of the sub-surface to desynchronized mode."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id) => setMode w id false

private def orphanGuard : Guard (World Data × Link) :=
  Guard.ofBool fun (w, edge) => (w.surface edge.parent).isNone

private def orphanAnchor : XmlAnchor :=
  anchor "wl_subsurface" "description" "If the parent wl_surface object is destroyed, the sub-surface is unmapped."

private def orphanPosition : Clause (World Data × Link) (Decision Data) where
  id := "wl_subsurface.set_position.orphan"
  xml := orphanAnchor
  phase := .state
  guard := orphanGuard
  effect := fun _ => .gap ⟨"orphanPosition", false⟩

private def orphanPlacement : Clause (World Data × Link) (Decision Data) where
  id := "wl_subsurface.place.orphan"
  xml := orphanAnchor
  phase := .state
  guard := orphanGuard
  effect := fun _ => .gap ⟨"orphanPlacement", false⟩

private def orphanMode : Clause (World Data × Link) (Decision Data) where
  id := "wl_subsurface.set_mode.orphan"
  xml := orphanAnchor
  phase := .state
  guard := orphanGuard
  effect := fun _ => .gap ⟨"orphanMode", false⟩

private def orphanCommit : Clause (World Data × Link) (Decision Data) where
  id := "wl_subsurface.commit.orphan"
  xml := orphanAnchor
  phase := .state
  guard := orphanGuard
  effect := fun _ => .gap ⟨"orphanCommit", false⟩

private def roleRule (w : World Data) (id : Id) (action : Action Op) : Option (Decision Data) := Id.run do
  let some edge := w.data.topology.byResource id | return some badObject
  let ctx := (w, edge)
  return match action with
  | .core .destroy => some (Decision.ofClause roleDestroy ctx)
  | .protocol (.setPosition x y) =>
    if orphanPosition.test ctx then some (Decision.ofClause orphanPosition ctx)
    else some (Decision.ofClause setPosition (w, edge, (x, y)))
  | .protocol (.place reference above) => Id.run do
    if orphanPlacement.test ctx then return some (Decision.ofClause orphanPlacement ctx)
    if (w.surface reference).isNone then return some badObject
    let p : Placement := ⟨w, edge, reference⟩
    let some target := placementTarget p | return some (Decision.ofClause badPlacement p)
    let clause := if above then placeAbove else placeBelow
    return some (Decision.ofClause clause (p, target))
  | .protocol (.setSync enabled) =>
    if orphanMode.test ctx then some (Decision.ofClause orphanMode ctx)
    else
      let clause := if enabled then setSync else setDesync
      some (Decision.ofClause clause (w, id))
  | _ => none

private def managerDestroy : Clause (World Data × Id) (Decision Data) where
  id := "wl_subcompositor.destroy.unbind"
  xml := anchor "wl_subcompositor" "request/destroy"
    "This does not affect any other objects, wl_subsurface objects included."
  phase := .effect
  guard := Guard.ofBool fun _ => true
  effect := fun (w, id) => .accept (w.kill id)

private def submitCommit (w : World Data) (id : Id) (wl : Surface) : Decision Data :=
  let next := w.put id (.surface {wl with
    pendingBuffer := none, pendingBufferId := none, pendingProperties := []})
  .accept (enqueue next id wl.pendingBuffer wl.pendingBufferId wl.pendingProperties)

private abbrev ChildCommit := World Data × Id × Surface

private def syncCommit : Clause ChildCommit (Decision Data) where
  id := "wl_subsurface.commit.scu"
  xml := anchor "wl_surface" "request/commit"
    "If the surface is effectively synchronized at the commit request, it is a SCU, otherwise a DCU."
  phase := .effect
  guard := Guard.ofBool fun (w, id, _) => synchronized w.data id
  effect := fun (w, id, wl) => submitCommit w id wl

private def desyncCommit : Clause ChildCommit (Decision Data) where
  id := "wl_subsurface.commit.dcu"
  xml := anchor "wl_surface" "request/commit"
    "If the surface is effectively synchronized at the commit request, it is a SCU, otherwise a DCU."
  phase := .effect
  guard := Guard.ofBool fun (w, id, _) => !synchronized w.data id
  effect := fun (w, id, wl) => submitCommit w id wl

private def ignoreOffset : Clause (World Data × Surface) (Decision Data) where
  id := "wl_subsurface.offset.ignore"
  xml := anchor "wl_subsurface" "description"
    "The wl_surface.offset request is ignored: clients must use set_position instead to move the sub-surface."
  phase := .effect
  guard := Guard.ofDecidable fun (_, wl) => wl.version ≥ 5
  effect c := .accept c.1

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  match obj, action with
  | .foreign "wl_subcompositor", .protocol (.getSubsurface resource surface parent) =>
    return some (getSubsurface s id resource surface parent)
  | .foreign "wl_subcompositor", .core .destroy =>
    return some (Decision.ofClause managerDestroy (w, id))
  | .foreign "wl_subsurface", _ => return roleRule w id action
  | .surface wl, .core .commit =>
    let some edge := linkFrom w.data.topology.links id | return none
    if orphanCommit.test (w, edge) then return some (Decision.ofClause orphanCommit (w, edge))
    let ctx : ChildCommit := (w, id, wl)
    let clause := if syncCommit.test ctx then syncCommit else desyncCommit
    return some (Decision.ofClause clause ctx)
  | .surface wl, .protocol .offset =>
    if (linkFrom w.data.topology.links id).isNone then return none
    if ignoreOffset.test (w, wl) then return some (Decision.ofClause ignoreOffset (w, wl))
    return some (coreDecision s id obj (.offset 0 0))
  | _, _ => return none

theorem commitModesDisjoint (c : ChildCommit) :
    ¬ (syncCommit.Enabled c ∧ desyncCommit.Enabled c) := by
  rcases c with ⟨w, id, wl⟩
  simp [Clause.Enabled, syncCommit, desyncCommit, Guard.ofBool]

#print axioms commitModesDisjoint

-- A shell may own its root surface commit. After that success, observe it
-- here to activate its subsurface CUs without replacing the shell's step.
def afterRootCommit (w : World Data) (surface : Id) : World Data :=
  if (linkFrom w.data.topology.links surface).isNone &&
      w.data.topology.links.any (·.parent == surface) then enqueue w surface none
  else w

def afterParentDestroy (w : World Data) (parent : Id) : World Data :=
  if !w.data.topology.links.any (·.parent == parent) then w else
    -- “If the parent wl_surface object is destroyed, the sub-surface is unmapped.”
    let data := {w.data with
      pending := w.data.pending.filter (·.1 != parent)
      applied := w.data.applied.filter (·.1 != parent)}
    refresh (w.withData data)

end Wayland.Subsurface
