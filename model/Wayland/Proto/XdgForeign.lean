import Wayland.Core
import Wayland.Wire.XdgForeign

namespace Wayland.XdgForeign

inductive Revision where
  | v1 | v2
  deriving BEq, DecidableEq, Repr

def Revision.path : Revision → String
  | .v1 => "wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v1.xml"
  | .v2 => "wayland-protocols/unstable/xdg-foreign/xdg-foreign-unstable-v2.xml"

def Revision.exporter : Revision → String
  | .v1 => "zxdg_exporter_v1"
  | .v2 => "zxdg_exporter_v2"

def Revision.importer : Revision → String
  | .v1 => "zxdg_importer_v1"
  | .v2 => "zxdg_importer_v2"

def Revision.exported : Revision → String
  | .v1 => "zxdg_exported_v1"
  | .v2 => "zxdg_exported_v2"

def Revision.imported : Revision → String
  | .v1 => "zxdg_imported_v1"
  | .v2 => "zxdg_imported_v2"

def Revision.exportRequest : Revision → String
  | .v1 => "export"
  | .v2 => "export_toplevel"

def Revision.importRequest : Revision → String
  | .v1 => "import"
  | .v2 => "import_toplevel"

def revisions : List Revision := [.v1, .v2]

def interfaces : List String :=
  revisions.flatMap fun v => [v.exporter, v.importer, v.exported, v.imported]

structure Exported where
  surface : Id
  handle : Option String := none

-- External handles are opaque. Absence in the local handle table does not
-- establish that another client did not export the string.
inductive Origin where
  | localExport (id : Id)
  | externalExport
  | unavailable
  deriving BEq, DecidableEq, Repr

structure Imported where
  origin : Origin
  notified : Bool := false

structure Relationship where
  owner : Id
  childRole : Id

structure Data where
  exports : Id → Option Exported := fun _ => none
  imports : Id → Option Imported := fun _ => none
  handles : Revision → String → Option Id := fun _ _ => none
  parents : Id → Option Relationship := fun _ => none
  retired : Id → Bool := fun _ => false
  parentUpdates : Nat := 0

abbrev ForeignState := State Data
abbrev ForeignWorld := World Data
abbrev ForeignDecision := Decision Data

def replace (old : Id → α) (atId : Id) (value : α) : Id → α :=
  fun id => if id = atId then value else old id

def Data.putExport (d : Data) (id : Id) (value : Option Exported) : Data :=
  {d with exports := replace d.exports id value}

def Data.putImport (d : Data) (id : Id) (value : Option Imported) : Data :=
  {d with imports := replace d.imports id value}

def Data.receiveHandle (d : Data) (version : Revision) (id : Id)
    (exported : Exported) (handle : String) : Data :=
  {d.putExport id (some {exported with handle := some handle}) with
    handles := fun v h => if v = version ∧ h = handle then some id else d.handles v h}

def Data.retire (d : Data) (id : Id) : Data :=
  {d with retired := replace d.retired id true}

def Data.exportAvailable (d : Data) (id : Id) : Bool :=
  (d.exports id).any (fun exported => !d.retired exported.surface)

def Data.importAvailable (d : Data) (id : Id) : Bool :=
  (d.imports id).any fun imported =>
    !imported.notified && match imported.origin with
      | .localExport exported => d.exportAvailable exported
      | .externalExport => true
      | .unavailable => false

def Data.setParent (d : Data) (child role owner : Id) : Data :=
  {d with parents := replace d.parents child (some ⟨owner, role⟩)
          parentUpdates := d.parentUpdates + 1}

def Data.parentRelation (d : Data) (child : Id) : Option Relationship :=
  (d.parents child).filter fun link =>
    !d.retired child && !d.retired link.childRole && d.importAvailable link.owner

private def Data.localParent (d : Data) (child : Id) : Option Id := do
  let link ← d.parentRelation child
  let imported ← d.imports link.owner
  let .localExport exported := imported.origin | none
  return (← d.exports exported).surface

-- Check known local edges only. The number of successful assignments bounds
-- the number of stored outgoing edges even after replacement and retirement.
def Data.reaches (d : Data) (target : Id) : Nat → Id → Bool
  | 0, current => current == target
  | fuel + 1, current =>
    current == target || (d.localParent current).any (d.reaches target fuel)

def Data.allowedOrigins (d : Data) (v : Revision) (handle : String) : List Origin :=
  match (d.handles v handle).filter d.exportAvailable with
  | some id => [.localExport id]
  | none => [.externalExport, .unavailable]

