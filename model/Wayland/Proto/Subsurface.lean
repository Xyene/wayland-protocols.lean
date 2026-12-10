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
  layout : Option Layout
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
  let w := match w.surface cu.surface, cu.attach with
    | some wl, some buffer => w.put cu.surface (.surface {wl with buffer})
    | _, _ => w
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

def enqueue (w : World Data) (surface : Id) (attach : Option Bool) : World Data :=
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
  let cu : Update := ⟨key, surface, sync, own ++ children, attach, d.pending.lookup surface⟩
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

private def managerError (id : Id) (error : Wire.wl_subcompositor.Enum_error) : Decision Data :=
  err id "wl_subcompositor" error.value

private def getSubsurface (s : State Data) (id resource surface parent : Id) : Decision Data := Id.run do
  let w := s.world
  if !w.fresh resource || (w.surface surface).isNone || (w.surface parent).isNone then
    return badObject
  -- “must not already have another role, and it must not have an existing
  -- wl_subsurface object. Otherwise the bad_surface protocol error is raised.”
  let badChild := s.roleConflicts surface "wl_subsurface" || (w.roleOf surface).isSome
  -- “The parent surface must not be one of the child surface's descendants,
  -- and the parent must be different from the child surface, otherwise the
  -- bad_parent protocol error is raised.”
  let g := w.data.topology
  -- If the child already has a sub-surface link, inspect the would-be
  -- replacement so that errors on its old link do not affect precedence.
  let withoutChild := (linkFrom g.links surface).elim g (fun edge => g.remove edge.resource)
  let candidate := withoutChild.add ⟨resource, surface, parent⟩
  if badChild && candidate.isNone then return .gap ⟨"multipleConstructorErrors", true⟩
  if badChild then return managerError id .bad_surface
  let some topology := candidate | return managerError id .bad_parent
  let d := {w.data with topology}
  -- “A new sub-surface is initially added as the top-most in the stack”
  -- and “The initial position is 0, 0.” Child stacking is on the parent CU.
  let next := changeLayout (w.withData d) parent (fun l => {l with stack := l.stack ++ [resource]})
  let next := (next.setRoleObject surface (some resource)).put resource (.foreign "wl_subsurface")
  return .accept next [] (some (surface, "wl_subsurface"))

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

private def roleRule (w : World Data) (id : Id) (action : Action Op) : Option (Decision Data) := Id.run do
  let some edge := w.data.topology.byResource id | return some badObject
  let orphan := (w.surface edge.parent).isNone
  return match action with
  | .core .destroy => some (.accept (removeSubsurface w edge))
  | .protocol (.setPosition x y) => Id.run do
    if orphan then return some (.gap ⟨"orphanPosition", false⟩)
    -- “Position is double-buffered state on the parent surface”
    let positions := fun (l : Layout) => {l with positions := writeEntry l.positions id (x, y)}
    return some (.accept (changeLayout w edge.parent positions))
  | .protocol (.place reference above) => Id.run do
    if orphan then return some (.gap ⟨"orphanPlacement", false⟩)
    if (w.surface reference).isNone then return some badObject
    let layout := w.data.layout edge.parent
    -- “The reference surface must be one of the sibling surfaces, or the
    -- parent surface. Using any other surface, including this sub-surface,
    -- will cause a protocol error.”
    if reference == edge.surface then
      return some (err id "wl_subsurface" Wire.wl_subsurface.Enum_error.bad_surface.value)
    let target := if reference == edge.parent then some reference
      else (linkFrom w.data.topology.links reference).map (·.resource)
    if let some target := target then
      if layout.stack.contains target then
        -- “put back just above the reference surface”; place_below says
        -- “placed just below the reference surface.”
        return some (.accept (changeLayout w edge.parent (·.place id target above)))
    return some (err id "wl_subsurface" Wire.wl_subsurface.Enum_error.bad_surface.value)
  | .protocol (.setSync enabled) => Id.run do
    if orphan then return some (.gap ⟨"orphanMode", false⟩)
    -- “Change the commit behaviour of the sub-surface to [de]synchronized mode.”
    let rest := w.data.desynchronized.filter (· != id)
    let desynchronized := if enabled then rest else id :: rest
    return some (.accept (changeSync (w.withData {w.data with desynchronized}) w.data))
  | _ => none

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  match obj, action with
  | .foreign "wl_subcompositor", .protocol (.getSubsurface resource surface parent) =>
    return some (getSubsurface s id resource surface parent)
  | .foreign "wl_subcompositor", .core .destroy =>
    -- “This does not affect any other objects, wl_subsurface objects included.”
    return some (.accept (w.kill id))
  | .foreign "wl_subsurface", _ => return roleRule w id action
  | .surface wl, .core .commit =>
    let some edge := linkFrom w.data.topology.links id | return none
    if (w.surface edge.parent).isNone then return some (.gap ⟨"orphanCommit", false⟩)
    -- “If the surface is effectively synchronized at the commit request, it
    -- is a SCU, otherwise a DCU.”
    let next := w.put id (.surface {wl with pendingBuffer := none})
    return some (.accept (enqueue next id wl.pendingBuffer))
  | .surface _, .protocol .offset =>
    -- “The wl_surface.offset request is ignored: clients must use set_position
    -- instead to move the sub-surface.”
    if (linkFrom w.data.topology.links id).isSome then return some (.accept w)
    return none
  | _, _ => return none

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
