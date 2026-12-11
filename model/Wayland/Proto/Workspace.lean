import Wayland.Core
import Wayland.Wire.Workspace

namespace Wayland.Workspace

def managerIface := "ext_workspace_manager_v1"
def groupIface := "ext_workspace_group_handle_v1"
def workspaceIface := "ext_workspace_handle_v1"
def interfaces := [managerIface, groupIface, workspaceIface]

inductive Intent where
  | create (group : Id) (name : String)
  | activate (workspace : Id)
  | deactivate (workspace : Id)
  | assign (workspace group : Id)
  | remove (workspace : Id)
  deriving DecidableEq, BEq, Repr

structure Manager where
  stopping : Bool := false
  commands : List Intent := []
  lastCommit : List Intent := []
  deriving Repr

structure Group where
  manager : Id
  removed : Bool := false
  capabilities : Option Nat := none
  outputs : List Id := []
  deriving Repr

inductive Coordinates where
  | exact (values : List Nat)
  | dimensions (count : Nat)
  deriving Repr

def Coordinates.count : Coordinates → Nat
  | .exact values => values.length
  | .dimensions n => n

def Coordinates.compatible (a b : Coordinates) : Bool :=
  a.count == 0 || b.count == 0 ||
    (a.count == b.count && match a, b with
      | .exact x, .exact y => x != y
      | _, _ => true)

structure Workspace where
  manager : Id
  removed : Bool := false
  groups : List Id := []
  -- A true outer option remembers even an ID whose captured string was shortened.
  stableId : Option (Option String) := none
  name : Option String := none
  coordinates : Option Coordinates := none
  state : Option Nat := none
  capabilities : Option Nat := none
  deriving Repr

structure Snapshot where
  groups : List (Id × Group) := []
  workspaces : List (Id × Workspace) := []
  deriving Repr

def Snapshot.compatibleCoordinates (a b : Workspace) : Bool :=
  !(a.groups.any b.groups.contains) ||
    (a.coordinates.all fun coords => b.coordinates.all coords.compatible)

def Snapshot.valid (snapshot : Snapshot) : Bool :=
  snapshot.groups.all (·.2.capabilities.isSome) &&
  snapshot.workspaces.all fun (id, ws) =>
    ws.name.isSome && ws.state.isSome && ws.capabilities.isSome &&
    ws.groups.length ≤ 1 &&
    snapshot.workspaces.all (fun (other, candidate) =>
      id == other || compatibleCoordinates ws candidate)

