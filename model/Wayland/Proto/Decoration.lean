import Wayland.Core
import Wayland.Wire.Decoration

namespace Wayland.Decoration

def xdgManager := "zxdg_decoration_manager_v1"
def xdgDecoration := "zxdg_toplevel_decoration_v1"
def kdeManager := "org_kde_kwin_server_decoration_manager"
def kdeDecoration := "org_kde_kwin_server_decoration"

def interfaces : List String := [xdgManager, xdgDecoration, kdeManager, kdeDecoration]

inductive Mode where
  | client | server
  deriving Repr, BEq, DecidableEq

def Mode.ofWire : Nat → Option Mode
  | 1 => some .client
  | 2 => some .server
  | _ => none

inductive Preference where
  | mode (value : Mode)
  | unset
  deriving Repr, BEq

structure Decoration where
  id : Id
  version : Nat
  configured : Bool := false
  preference : Option Preference := none
  deriving Repr

structure Toplevel where
  base : Id
  surface : Id
  initialCommit : Bool := false
  decoration : Option Decoration := none
  applied : Mode := .client
  pending : Option Mode := none
  latched : Mode := .client
  offered : List (Serial × Mode) := []
  acked : Option Mode := none
  deriving Repr

structure Legacy where
  surface : Id
  mode : Option Nat := none
  deriving Repr

structure Data where
  managerVersions : List (Id × Nat) := []
  bases : List (Id × Id) := []
  tops : List (Id × Toplevel) := []
  kdeDefault : Option Nat := none
  legacy : List (Id × Legacy) := []
  deriving Repr

inductive Op where
  | getToplevelDecoration (id top : Id)
  | setMode (mode : Nat)
  | unsetMode
  | createLegacy (id surface : Id)
  | requestMode (mode : Nat)
  deriving Repr

def topsPut (d : Data) (id : Id) (t : Toplevel) : Data :=
  {d with tops := (id, t) :: d.tops.filter (·.1 != id)}

private def topsUpdate (d : Data) (key : Id) (f : Toplevel → Toplevel) : Data :=
  match d.tops.lookup key with
  | some t => topsPut d key (f t)
  | none => d

def topByBase (d : Data) (base : Id) : Option (Id × Toplevel) :=
  d.tops.find? (·.2.base == base)

def topBySurface (d : Data) (surface : Id) : Option (Id × Toplevel) :=
  d.tops.find? (·.2.surface == surface)

def topByDecoration (d : Data) (id : Id) : Option (Id × Toplevel) :=
  d.tops.find? (fun (_, t) => t.decoration.any (·.id == id))

def currentDecoration (d : Data) (id : Id) : Option Decoration :=
  (topByDecoration d id).bind (·.2.decoration)

private def legacyPut (d : Data) (id : Id) (resource : Legacy) : Data :=
  {d with legacy := (id, resource) :: d.legacy.filter (·.1 != id)}

-- “If an xdg_toplevel_decoration was associated with the surface, then
-- destroyed without a surface commit, the previous decoration mode is retained.”
def Toplevel.create (t : Toplevel) (id : Id) (version : Nat) : Toplevel :=
  {t with decoration := some {id, version}}

-- “Switch back to a mode without any server-side decorations at the next
-- commit, unless a new xdg_toplevel_decoration is created for the surface first.”
def Toplevel.destroy (t : Toplevel) : Toplevel :=
  {t with decoration := none, pending := none, latched := t.applied, offered := [], acked := none}

-- “The configured state should not be applied immediately.”
def Toplevel.receiveDecoration (t : Toplevel) (mode : Mode) : Toplevel :=
  {t with
    decoration := t.decoration.map (fun d => {d with configured := true})
    pending := some mode}

-- “Clients must send an ack_configure in response to this event.”
-- xdg_surface.configure “is the last event in a configure sequence”
-- (xdg-shell.xml). Carry the latched mode through configure sequences that
-- update other surface state only.
def Toplevel.receiveConfigure (t : Toplevel) (serial : Serial) : Toplevel :=
  let mode := t.pending.getD t.latched
  {t with pending := none, latched := mode, offered := t.offered ++ [(serial, mode)]}

def consume (serial : Serial) : List (Serial × Mode) → Option (Mode × List (Serial × Mode))
  | [] => none
  | (candidate, mode) :: rest =>
    if candidate == serial then some (mode, rest) else consume serial rest