def Data.notifyDestroyed (d : Data) (id : Id) : Data :=
  match d.imports id with
  | none => d
  | some imported => d.putImport id (some {imported with notified := true})

inductive SurfaceClass where
  | toplevel (role : Id)
  | xdgBase
  | roleRetired
  | other
  deriving BEq, DecidableEq, Repr

def SurfaceClass.isRetired : SurfaceClass → Bool
  | .roleRetired => true
  | _ => false

def surfaceClass (s : ForeignState) (surface : Id) (wl : Surface) : SurfaceClass :=
  if s.roles surface == some "xdg_toplevel" then
    match wl.roleObject with
    | some role =>
      if (s.world.get role).any (fun obj => obj.iface == "xdg_toplevel") then .toplevel role
      else .roleRetired
    | none => .roleRetired
  else if wl.roleReservation.any (fun r => r.allowed.contains "xdg_toplevel") then
    .xdgBase
  else .other

def SurfaceClass.canExport (c : SurfaceClass) : Revision → Bool
  | .v1 => match c with | .toplevel _ | .xdgBase => true | _ => false
  | .v2 => match c with | .toplevel _ => true | _ => false

-- XDG Foreign v1 refers to xdg_surface.set_parent. That method belongs to
-- XDG Shell v5's desktop-window role, before xdg_surface became a base object.
def legacyExportScopeOpen : Revision → SurfaceClass → Bool
  | .v1, .xdgBase => true
  | _, _ => false

inductive ExportScope where
  | currentBase
  | legacyRole
  deriving Repr

inductive Op where
  | exportSurface (newId surface : Id) (scope : ExportScope)
  | importHandle (newId : Id) (handle : String) (origin : Origin)
  | setParentOf (child : Id)
  deriving Repr

private def anchor (v : Revision) (intf element quote : String) : XmlAnchor :=
  ⟨v.path, intf, element, quote⟩

private def gap (name : String) : ForeignDecision :=
  .gap {name := name}

structure ExportRequest where
  world : ForeignWorld
  receiver : Id
  newId : Id
  surface : Id
  surfaceType : SurfaceClass

def exportGood (v : Revision) : Clause ExportRequest ForeignDecision where
  id := v.exporter ++ "." ++ v.exportRequest ++ ".create"
  xml := anchor v v.exporter ("request/" ++ v.exportRequest ++ "/description")
    "When called, a new xdg_exported object will be created and xdg_exported.handle will be sent immediately."
  phase := .state
  guard := Guard.ofBool (fun c => c.surfaceType.canExport v)
  effect c :=
    let world := c.world.put c.newId (.foreign v.exported)
    let data := world.data.putExport c.newId (some ⟨c.surface, none⟩)
    .accept (world.withData data) [⟨[⟨c.newId, v.exported, "handle", []⟩], none, "exported surface handle"⟩]

def exportBadV1 : Clause ExportRequest ForeignDecision where
  id := "zxdg_exporter_v1.export.invalid_surface"
  xml := anchor .v1 Revision.v1.exporter "request/export/description"
    "Only xdg_surface surfaces may be exported."
  phase := .state
  guard := Guard.ofBool (fun c => c.surfaceType == .other)
  effect _ := gap "xdgForeign.v1ExportErrorUnspecified"

def exportBadV2 : Clause ExportRequest ForeignDecision where
  id := "zxdg_exporter_v2.export_toplevel.invalid_surface"
  xml := anchor .v2 Revision.v2.exporter "request/export_toplevel/description"
    "Only xdg_toplevel equivalent surfaces may be exported, otherwise an invalid_surface protocol error is sent."
  phase := .state
  guard := Guard.ofBool (fun c => !c.surfaceType.canExport .v2 && !c.surfaceType.isRetired)
  effect c := err c.receiver Revision.v2.exporter Wire.zxdg_exporter_v2.Enum_error.invalid_surface.value

def exportRetired (v : Revision) : Clause ExportRequest ForeignDecision where
  id := v.exporter ++ "." ++ v.exportRequest ++ ".retired_role"
  xml := match v with
    | .v1 => exportBadV1.xml
    | .v2 => exportBadV2.xml
  phase := .state
  guard := Guard.ofBool (fun c => c.surfaceType.isRetired)
  effect _ := gap "xdgForeign.retiredExportRole"

def exportClauses : Revision → List (Clause ExportRequest ForeignDecision)
  | .v1 => [exportGood .v1, exportBadV1, exportRetired .v1]
  | .v2 => [exportGood .v2, exportBadV2, exportRetired .v2]