structure Data where
  managers : Id → Option Manager := fun _ => none
  groups : List (Id × Group) := []
  workspaces : List (Id × Workspace) := []
  published : Id → {snapshot : Snapshot // snapshot.valid = true} := fun _ => ⟨{}, rfl⟩

abbrev WWorld := World Data
abbrev WState := State Data

def store (entries : List (Id × α)) (id : Id) (value : α) : List (Id × α) :=
  (id, value) :: entries.filter (fun entry => entry.1 != id)

def putManager (w : WWorld) (id : Id) (manager : Option Manager) : WWorld :=
  w.withData {w.data with managers := fun other => if other = id then manager else w.data.managers other}

def putGroup (w : WWorld) (id : Id) (group : Group) : WWorld :=
  w.withData {w.data with groups := store w.data.groups id group}

def putWorkspace (w : WWorld) (id : Id) (ws : Workspace) : WWorld :=
  w.withData {w.data with workspaces := store w.data.workspaces id ws}

def pendingSnapshot (w : WWorld) (manager : Id) : Snapshot :=
  ⟨w.data.groups.filter (fun (_, group) => group.manager == manager && !group.removed),
   w.data.workspaces.filter (fun (_, ws) => ws.manager == manager && !ws.removed)⟩

def publish (w : WWorld) (manager : Id) : WWorld :=
  let snapshot := pendingSnapshot w manager
  if valid : snapshot.valid = true then
    w.withData {w.data with published := fun other =>
      if other = manager then ⟨snapshot, valid⟩ else w.data.published other}
  else w

def enqueue (w : WWorld) (manager : Id) (command : Intent) : WWorld :=
  match w.data.managers manager with
  | some m => putManager w manager (some {m with commands := m.commands ++ [command]})
  | none => w

def Manager.commit (manager : Manager) : Manager :=
  {manager with commands := [], lastCommit := manager.commands}

private def xmlPath := "wayland-protocols/staging/ext-workspace/ext-workspace-v1.xml"

def anchor (interface element quote : String) : XmlAnchor :=
  ⟨xmlPath, interface, element, quote⟩

def liveAs (w : WWorld) (id : Id) (interface : String) : Bool :=
  w.liveRecipient ⟨id, interface, "", []⟩

def bindManager : Clause (WWorld × Id × Nat) (Decision Data) where
  id := "ext_workspace_manager_v1.bind.create"
  xml := anchor managerIface "description"
    "After a client binds the ext_workspace_manager_v1, each workspace will be sent via the workspace event."
  phase := .receiver
  guard := Guard.ofDecidable (fun (w, id, version) => w.fresh id = true ∧
    0 < version ∧ version ≤ Wire.ext_workspace_manager_v1.version)
  effect := fun (w, id, _) => .accept (putManager (w.put id (.foreign managerIface)) id (some {}))

def commit : Clause (WWorld × Id × Manager) (Decision Data) where
  id := "ext_workspace_manager_v1.commit.apply_batch"
  xml := anchor managerIface "request/commit"
    "The compositor must process a series of requests preceding a commit request atomically."
  phase := .state
  guard := Guard.ofBool (fun (_, _, manager) => !manager.stopping)
  effect := fun (w, id, manager) => .accept (putManager w id (some manager.commit))

def stop : Clause (WWorld × Id × Manager) (Decision Data) where
  id := "ext_workspace_manager_v1.stop.request_finished"
  xml := anchor managerIface "request/stop"
    "However the compositor may emit further workspace events, until the finished event is emitted."
  phase := .state
  guard := Guard.ofBool (fun (_, _, manager) => !manager.stopping)
  effect := fun (w, id, manager) => .accept (putManager w id (some {manager with stopping := true}))
    [{messages := [⟨id, managerIface, "finished", []⟩], description := "workspace manager finished"}]

def afterStop : Clause (WWorld × Id × Manager) (Decision Data) where
  id := "ext_workspace_manager_v1.stop.invalid_object"
  xml := anchor managerIface "request/stop"
    "The client must not send any requests after this one, doing so will raise a wl_display invalid_object error."
  phase := .state
  guard := Guard.ofBool (fun (_, _, manager) => manager.stopping)
  effect _ := badObject

def groupDestroy : Clause (WWorld × Id) (Decision Data) where
  id := "ext_workspace_group_handle_v1.destroy.retire"
  xml := anchor groupIface "request/destroy" "Destroys the ext_workspace_group_handle_v1 object."
  phase := .state
  guard := Guard.ofBool (fun (w, id) => (w.data.groups.lookup id).isSome)
  effect := fun (w, id) =>
    .accept ((w.kill id).withData {w.data with
      groups := w.data.groups.filter (fun entry => entry.1 != id)
      workspaces := w.data.workspaces.map (fun (key, ws) =>
        (key, {ws with groups := ws.groups.filter (· != id)}))})

def workspaceDestroy : Clause (WWorld × Id) (Decision Data) where
  id := "ext_workspace_handle_v1.destroy.retire"
  xml := anchor workspaceIface "request/destroy" "Destroys the ext_workspace_handle_v1 object."
  phase := .state
  guard := Guard.ofBool (fun (w, id) => (w.data.workspaces.lookup id).isSome)
  effect := fun (w, id) =>
    .accept ((w.kill id).withData {w.data with workspaces := w.data.workspaces.filter (fun e => e.1 != id)})

structure Command where
  world : WWorld
  manager : Id
  removed : Bool
  capabilities : Option Nat
  intent : Intent

def Intent.supported (intent : Intent) (capabilities : Nat) : Bool :=
  let bit := match intent with
    | .create .. | .activate .. => 0
    | .deactivate .. => 1
    | .remove .. => 2
    | .assign .. => 3
  capabilities.testBit bit

def Command.admitted (c : Command) : Bool := c.capabilities.all c.intent.supported

def groupInert : Clause Command (Decision Data) where
  id := "ext_workspace_group_handle_v1.removed.ignore"
  xml := anchor groupIface "event/removed" "Any requests will be ignored except the destroy request."
  phase := .state
  guard := Guard.ofBool (·.removed)
  effect c := .accept c.world

def workspaceInert : Clause Command (Decision Data) where
  id := "ext_workspace_handle_v1.removed.ignore"
  xml := anchor workspaceIface "event/removed" "Any requests will be ignored except the destroy request."
  phase := .state
  guard := Guard.ofBool (·.removed)
  effect c := .accept c.world

def groupUnsupported : Clause Command (Decision Data) where
  id := "ext_workspace_group_handle_v1.capabilities.ignore_unsupported"
  xml := anchor groupIface "event/capabilities" "The compositor will ignore requests it doesn't support."
  phase := .state
  guard := Guard.ofBool (fun c => !c.admitted)
  effect c := .accept c.world

def workspaceUnsupported : Clause Command (Decision Data) where
  id := "ext_workspace_handle_v1.capabilities.ignore_unsupported"
  xml := anchor workspaceIface "event/capabilities" "The compositor will ignore requests it doesn't support."
  phase := .state
  guard := Guard.ofBool (fun c => !c.admitted)
  effect c := .accept c.world

def canQueue (c : Command) : Bool :=
  !c.removed && c.admitted && (c.world.data.managers c.manager).isSome

def stageCreate : Clause Command (Decision Data) where
  id := "ext_workspace_group_handle_v1.create_workspace.stage"
  xml := anchor groupIface "request/create_workspace"
    "Request that the compositor create a new workspace with the given name and assign it to this group."
  phase := .state
  guard := Guard.ofBool (fun c => canQueue c && match c.intent with | .create .. => true | _ => false)
  effect c := .accept (enqueue c.world c.manager c.intent)

def stageActivate : Clause Command (Decision Data) where
  id := "ext_workspace_handle_v1.activate.stage"
  xml := anchor workspaceIface "request/activate" "Request that this workspace be activated."
  phase := .state
  guard := Guard.ofBool (fun c => canQueue c && match c.intent with | .activate .. => true | _ => false)
  effect c := .accept (enqueue c.world c.manager c.intent)

def stageDeactivate : Clause Command (Decision Data) where
  id := "ext_workspace_handle_v1.deactivate.stage"
  xml := anchor workspaceIface "request/deactivate" "Request that this workspace be deactivated."
  phase := .state
  guard := Guard.ofBool (fun c => canQueue c && match c.intent with | .deactivate .. => true | _ => false)
  effect c := .accept (enqueue c.world c.manager c.intent)

def stageRemove : Clause Command (Decision Data) where
  id := "ext_workspace_handle_v1.remove.stage"
  xml := anchor workspaceIface "request/remove" "Request that this workspace be removed."
  phase := .state
  guard := Guard.ofBool (fun c => canQueue c && match c.intent with | .remove .. => true | _ => false)
  effect c := .accept (enqueue c.world c.manager c.intent)

def stageAssign : Clause Command (Decision Data) where
  id := "ext_workspace_handle_v1.assign.stage"
  xml := anchor workspaceIface "request/assign" "Requests that this workspace is assigned to the given workspace group."
  phase := .state
  guard := Guard.ofBool (fun c => canQueue c && match c.intent with
    | .assign _ group => (c.world.data.groups.lookup group).any (!·.removed)
    | _ => false)
  effect c := .accept (enqueue c.world c.manager c.intent)

inductive Op where
  | commit | stop
  | create (name : String)
  | activate | deactivate | remove | assign (group : Id)
  deriving Repr

def Op.intent (id : Id) : Op → Option Intent
  | .create name => some (.create id name)
  | .activate => some (.activate id)
  | .deactivate => some (.deactivate id)
  | .remove => some (.remove id)
  | .assign group => some (.assign id group)
  | .commit | .stop => none

def groupCommands : List (Clause Command (Decision Data)) :=
  [groupInert, groupUnsupported, stageCreate]

def workspaceCommands : List (Clause Command (Decision Data)) :=
  [workspaceInert, workspaceUnsupported, stageActivate, stageDeactivate, stageRemove, stageAssign]

def selectCommand (clauses : List (Clause Command (Decision Data))) (c : Command) : Decision Data :=
  let active := Clause.active clauses .state [] c
  match active with
  | [] => .gap {name := "workspace.commandDestination"}
  | first :: _ => (first.effect c).withClauses (active.map (·.id))

def requireClause (clause : Clause α (Decision Data)) (c : α) : Decision Data :=
  if clause.test c then Decision.ofClause clause c else badObject

def rules : Rules Data Op := fun s id obj action => do
  let w := s.world
  let iface := obj.iface
  if iface == managerIface then
    if let .core (.bind _ version) := action then
      return requireClause bindManager (w, id, version)
    let m ← w.data.managers id
    match action with
    | .protocol .commit =>
      return requireClause (if afterStop.test (w, id, m) then afterStop else commit) (w, id, m)
    | .protocol .stop =>
      return requireClause (if afterStop.test (w, id, m) then afterStop else stop) (w, id, m)
    | _ => return badMethod
  else if iface == groupIface then
    let group ← w.data.groups.lookup id
    match action with
    | .core .destroy => return requireClause groupDestroy (w, id)
    | .protocol (.create name) =>
      return selectCommand groupCommands ⟨w, group.manager, group.removed, group.capabilities, .create id name⟩
    | _ => return badMethod
  else if iface == workspaceIface then
    let ws ← w.data.workspaces.lookup id
    match action with
    | .core .destroy => return requireClause workspaceDestroy (w, id)
    | .protocol op =>
      let intent ← op.intent id
      if let .create .. := intent then return badMethod
      if let .assign _ target := intent then
        if !liveAs w target groupIface then return badObject
      return selectCommand workspaceCommands ⟨w, ws.manager, ws.removed, ws.capabilities, intent⟩
    | _ => return badMethod
  else none

def announceGroup : Clause (WWorld × Id × Id) WWorld where
  id := "ext_workspace_manager_v1.workspace_group.announce"
  xml := anchor managerIface "event/workspace_group"
    "This event is emitted whenever a new workspace group has been created."
  phase := .effect
  guard := Guard.ofBool (fun (w, manager, id) => (w.data.managers manager).isSome && w.fresh id)
  effect := fun (w, manager, id) => putGroup (w.put id (.foreign groupIface)) id {manager}

def announceWorkspace : Clause (WWorld × Id × Id) WWorld where
  id := "ext_workspace_manager_v1.workspace.announce_unassigned"
  xml := anchor managerIface "event/workspace" "Workspaces start off unassigned to any workspace group."
  phase := .effect
  guard := Guard.ofBool (fun (w, manager, id) => (w.data.managers manager).isSome && w.fresh id)
  effect := fun (w, manager, id) => putWorkspace (w.put id (.foreign workspaceIface)) id {manager}

def done : Clause (WWorld × Id) WWorld where
  id := "ext_workspace_manager_v1.done.publish"
  xml := anchor managerIface "event/done"
    "This event is sent after all changes in all workspaces and workspace groups have been sent."
  phase := .effect
  guard := Guard.ofBool (fun (w, manager) =>
    (w.data.managers manager).isSome && (pendingSnapshot w manager).valid)
  effect := fun (w, manager) => publish w manager

def finished : Clause (WWorld × Id) WWorld where
  id := "ext_workspace_manager_v1.finished.retire"
  xml := anchor managerIface "event/finished" "The server will destroy the object immediately after sending this request."
  phase := .effect
  guard := Guard.ofBool (fun (w, manager) => (w.data.managers manager).isSome)
  effect := fun (w, manager) => putManager (w.kill manager) manager none

def groupCapabilities : Clause (WWorld × Id × Group × Nat) WWorld where
  id := "ext_workspace_group_handle_v1.capabilities.replace"
  xml := anchor groupIface "event/capabilities"
    "Compositors must send this event once after creation of an ext_workspace_group_handle_v1."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, group, _) => !group.removed)
  effect := fun (w, id, group, mask) => putGroup w id {group with capabilities := some mask}