-- “The client must also acknowledge the configure when committing the new content.”
def Toplevel.ack (t : Toplevel) (serial : Serial) : Toplevel :=
  match consume serial t.offered with
  | some (mode, rest) => {t with acked := some mode, offered := rest}
  | none => t

def Toplevel.commit (t : Toplevel) (unmaps : Bool) : Toplevel :=
  if t.decoration.isNone then
    {t with applied := .client, latched := .client, initialCommit := !unmaps, offered := [], acked := none}
  else {t with applied := t.acked.getD t.applied, initialCommit := !unmaps, acked := none}

def trackBase (d : Data) (base surface : Id) : Data :=
  {d with bases := (base, surface) :: d.bases.filter (·.1 != base)}

def trackTop (d : Data) (top base : Id) : Data :=
  match d.bases.lookup base with
  | some surface => topsPut d top {base, surface}
  | none => d

def untrackTop (d : Data) (top : Id) : Data :=
  {d with tops := d.tops.filter (·.1 != top)}

def untrackBase (d : Data) (base : Id) : Data :=
  {d with bases := d.bases.filter (·.1 != base)}

def commitSurface (d : Data) (surface : Id) (unmaps : Bool) : Data :=
  match topBySurface d surface with
  | some (id, t) => topsPut d id (t.commit unmaps)
  | none => d

def ackSurface (d : Data) (base : Id) (serial : Serial) : Data :=
  match topByBase d base with
  | some (id, t) => topsPut d id (t.ack serial)
  | none => d

def configureSurface (d : Data) (base : Id) (serial : Serial) : Data :=
  match topByBase d base with
  | some (id, t) => topsPut d id (t.receiveConfigure serial)
  | none => d

def configureDecoration (d : Data) (decoration : Id) (mode : Mode) : Data :=
  match topByDecoration d decoration with
  | some (id, t) => topsPut d id (t.receiveDecoration mode)
  | none => d

open Wire.zxdg_toplevel_decoration_v1 in
def xdgError (id : Id) (e : Enum_error) : Decision Data :=
  err id xdgDecoration e.value

def bufferedVersionOne (version : Nat) (s : Surface) : Bool :=
  version == 1 && (s.buffer || s.pendingBuffer == some true)

