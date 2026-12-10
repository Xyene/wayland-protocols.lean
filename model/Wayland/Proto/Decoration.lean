import Wayland.Core
import Wayland.Wire.Decoration

namespace Wayland.Decoration

def xdgManager := "zxdg_decoration_manager_v1"
def xdgDecoration := "zxdg_toplevel_decoration_v1"
def kdeManager := "org_kde_kwin_server_decoration_manager"
def kdeDecoration := "org_kde_kwin_server_decoration"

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

def earlyBufferFault (d : Data) (surface : Id) : Option (Decision Data) := do
  let (_, top) ← topBySurface d surface
  let decoration ← top.decoration
  if decoration.version == 1 && !decoration.configured then
    -- “Any attempts by a client to attach or manipulate a buffer prior to the
    -- first xdg_toplevel_decoration.configure event must also be treated as errors.”
    some (xdgError decoration.id .unconfigured_buffer)
  else none

def orphanFault (d : Data) (top : Id) : Option (Decision Data) := do
  -- “The xdg_toplevel_decoration object must be destroyed before its xdg_toplevel.”
  let t ← d.tops.lookup top
  let decoration ← t.decoration
  some (xdgError decoration.id .orphaned)

private def gap (name : String) (requiresError := false) : Decision Data :=
  .gap {name := "decoration." ++ name, requiresError}

private def notice (id : Id) (iface name : String) (value : Option Nat := none) : Event :=
  {messages := [⟨id, iface, name, value.toList.map (fun v => (0, Lean.toJson v))⟩],
   description := iface ++ "." ++ name}

private def configureReply (id : Id) : Event :=
  {messages := [⟨id, "xdg_surface", "configure", []⟩],
   coalesce := some s!"decoration.configure.{id}",
   description := "decoration mode request xdg_surface.configure"}

private def setPreference (w : World Data) (topId : Id) (t : Toplevel) (d : Decoration)
    (preference : Preference) : Decision Data :=
  -- The same mode must not be sent successively. No error code is given.
  if (match preference with | .mode _ => d.preference == some preference | .unset => false) then
    gap "repeatXdgMode"
  else
    let next := topsPut w.data topId {t with decoration := some {d with preference := some preference}}
    -- “After requesting a decoration mode, the compositor will respond by
    -- emitting an xdg_surface.configure event.” The base protocol sequences
    -- the first configure after the initial wl_surface.commit.
    .accept (w.withData next) (if t.initialCommit then [configureReply t.base] else [])

def rules : Rules Data Op := fun s id obj action => do
  let w := s.world
  let d := w.data
  match obj, action with
  | .foreign "zxdg_decoration_manager_v1", .core (.bind _ version) =>
    return .accept ((w.put id obj).withData
      {d with managerVersions := (id, version) :: d.managerVersions})
  | .foreign "zxdg_decoration_manager_v1", .core .destroy =>
    -- “This doesn't destroy objects created with the manager.”
    return .accept ((w.kill id).withData
      {d with managerVersions := d.managerVersions.filter (·.1 != id)})
  | .foreign "zxdg_decoration_manager_v1", .protocol (.getToplevelDecoration newId topId) =>
    if !w.fresh newId || !(w.get topId).any (·.iface == "xdg_toplevel") then return badObject
    let some version := d.managerVersions.lookup id | return badObject
    let some top := d.tops.lookup topId | return badObject
    let some surface := w.surface top.surface | return badObject
    -- “xdg_toplevel already has a decoration object.”
    if let some existing := top.decoration then return xdgError existing.id .already_constructed
    -- “For objects of version 1, creating ... from an xdg_toplevel which has
    -- a buffer attached or committed is a client error.”
    if bufferedVersionOne version surface then return gap "bufferedV1ConstructorRecipient" true
    -- “For objects of version 2 or newer, creating ... is allowed.”
    return .accept ((w.put newId (.foreign xdgDecoration)).withData
      (topsPut d topId (top.create newId version)))
  | .foreign "zxdg_toplevel_decoration_v1", .core .destroy =>
    let some (topId, top) := topByDecoration d id | return badObject
    -- “Switch back to a mode without any server-side decorations at the next commit.”
    return .accept ((w.kill id).withData (topsPut d topId top.destroy))
  | .foreign "zxdg_toplevel_decoration_v1", .protocol (.setMode raw) =>
    let some (topId, top) := topByDecoration d id | return badObject
    let some decoration := top.decoration | return badObject
    -- “If an invalid mode is supplied by the client, the invalid_mode protocol error is raised.”
    let some mode := Mode.ofWire raw | return xdgError id .invalid_mode
    return setPreference w topId top decoration (.mode mode)
  | .foreign "zxdg_toplevel_decoration_v1", .protocol .unsetMode =>
    let some (topId, top) := topByDecoration d id | return badObject
    let some decoration := top.decoration | return badObject
    -- “This request has the same semantics as set_mode.”
    return setPreference w topId top decoration .unset
  | .foreign "org_kde_kwin_server_decoration_manager", .core (.bind ..) =>
    -- “This event is emitted directly after binding the interface.”
    return .accept (w.put id obj) [notice id kdeManager "default_mode"]
  | .foreign "org_kde_kwin_server_decoration_manager", .protocol (.createLegacy newId surface) =>
    if !w.fresh newId || (w.surface surface).isNone then return badObject
    -- “Create a server-side decoration object for a given surface.” No duplicate rule.
    if d.legacy.any (·.2.surface == surface) then return gap "duplicateKdeDecoration"
    -- “This event is emitted directly after the decoration is created” and
    -- “this new object will be in the default mode until the first request_mode”.
    return .accept ((w.put newId (.foreign kdeDecoration)).withData
      (legacyPut d newId {surface, mode := d.kdeDefault}))
      [notice newId kdeDecoration "mode"]
  | .foreign "org_kde_kwin_server_decoration", .core .destroy =>
    -- “release the server decoration object”
    return .accept ((w.kill id).withData {d with legacy := d.legacy.filter (·.1 != id)})
  | .foreign "org_kde_kwin_server_decoration", .protocol (.requestMode mode) =>
    let some decoration := d.legacy.lookup id | return badObject
    if (w.surface decoration.surface).isNone then return gap "kdeDeadSurface"
    -- The KDE request has an unconstrained uint and documents modes 0 through 2.
    if mode > 2 then return gap "invalidKdeMode"
    -- “The server will acknowledge this by another event with the same mode.”
    return .accept w [notice id kdeDecoration "mode" (some mode)]
  | _, _ => none

def step := Wayland.step rules

def observeLegacyMode (d : Data) (id : Id) (mode : Nat) : Data :=
  match d.legacy.lookup id with
  | some legacy => legacyPut d id {legacy with mode := some mode}
  | none => d

end Wayland.Decoration