def outputEnter : Clause (WWorld × Id × Group × Id) WWorld where
  id := "ext_workspace_group_handle_v1.output_enter.add"
  xml := anchor groupIface "event/output_enter"
    "This event is emitted whenever an output is assigned to the workspace group or a new `wl_output` object is bound by the client, which was already assigned to this workspace_group."
  phase := .effect
  guard := Guard.ofBool (fun (w, _, group, output) => !group.removed && liveAs w output "wl_output")
  effect := fun (w, id, group, output) =>
    putGroup w id {group with outputs := output :: group.outputs.filter (· != output)}

def outputLeave : Clause (WWorld × Id × Group × Id) WWorld where
  id := "ext_workspace_group_handle_v1.output_leave.remove"
  xml := anchor groupIface "event/output_leave" "This event is emitted whenever an output is removed from the workspace group."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, group, output) => !group.removed && group.outputs.contains output)
  effect := fun (w, id, group, output) => putGroup w id {group with outputs := group.outputs.filter (· != output)}

def Workspace.enter (ws : Workspace) (group : Id) : Workspace :=
  {ws with groups := group :: ws.groups.filter (· != group)}

def Workspace.leave (ws : Workspace) (group : Id) : Workspace :=
  {ws with groups := ws.groups.filter (· != group)}