private def xdg (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/xdg-decoration/xdg-decoration-unstable-v1.xml",
    iface, element, quote⟩

private def kde (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/server-decoration.xml", iface, element, quote⟩

private def gap (name : String) (requiresError := false) : Decision Data :=
  .gap {name := "decoration." ++ name, requiresError}

private def notice (id : Id) (iface name : String) (value : Option Nat := none) : Event :=
  {messages := [⟨id, iface, name, value.toList.map (fun v => (0, Lean.toJson v))⟩],
   description := iface ++ "." ++ name}

private def configureReply (id : Id) : Event :=
  {messages := [⟨id, "xdg_surface", "configure", []⟩],
   coalesce := some s!"decoration.configure.{id}",
   description := "decoration mode request xdg_surface.configure"}

def earlyBufferClause : Clause Decoration (Decision Data) where
  id := "zxdg_toplevel_decoration_v1.before_configure.unconfigured_buffer"
  xml := xdg xdgManager "request/get_toplevel_decoration/description"
    "any attempts by a client to attach or manipulate a buffer prior to the first xdg_toplevel_decoration.configure event must also be treated as errors."
  phase := .state
  guard := Guard.ofBool (fun d => d.version == 1 && !d.configured)
  effect d := xdgError d.id .unconfigured_buffer

def earlyBufferFault (d : Data) (surface : Id) : Option (Decision Data) := do
  let (_, top) ← topBySurface d surface
  let decoration ← top.decoration
  if earlyBufferClause.test decoration then some (Decision.ofClause earlyBufferClause decoration)
  else none

def orphanClause : Clause Decoration (Decision Data) where
  id := "zxdg_toplevel_decoration_v1.parent_destroy.orphaned"
  xml := xdg xdgDecoration "description"
    "The xdg_toplevel_decoration object must be destroyed before its xdg_toplevel."
  phase := .state
  guard := Guard.ofDecidable (fun _ => True)
  effect d := xdgError d.id .orphaned

def orphanFault (d : Data) (top : Id) : Option (Decision Data) := do
  let t ← d.tops.lookup top
  let decoration ← t.decoration
  return Decision.ofClause orphanClause decoration

structure Construction where
  world : World Data
  newId : Id
  topId : Id
  version : Nat
  top : Toplevel
  surface : Surface

def duplicateClause : Clause Construction (Decision Data) where
  id := "zxdg_decoration_manager_v1.get_toplevel_decoration.already_constructed"
  xml := xdg xdgDecoration "enum/error/entry/already_constructed"
    "xdg_toplevel already has a decoration object"
  phase := .state
  guard := Guard.ofBool (fun c => c.top.decoration.isSome)
  effect c := match c.top.decoration with
    | some existing => xdgError existing.id .already_constructed
    | none => badObject

def bufferedClause : Clause Construction (Decision Data) where
  id := "zxdg_decoration_manager_v1.get_toplevel_decoration.buffered_v1"
  xml := xdg xdgManager "request/get_toplevel_decoration/description"
    "For objects of version 1, creating an xdg_toplevel_decoration from an xdg_toplevel which has a buffer attached or committed is a client error"
  phase := .state
  guard := Guard.ofBool (fun c => bufferedVersionOne c.version c.surface)
  effect _ := gap "bufferedV1ConstructorRecipient" true

def createClause : Clause Construction (Decision Data) where
  id := "zxdg_decoration_manager_v1.get_toplevel_decoration.create"
  xml := xdg xdgManager "request/get_toplevel_decoration/description"
    "Create a new decoration object associated with the given toplevel."
  phase := .effect
  guard := Guard.ofBool (fun c => !duplicateClause.test c && !bufferedClause.test c)
  effect c := .accept ((c.world.put c.newId (.foreign xdgDecoration)).withData
    (topsPut c.world.data c.topId (c.top.create c.newId c.version)))

private def resolveOpenClauses (overlap : String) (requiresError : Bool)
    (clauses : List (Clause Context (Decision Data))) (context : Context) :
    Option (Decision Data) :=
  match Clause.active clauses .state [] context with
  | [] => none
  | [clause] => some (Decision.ofClause clause context)
  | enabled => some ((gap overlap requiresError).withClauses (enabled.map (·.id)))

def construct (context : Construction) : Decision Data :=
  (resolveOpenClauses "constructorOverlap" true [duplicateClause, bufferedClause] context)
    |>.getD (Decision.ofClause createClause context)

def invalidModeClause : Clause (Id × Nat) (Decision Data) where
  id := "zxdg_toplevel_decoration_v1.set_mode.invalid_mode"
  xml := xdg xdgDecoration "request/set_mode/description"
    "If an invalid mode is supplied by the client, the invalid_mode protocol error is raised by the compositor."
  phase := .arguments
  guard := Guard.ofBool (fun c => (Mode.ofWire c.2).isNone)
  effect c := xdgError c.1 .invalid_mode

structure PreferenceChange where
  world : World Data
  topId : Id
  top : Toplevel
  decoration : Decoration
  preference : Preference

def repeatModeClause : Clause PreferenceChange (Decision Data) where
  id := "zxdg_toplevel_decoration_v1.set_mode.repeated_mode"
  xml := xdg xdgDecoration "request/set_mode/description"
    "Such clients are responsible for preventing configure loops and must make sure not to send multiple successive set_mode requests with the same decoration mode."
  phase := .state
  guard := Guard.ofBool fun c =>
    match c.preference with
    | .mode _ => c.decoration.preference == some c.preference
    | .unset => false
  effect _ := gap "repeatXdgMode"

private def preferenceEffect (c : PreferenceChange) : Decision Data :=
  let next := topsPut c.world.data c.topId
    {c.top with decoration := some {c.decoration with preference := some c.preference}}
  -- XDG shell sequences the first configure after initial wl_surface.commit.
  .accept (c.world.withData next) (if c.top.initialCommit then [configureReply c.top.base] else [])

def setPreferenceClause : Clause PreferenceChange (Decision Data) where
  id := "zxdg_toplevel_decoration_v1.set_mode.prefer_mode"
  xml := xdg xdgDecoration "request/set_mode/description"
    "This informs the compositor that the client prefers the provided decoration mode."
  phase := .effect
  guard := Guard.ofBool fun c =>
    match c.preference with
    | .mode _ => !repeatModeClause.test c
    | .unset => false
  effect := preferenceEffect

def unsetPreferenceClause : Clause PreferenceChange (Decision Data) where
  id := "zxdg_toplevel_decoration_v1.unset_mode.clear_preference"
  xml := xdg xdgDecoration "request/unset_mode/description"
    "This informs the compositor that the client doesn't prefer a particular decoration mode."
  phase := .effect
  guard := Guard.ofBool (fun c => c.preference == .unset)
  effect := preferenceEffect

def setPreference (c : PreferenceChange) : Decision Data :=
  match c.preference with
  | .unset => Decision.ofClause unsetPreferenceClause c
  | .mode _ =>
    if repeatModeClause.test c then Decision.ofClause repeatModeClause c
    else Decision.ofClause setPreferenceClause c

private def bindXdg (w : World Data) (id version : Nat) (obj : Object) : Decision Data :=
  .accept ((w.put id obj).withData
    {w.data with managerVersions := (id, version) :: w.data.managerVersions})

def destroyManagerClause : Clause (World Data × Id) (Decision Data) where
  id := "zxdg_decoration_manager_v1.destroy.retire_manager"
  xml := xdg xdgManager "request/destroy/description" "This doesn't destroy objects created with the manager."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData
    {c.1.data with managerVersions := c.1.data.managerVersions.filter (·.1 != c.2)})

def destroyDecorationClause : Clause (World Data × Id × Id × Toplevel) (Decision Data) where
  id := "zxdg_toplevel_decoration_v1.destroy.defer_client_mode"
  xml := xdg xdgDecoration "request/destroy/description"
    "Switch back to a mode without any server-side decorations at the next commit, unless a new xdg_toplevel_decoration is created for the surface first."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let (world, id, topId, top) := c
    .accept ((world.kill id).withData (topsPut world.data topId top.destroy))

def bindKdeClause : Clause (World Data × Id × Object) (Decision Data) where
  id := "org_kde_kwin_server_decoration_manager.bind.default_mode"
  xml := kde kdeManager "event/default_mode/description" "This event is emitted directly after binding the interface."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let (world, id, obj) := c
    .accept (world.put id obj) [notice id kdeManager "default_mode"]

structure LegacyConstruction where
  world : World Data
  id : Id
  surface : Id

def duplicateLegacyClause : Clause LegacyConstruction (Decision Data) where
  id := "org_kde_kwin_server_decoration_manager.create.duplicate"
  xml := kde kdeManager "request/create/description"
    "When a client creates a server-side decoration object it indicates that it supports the protocol."
  phase := .state
  guard := Guard.ofBool (fun c => c.world.data.legacy.any (·.2.surface == c.surface))
  effect _ := gap "duplicateKdeDecoration"

def createLegacyClause : Clause LegacyConstruction (Decision Data) where
  id := "org_kde_kwin_server_decoration_manager.create.initial_mode"
  xml := kde kdeDecoration "event/mode/description" "This event is emitted directly after the decoration is created"
  phase := .effect
  guard := Guard.ofBool (fun c => !duplicateLegacyClause.test c)
  effect c := .accept ((c.world.put c.id (.foreign kdeDecoration)).withData
    (legacyPut c.world.data c.id {surface := c.surface, mode := c.world.data.kdeDefault}))
    [notice c.id kdeDecoration "mode"]

def releaseLegacyClause : Clause (World Data × Id) (Decision Data) where
  id := "org_kde_kwin_server_decoration.release.retire"
  xml := kde kdeDecoration "request/release/description" "release the server decoration object"
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.1.kill c.2).withData {c.1.data with legacy := c.1.data.legacy.filter (·.1 != c.2)})