structure ImportRequest where
  world : ForeignWorld
  newId : Id
  handle : String
  origin : Origin

def importNew (v : Revision) : Clause ImportRequest ForeignDecision where
  id := v.importer ++ "." ++ v.importRequest ++ ".create"
  xml := anchor v v.importer ("request/" ++ v.importRequest ++ "/description")
    "When called, a new xdg_imported object will be created."
  phase := .state
  guard := Guard.ofBool (fun c => (c.world.data.allowedOrigins v c.handle).contains c.origin)
  effect c :=
    let world := c.world.put c.newId (.foreign v.imported)
    .accept (world.withData (world.data.putImport c.newId (some ⟨c.origin, false⟩)))

structure ParentRequest where
  world : ForeignWorld
  receiver : Id
  child : Id
  surfaceType : SurfaceClass

def ParentRequest.canSet (c : ParentRequest) : Bool :=
  c.world.data.importAvailable c.receiver

def ParentRequest.cycle (c : ParentRequest) : Bool :=
  let d := c.world.data
  (do
    let .localExport exported := (← d.imports c.receiver).origin | none
    let parent ← d.exports exported
    return d.reaches c.child d.parentUpdates parent.surface).getD false

def parentAnchor (v : Revision) : XmlAnchor :=
  anchor v v.imported "request/set_parent_of/description"
    (match v with
     | .v1 => "The passed surface must be a toplevel xdg_surface."
     | .v2 => "The passed surface must be an xdg_toplevel equivalent, otherwise an invalid_surface protocol error is sent.")

def parentBad (v : Revision) : Clause ParentRequest ForeignDecision where
  id := v.imported ++ ".set_parent_of.invalid_surface"
  xml := parentAnchor v
  phase := .state
  guard := Guard.ofBool (fun c => !c.surfaceType.canExport .v2 && !c.surfaceType.isRetired)
  effect c := match v with
    | .v1 => gap "xdgForeign.v1ParentErrorUnspecified"
    | .v2 => err c.receiver v.imported Wire.zxdg_imported_v2.Enum_error.invalid_surface.value

def parentUnavailable (v : Revision) : Clause ParentRequest ForeignDecision where
  id := v.imported ++ ".set_parent_of.unavailable"
  xml := anchor v v.imported "event/destroyed/description"
    "The imported surface handle has been destroyed and any relationship set up has been invalidated."
  phase := .state
  guard := Guard.ofBool (fun c => !c.canSet)
  effect _ := gap "xdgForeign.parentAfterInvalidation"

def parentRetired (v : Revision) : Clause ParentRequest ForeignDecision where
  id := v.imported ++ ".set_parent_of.retired_role"
  xml := parentAnchor v
  phase := .state
  guard := Guard.ofBool (fun c => c.surfaceType.isRetired)
  effect _ := gap "xdgForeign.retiredChildRole"

def parentCycle (v : Revision) : Clause ParentRequest ForeignDecision where
  id := v.imported ++ ".set_parent_of.cycle"
  xml := anchor v v.imported "request/set_parent_of/description"
    (match v with
     | .v1 => "Calling this function sets up a surface to surface relation with the same stacking and positioning semantics as xdg_surface.set_parent."
     | .v2 => "Calling this function sets up a surface to surface relation with the same stacking and positioning semantics as xdg_toplevel.set_parent.")
  phase := .state
  guard := Guard.ofBool (fun c => c.surfaceType.canExport .v2 && c.canSet && c.cycle)
  effect _ := gap "xdgForeign.cyclicParent"

def parentGood (v : Revision) : Clause ParentRequest ForeignDecision where
  id := v.imported ++ ".set_parent_of.assign"
  xml := anchor v v.imported "request/set_parent_of/description"
    "Set the imported surface as the parent of some surface of the client."
  phase := .state
  guard := Guard.ofBool (fun c => c.surfaceType.canExport .v2 && c.canSet && !c.cycle)
  effect c := match c.surfaceType with
    | .toplevel role =>
      .accept (c.world.withData (c.world.data.setParent c.child role c.receiver))
    | _ => badObject

def parentClauses (v : Revision) : List (Clause ParentRequest ForeignDecision) :=
  [parentBad v, parentUnavailable v, parentRetired v, parentCycle v, parentGood v]

def decideParent (v : Revision) (c : ParentRequest) : ForeignDecision :=
  match Clause.active (parentClauses v) .state [] c with
  | [] => badMethod
  | [clause] => Decision.ofClause clause c
  | clauses =>
    (gap "xdgForeign.parentPrecedence").withClauses (clauses.map (·.id))