def workspaceEnter : Clause (WWorld × Id × Group × Id × Workspace) WWorld where
  id := "ext_workspace_group_handle_v1.workspace_enter.add"
  xml := anchor groupIface "event/workspace_enter"
    "A workspace may only ever be assigned to a single group at a single point in time, but can be re-assigned during its lifetime."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, group, _, ws) => !group.removed && !ws.removed && group.manager == ws.manager)
  effect := fun (w, group, _, workspace, ws) => putWorkspace w workspace (ws.enter group)

def workspaceLeave : Clause (WWorld × Id × Group × Id × Workspace) WWorld where
  id := "ext_workspace_group_handle_v1.workspace_leave.remove"
  xml := anchor groupIface "event/workspace_leave" "This event is emitted whenever a workspace is removed from this group."
  phase := .effect
  guard := Guard.ofBool (fun (_, id, group, _, ws) =>
    !group.removed && !ws.removed && group.manager == ws.manager && ws.groups.contains id)
  effect := fun (w, group, _, workspace, ws) => putWorkspace w workspace (ws.leave group)

def groupRemoved : Clause (WWorld × Id × Group) WWorld where
  id := "ext_workspace_group_handle_v1.removed.make_inert"
  xml := anchor groupIface "event/removed"
    "The compositor must remove all workspaces belonging to a workspace group via a workspace_leave event before removing the workspace group."
  phase := .effect
  guard := Guard.ofBool (fun (w, id, group) =>
    !group.removed && !w.data.workspaces.any (fun (_, ws) => ws.groups.contains id))
  effect := fun (w, id, group) => putGroup w id {group with removed := true}