structure LegacyModeRequest where
  world : World Data
  id : Id
  decoration : Legacy
  mode : Nat

def deadLegacyParentClause : Clause LegacyModeRequest (Decision Data) where
  id := "org_kde_kwin_server_decoration.request_mode.dead_surface"
  xml := kde kdeDecoration "request/request_mode/description" "The decoration mode the surface wants to use."
  phase := .state
  guard := Guard.ofBool (fun c => (c.world.surface c.decoration.surface).isNone)
  effect _ := gap "kdeDeadSurface"

def invalidLegacyModeClause : Clause LegacyModeRequest (Decision Data) where
  id := "org_kde_kwin_server_decoration.request_mode.unknown_mode"
  xml := kde kdeDecoration "enum/mode/description" "Possible values to use in request_mode and the event mode."
  phase := .state
  guard := Guard.ofDecidable (fun c => c.mode > 2)
  effect _ := gap "invalidKdeMode"

def acknowledgeLegacyClause : Clause LegacyModeRequest (Decision Data) where
  id := "org_kde_kwin_server_decoration.request_mode.acknowledge"
  xml := kde kdeDecoration "event/mode/description" "The server will acknowledge this by another event with the same mode."
  phase := .effect
  guard := Guard.ofBool (fun c => !deadLegacyParentClause.test c && !invalidLegacyModeClause.test c)
  effect c := .accept c.world [notice c.id kdeDecoration "mode" (some c.mode)]