inductive ResourceKind where
  | exporter | importer | exported | imported
  deriving BEq, DecidableEq, Repr

def ResourceKind.interface (v : Revision) : ResourceKind → String
  | .exporter => v.exporter
  | .importer => v.importer
  | .exported => v.exported
  | .imported => v.imported

def findResource (iface : String) : Option (Revision × ResourceKind) :=
  revisions.findSome? fun v =>
    [.exporter, .importer, .exported, .imported].findSome? fun kind =>
      if kind.interface v == iface then some (v, kind) else none

def destroyResource (v : Revision) (kind : ResourceKind) :
    Clause (ForeignWorld × Id) ForeignDecision where
  id := kind.interface v ++ ".destroy.retire"
  xml := anchor v (kind.interface v) "request/destroy/description"
    (match kind with
     | .exporter => "Notify the compositor that the xdg_exporter object will no longer be used."
     | .importer => "Notify the compositor that the xdg_importer object will no longer be used."
     | .exported => "Revoke the previously exported surface."
     | .imported => "Any relationship that may have been set up will at this point be invalidated.")
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c :=
    let (w, id) := c
    let data := match kind with
      | .exported => w.data.putExport id none
      | .imported => w.data.putImport id none
      | _ => w.data
    .accept ((w.kill id).withData data)

def rules : Rules Data Op := fun s id obj action => do
  let (v, kind) ← findResource obj.iface
  let w := s.world
  match kind, action with
  | .exporter, .protocol (.exportSurface newId surface scope) =>
    if !w.fresh newId then return badObject
    let some wl := w.surface surface | return badObject
    let c := ⟨w, id, newId, surface, surfaceClass s surface wl⟩
    match scope with
    | .currentBase =>
      let chosen := (Clause.active (exportClauses v) .state [] c).head?
      return (chosen.map (Decision.ofClause · c)).getD badMethod
    | .legacyRole =>
      return if legacyExportScopeOpen v c.surfaceType then
        .gap {name := "xdgForeign.v1ExportSurfaceMeaning"}
      else badMethod
  | .importer, .protocol (.importHandle newId handle origin) =>
    if !w.fresh newId then return badObject
    let c := ⟨w, newId, handle, origin⟩
    let clause := importNew v
    return if clause.test c then Decision.ofClause clause c else badMethod
  | .imported, .protocol (.setParentOf child) =>
    let some wl := w.surface child | return badObject
    return decideParent v ⟨w, id, child, surfaceClass s child wl⟩
  | _, .core .destroy =>
    return Decision.ofClause (destroyResource v kind) (w, id)
  | _, _ => none

inductive ServerEvent where
  | handle (version : Revision) (exportId : Id) (value : String)
  | destroyed (version : Revision) (importId : Id)
  deriving Repr

def handleEvent (v : Revision) :
    Clause (Data × Id × Exported × String) Data where
  id := v.exported ++ ".handle.receive"
  xml := anchor v v.exported "event/handle/description"
    "The handle event contains the unique handle of this exported surface reference."
  phase := .effect
  guard := Guard.ofBool (fun (d, _, exported, handle) =>
    exported.handle.isNone && (d.handles v handle).all (!d.exportAvailable ·))
  effect c :=
    let (d, id, exported, handle) := c
    d.receiveHandle v id exported handle

def destroyedEvent (v : Revision) : Clause (Data × Id × Imported) Data where
  id := v.imported ++ ".destroyed.invalidate"
  xml := anchor v v.imported "event/destroyed/description"
    "The imported surface handle has been destroyed and any relationship set up has been invalidated."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, imported) => !imported.notified)
  effect c := c.1.notifyDestroyed c.2.1

def observe (d : Data) (event : ServerEvent) : Except String (Data × String) := do
  match event with
  | .handle v id handle =>
    let some exported := d.exports id | throw "xdgForeign.handleWithoutExport"
    let c := (d, id, exported, handle)
    let clause := handleEvent v
    if clause.test c then return (clause.effect c, clause.id)
    else throw "xdgForeign.duplicateHandle"
  | .destroyed v id =>
    let some imported := d.imports id | throw "xdgForeign.destroyedWithoutImport"
    let c := (d, id, imported)
    let clause := destroyedEvent v
    if clause.test c then return (clause.effect c, clause.id)
    else throw "xdgForeign.repeatedDestroyed"

end Wayland.XdgForeign