def stableId : Clause (WWorld × Id × Workspace × Option String) WWorld where
  id := "ext_workspace_handle_v1.id.assign_once"
  xml := anchor workspaceIface "event/id"
    "An id will never change during the lifetime of the `ext_workspace_handle_v1` and is guaranteed to be unique during its lifetime."
  phase := .effect
  guard := Guard.ofBool (fun (w, id, ws, value) => !ws.removed && ws.stableId.isNone &&
    value.all (fun name => !w.data.workspaces.any (fun (other, candidate) =>
      other != id && candidate.manager == ws.manager && !candidate.removed &&
      candidate.stableId == some (some name))))
  effect := fun (w, id, ws, value) => putWorkspace w id {ws with stableId := some value}

def workspaceName : Clause (WWorld × Id × Workspace × String) WWorld where
  id := "ext_workspace_handle_v1.name.replace"
  xml := anchor workspaceIface "event/name"
    "This event is emitted immediately after the ext_workspace_handle_v1 is created and whenever the name of the workspace changes."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, ws, _) => !ws.removed)
  effect := fun (w, id, ws, name) => putWorkspace w id {ws with name := some name}

def coordinates : Clause (WWorld × Id × Workspace × Coordinates) WWorld where
  id := "ext_workspace_handle_v1.coordinates.replace"
  xml := anchor workspaceIface "event/coordinates"
    "Sending an empty array means that the compositor no longer orders the workspace geometrically."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, ws, _) => !ws.removed)
  effect := fun (w, id, ws, coords) => putWorkspace w id
    {ws with coordinates := if coords.count == 0 then none else some coords}

def workspaceState : Clause (WWorld × Id × Workspace × Nat) WWorld where
  id := "ext_workspace_handle_v1.state.replace"
  xml := anchor workspaceIface "event/state"
    "Missing states convey the opposite meaning, e.g. an unset active bit means the workspace is currently inactive."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, ws, _) => !ws.removed)
  effect := fun (w, id, ws, bits) => putWorkspace w id {ws with state := some bits}