def requestLegacyMode (context : LegacyModeRequest) : Decision Data :=
  (resolveOpenClauses "kdeRequestModeOverlap" false
    [deadLegacyParentClause, invalidLegacyModeClause] context)
    |>.getD (Decision.ofClause acknowledgeLegacyClause context)

def rules : Rules Data Op := fun s id obj action => do
  let w := s.world
  let d := w.data
  match obj, action with
  | .foreign "zxdg_decoration_manager_v1", .core (.bind _ version) =>
    return bindXdg w id version obj
  | .foreign "zxdg_decoration_manager_v1", .core .destroy =>
    return Decision.ofClause destroyManagerClause (w, id)
  | .foreign "zxdg_decoration_manager_v1", .protocol (.getToplevelDecoration newId topId) =>
    if !w.fresh newId || !(w.get topId).any (·.iface == "xdg_toplevel") then return badObject
    let some version := d.managerVersions.lookup id | return badObject
    let some top := d.tops.lookup topId | return badObject
    let some surface := w.surface top.surface | return badObject
    return construct ⟨w, newId, topId, version, top, surface⟩
  | .foreign "zxdg_toplevel_decoration_v1", .core .destroy =>
    let some (topId, top) := topByDecoration d id | return badObject
    return Decision.ofClause destroyDecorationClause (w, id, topId, top)
  | .foreign "zxdg_toplevel_decoration_v1", .protocol (.setMode raw) =>
    let some (topId, top) := topByDecoration d id | return badObject
    let some decoration := top.decoration | return badObject
    let some mode := Mode.ofWire raw | return Decision.ofClause invalidModeClause (id, raw)
    return setPreference ⟨w, topId, top, decoration, .mode mode⟩
  | .foreign "zxdg_toplevel_decoration_v1", .protocol .unsetMode =>
    let some (topId, top) := topByDecoration d id | return badObject
    let some decoration := top.decoration | return badObject
    return setPreference ⟨w, topId, top, decoration, .unset⟩
  | .foreign "org_kde_kwin_server_decoration_manager", .core (.bind ..) =>
    return Decision.ofClause bindKdeClause (w, id, obj)
  | .foreign "org_kde_kwin_server_decoration_manager", .protocol (.createLegacy newId surface) =>
    if !w.fresh newId || (w.surface surface).isNone then return badObject
    let context : LegacyConstruction := ⟨w, newId, surface⟩
    if duplicateLegacyClause.test context then return Decision.ofClause duplicateLegacyClause context
    return Decision.ofClause createLegacyClause context
  | .foreign "org_kde_kwin_server_decoration", .core .destroy =>
    return Decision.ofClause releaseLegacyClause (w, id)
  | .foreign "org_kde_kwin_server_decoration", .protocol (.requestMode mode) =>
    let some decoration := d.legacy.lookup id | return badObject
    return requestLegacyMode ⟨w, id, decoration, mode⟩
  | _, _ => none

theorem rules_unowned {id : Id} (outside : interfaces.contains obj.iface = false) :
    rules s id obj action = none := by
  unfold rules
  simp only [pure]
  split <;> simp_all [interfaces, Object.iface, xdgManager, xdgDecoration, kdeManager, kdeDecoration]

def step := Wayland.step rules

def observeLegacyMode (d : Data) (id : Id) (mode : Nat) : Data :=
  match d.legacy.lookup id with
  | some legacy => legacyPut d id {legacy with mode := some mode}
  | none => d

#print axioms rules_unowned

end Wayland.Decoration