def workspaceCapabilities : Clause (WWorld × Id × Workspace × Nat) WWorld where
  id := "ext_workspace_handle_v1.capabilities.replace"
  xml := anchor workspaceIface "event/capabilities"
    "When the capabilities change, compositors must send this event again."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, ws, _) => !ws.removed)
  effect := fun (w, id, ws, mask) => putWorkspace w id {ws with capabilities := some mask}

def workspaceRemoved : Clause (WWorld × Id × Workspace) WWorld where
  id := "ext_workspace_handle_v1.removed.make_inert"
  xml := anchor workspaceIface "event/removed"
    "The compositor must only remove a workspaces not currently belonging to any workspace_group."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, ws) => !ws.removed && ws.groups.isEmpty)
  effect := fun (w, id, ws) => putWorkspace w id {ws with removed := true}

inductive Seen where
  | announceGroup (manager group : Id)
  | announceWorkspace (manager workspace : Id)
  | done (manager : Id)
  | finished (manager : Id)
  | groupCapabilities (group : Id) (mask : Nat)
  | outputEnter (group output : Id)
  | outputLeave (group output : Id)
  | workspaceEnter (group workspace : Id)
  | workspaceLeave (group workspace : Id)
  | groupRemoved (group : Id)
  | stableId (workspace : Id) (value : Option String)
  | name (workspace : Id) (value : String)
  | coordinates (workspace : Id) (value : Coordinates)
  | state (workspace : Id) (bits : Nat)
  | workspaceCapabilities (workspace : Id) (mask : Nat)
  | workspaceRemoved (workspace : Id)

def observeClause (c : Clause α WWorld) (ctx : α) : Except String (WWorld × String) :=
  if c.test ctx then .ok (c.effect ctx, c.id) else .error c.id

def groupEntry (w : WWorld) (id : Id) : Except String Group :=
  if liveAs w id groupIface then
    match w.data.groups.lookup id with
    | some group => .ok group
    | none => .error "workspace.group.unprovenReceiver"
  else .error "workspace.group.unprovenReceiver"

def workspaceEntry (w : WWorld) (id : Id) : Except String Workspace :=
  if liveAs w id workspaceIface then
    match w.data.workspaces.lookup id with
    | some ws => .ok ws
    | none => .error "workspace.handle.unprovenReceiver"
  else .error "workspace.handle.unprovenReceiver"

def observe (w : WWorld) : Seen → Except String (WWorld × String)
  | .announceGroup manager id => observeClause announceGroup (w, manager, id)
  | .announceWorkspace manager id => observeClause announceWorkspace (w, manager, id)
  | .done id => observeClause done (w, id)
  | .finished id => observeClause finished (w, id)
  | .groupCapabilities id mask => do
    observeClause groupCapabilities (w, id, ← groupEntry w id, mask)
  | .outputEnter id output => do
    observeClause outputEnter (w, id, ← groupEntry w id, output)
  | .outputLeave id output => do
    observeClause outputLeave (w, id, ← groupEntry w id, output)
  | .workspaceEnter group id => do
    observeClause workspaceEnter (w, group, ← groupEntry w group, id, ← workspaceEntry w id)
  | .workspaceLeave group id => do
    observeClause workspaceLeave (w, group, ← groupEntry w group, id, ← workspaceEntry w id)
  | .groupRemoved id => do
    observeClause groupRemoved (w, id, ← groupEntry w id)
  | .stableId id value => do
    observeClause stableId (w, id, ← workspaceEntry w id, value)
  | .name id value => do
    observeClause workspaceName (w, id, ← workspaceEntry w id, value)
  | .coordinates id value => do
    observeClause coordinates (w, id, ← workspaceEntry w id, value)
  | .state id bits => do
    observeClause workspaceState (w, id, ← workspaceEntry w id, bits)
  | .workspaceCapabilities id mask => do
    observeClause workspaceCapabilities (w, id, ← workspaceEntry w id, mask)
  | .workspaceRemoved id => do
    observeClause workspaceRemoved (w, id, ← workspaceEntry w id)

end Wayland.Workspace
