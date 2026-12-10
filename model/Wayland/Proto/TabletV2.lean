import Wayland.Core
import Wayland.Wire.TabletV2

namespace Wayland.TabletV2

def managerIface := "zwp_tablet_manager_v2"
def seatIface := "zwp_tablet_seat_v2"
def tabletIface := "zwp_tablet_v2"
def toolIface := "zwp_tablet_tool_v2"
def padIface := "zwp_tablet_pad_v2"
def groupIface := "zwp_tablet_pad_group_v2"

inductive AxisKind where
  | ring | strip | dial
  deriving BEq, Repr

def AxisKind.iface : AxisKind → String
  | .ring => "zwp_tablet_pad_ring_v2"
  | .strip => "zwp_tablet_pad_strip_v2"
  | .dial => "zwp_tablet_pad_dial_v2"

def interfaces : List String :=
  [managerIface, seatIface, tabletIface, toolIface, padIface, groupIface,
   AxisKind.ring.iface, AxisKind.strip.iface, AxisKind.dial.iface]

inductive Phase where
  | describing | ready | removed
  deriving BEq, Repr

structure Cursor where
  surface : Id
  hotspotX : Int
  hotspotY : Int
  pendingOffset : Option (Int × Int) := none
  deriving BEq, Repr

structure Tool where
  seat : Id
  phase : Phase := .describing
  reportedType : Bool := false
  hasHardwareSerial : Bool := false
  capabilities : List Nat := []
  firstTablet : Option Id := none
  focus : Option (Id × Id) := none
  serial : Option Serial := none
  tipDown : Bool := false
  needsMotion : Bool := false
  cursor : Option Cursor := none
  deriving Repr

structure Pad where
  seat : Id
  phase : Phase := .describing
  groupAnnounced : Bool := false
  buttonCount : Nat := 0
  focus : Option (Id × Id) := none
  deriving Repr

structure Group where
  pad : Id
  phase : Phase := .describing
  modeCount : Nat := 1
  mode : Nat := 0
  serial : Option Serial := none
  deriving Repr

structure Axis where
  kind : AxisKind
  group : Id
  serial : Option Serial := none
  sourcePending : Bool := false
  activityPending : Bool := false
  feedback : Option String := none
  deriving Repr

inductive Resource where
  | manager
  | seat (key : Id)
  | tablet (seat : Id) (phase : Phase := .describing)
  | tool (state : Tool)
  | pad (state : Pad)
  | group (state : Group)
  | axis (state : Axis)
  deriving Repr

def Resource.iface : Resource → String
  | .manager => managerIface
  | .seat _ => seatIface
  | .tablet .. => tabletIface
  | .tool _ => toolIface
  | .pad _ => padIface
  | .group _ => groupIface
  | .axis a => a.kind.iface

def Resource.removed : Resource → Bool
  | .tablet _ phase => phase == .removed
  | .tool t => t.phase == .removed
  | .pad p => p.phase == .removed
  | _ => false

structure Data where
  resources : List (Id × Resource) := []
  deriving Repr

abbrev TabletState := State Data
abbrev TabletWorld := World Data

def resource (w : TabletWorld) (id : Id) : Option Resource :=
  w.data.resources.lookup id

def update (w : TabletWorld) (id : Id) (r : Resource) : TabletWorld :=
  w.withData ⟨(id, r) :: w.data.resources.filter (·.1 != id)⟩

def add (w : TabletWorld) (id : Id) (r : Resource) : TabletWorld :=
  update (w.put id (.foreign r.iface)) id r

-- The incarnation is part of this role because the XML excludes a different
-- tool even after the original tool resource or its focus is gone.
def cursorRole (tool : Id) : Role := s!"zwp_tablet_tool_v2.cursor/{tool}"

def endCursorUse (w : TabletWorld) (cursor : Option Cursor) : TabletWorld :=
  match cursor.bind (fun c => (w.surface c.surface).map (c.surface, ·)) with
  | some (id, wl) => w.put id (.surface {wl with mapped := false})
  | none => w

def destroyResource (w : TabletWorld) (id : Id) (r : Resource) : TabletWorld :=
  let world := match r with
    | .tool t => endCursorUse w t.cursor
    | _ => w
  (world.kill id).withData ⟨w.data.resources.filter (·.1 != id)⟩

private def cursorFor (w : TabletWorld) (surface : Id) : Option (Id × Tool × Cursor) :=
  w.data.resources.findSome? fun (id, r) => do
    let .tool t := r | none
    let c ← t.cursor
    if c.surface == surface then some (id, t, c) else none

inductive Op where
  | getSeat (newId wlSeat : Id)
  | setCursor (serial : Serial) (surface : Option Id) (hotspotX hotspotY : Int)
  | axisFeedback (text : String) (serial : Serial)
  | padFeedback (button : Nat) (text : String) (serial : Serial)
  deriving Repr

def cursorDecision (s : TabletState) (id : Id) (t : Tool)
    (serial : Serial) (surface : Option Id) (x y : Int) : Decision Data := Id.run do
  let w := s.world
  if surface.any (fun sid => (w.surface sid).isNone) then return badObject
  let eligible := t.phase == .ready &&
    (t.focus.any (fun f => (w.surface f.2).isSome) ||
      (surface.isSome && (t.cursor.map (·.surface)) == surface))
  let conflict := surface.any (fun sid => s.roleConflicts sid (cursorRole id))
  -- “This request only takes effect if the tool is in proximity of one
  -- of the requesting client's surfaces or the surface parameter is
  -- the current pointer surface.”
  if !eligible then
    if conflict then return .gap ⟨"inactiveCursorRoleCheck", false⟩
    return .accept w
  -- “serial of the proximity_in event” specifies the source, with
  -- no disposition or precedence for an older or unrelated serial.
  if t.serial != some serial then return .gap ⟨"cursorSerial", false⟩
  -- “If the surface already has another role or has previously been used
  -- as cursor surface for a different tool, a protocol error is raised.”
  if conflict then return err id toolIface Wire.zwp_tablet_tool_v2.Enum_error.role.value
  -- “If there was a previous surface set with this request it is replaced.
  -- If surface is NULL, the cursor image is hidden.”
  let cursor := surface.map fun sid =>
    {surface := sid, hotspotX := x, hotspotY := y,
      pendingOffset := (t.cursor.filter (·.surface == sid)).bind (·.pendingOffset)}
  let give := surface.map fun sid => (sid, cursorRole id)
  let w := endCursorUse w (t.cursor.filter (fun old => surface != some old.surface))
  let w := (surface.bind (fun sid => (w.surface sid).map (sid, ·))).elim w
    (fun (sid, wl) => w.put sid (.surface {wl with mapped := wl.buffer}))
  return .accept (update w id (.tool {t with cursor})) [] give

def rememberModeSerial (w : TabletWorld) (group : Id) (serial : Serial) : TabletWorld :=
  let updateChild (entry : Id × Resource) := match entry with
    | (id, .axis a) =>
      if a.group == group then (id, Resource.axis {a with serial := some serial}) else entry
    | _ => entry
  w.withData ⟨w.data.resources.map updateChild⟩

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  if let .core (.bind _ _) := action then
    -- “An object that provides access to the graphics tablets available on this system.”
    return if obj.iface == managerIface then some (.accept (add w id .manager)) else none
  if let .surface wl := obj then
    match action with
    | .core (.attach b x y) =>
      let some (tool, t, cursor) := cursorFor w id | return none
      if let some fault := attachError id wl x y then return some fault
      -- “On surface.attach requests to the pointer surface, hotspot_x and
      -- hotspot_y are decremented by the x and y parameters passed to the
      -- request. Attach must be confirmed by wl_surface.commit as usual.”
      let w := w.put id (.surface {wl with pendingBuffer := some b})
      return some (.accept (update w tool (.tool {t with
        cursor := some {cursor with pendingOffset := some (x, y)}})))
    | .core .commit =>
      let some (tool, t, cursor) := cursorFor w id | return none
      let (x, y) := cursor.pendingOffset.getD (0, 0)
      let cursor := {cursor with
        hotspotX := cursor.hotspotX - x, hotspotY := cursor.hotspotY - y, pendingOffset := none}
      let next := wl.commit
      let w := w.put id (.surface {next with mapped := next.buffer})
      return some (.accept (update w tool (.tool {t with cursor := some cursor})))
    | _ => return none
  let some r := resource w id | return none
  match r, action with
  | .manager, .protocol (.getSeat fresh seat) =>
    -- “Get the zwp_tablet_seat_v2 object for the given seat.”
    let some key := w.seatKey seat | return some badObject
    return some (if w.fresh fresh then .accept (add w fresh (.seat key)) else badObject)
  | .tool t, .protocol (.setCursor serial surface x y) =>
    return some (cursorDecision s id t serial surface x y)
  | .axis a, .protocol (.axisFeedback text serial) =>
    -- ring, strip and dial: “Requests providing other serials than the most
    -- recent one will be ignored.” “Compositors may use this information
    -- to offer visual feedback.”
    return some (.accept (if a.serial == some serial
      then update w id (.axis {a with feedback := some text}) else w))
  | .pad _, .protocol (.padFeedback _ _ _) =>
    -- “Setting the feedback string on a button that is reserved by the
    -- compositor ... does not generate an error but the compositor is free
    -- to ignore the request.” Actual display is optional; the trace does
    -- not give the button indices in the group array.
    return some (.accept w)
  | _, .core .destroy =>
    -- Manager, seat, pad, group: “Objects created from this object are
    -- unaffected and should be destroyed separately.” Tablet, tool, ring,
    -- strip, dial: “This destroys the client's resource for this ... object.”
    return some (.accept (destroyResource w id r))
  | _, _ => return none

inductive Observation where
  | deviceAdded (child : Id) (interface : String)
  | groupAdded (child : Id)
  | axisAdded (child : Id) (kind : AxisKind)
  | staticDescription (name : String) (value : Nat)
  | done | removed
  | proximityIn (serial : Serial) (tablet surface : Id)
  | proximityOut | down | up | motion
  | toolButton (state : Nat)
  | toolAxis (name : String) (value : Int)
  | padEnter (tablet surface : Id) | padLeave (surface : Id)
  | padButton (button state : Nat)
  | modeSwitch (serial : Serial) (mode : Nat)
  | axisSource (source : Nat) | axisValue (value : Int) | axisStop | frame
  deriving Repr

def refsMatch (w : TabletWorld) (seat tablet surface : Id) : Bool :=
  match resource w tablet with
  | some (.tablet key .ready) => key == seat && (w.surface surface).isSome
  | _ => false

private def announce (w : TabletWorld) (id : Id) (r : Resource) : Except String TabletWorld :=
  if w.fresh id then .ok (add w id r) else .error "announcement reused an incarnation"

def require (test : Bool) (problem : String) : Except String Unit :=
  if test then .ok () else .error problem

private def axisCapability : String → Nat
  | "tilt" => 1 | "pressure" => 2 | "distance" => 3 | "rotation" => 4
  | "slider" => 5 | "wheel" => 6 | _ => 0

private def validToolAxis (name : String) (value : Int) : Bool :=
  if name == "pressure" || name == "distance" then decide (0 ≤ value ∧ value ≤ 65535)
  else if name == "slider" then decide (-65535 ≤ value ∧ value ≤ 65535)
  else true

private def validAxis (kind : AxisKind) (value : Int) : Bool :=
  match kind with
  | .ring => true
  | .strip => decide (0 ≤ value ∧ value ≤ 65535)
  | .dial => value != 0

-- Observation rules validate and apply server-selected hardware observations.
-- This does not assume that the server must have any particular hardware.
def observePresent (w : TabletWorld) (id : Id) (r : Resource) (event : Observation) :
    Except String TabletWorld := do
  let onTool := fun t => update w id (.tool t)
  let onPad := fun p => update w id (.pad p)
  let onGroup := fun g => update w id (.group g)
  let onAxis := fun a => update w id (.axis a)
  match r, event with
  | .seat seat, .deviceAdded child iface =>
    -- “This event only provides the object id” (tablet, tool and pad announcements).
    if iface == tabletIface then announce w child (.tablet seat)
    else if iface == toolIface then announce w child (.tool {seat})
    else if iface == padIface then announce w child (.pad {seat})
    else throw "unknown tablet seat child"
  | .pad p, .groupAdded child =>
    -- “At least one group will be announced” before zwp_tablet_pad_v2.done.
    require (p.phase == .describing) "pad group announced outside initialization"
    announce (onPad {p with groupAnnounced := true}) child (.group {pad := id})
  | .group g, .axisAdded child kind =>
    -- ring, strip and dial: “This event is sent in the initial burst of
    -- events before the zwp_tablet_pad_group_v2.done event.”
    require (g.phase == .describing) "axis announced outside group initialization"
    announce w child (.axis {kind, group := id})
  | .tablet _ phase, .staticDescription _ _ =>
    -- Tablet descriptors are sent “in the initial burst of events before ... done”.
    require (phase == .describing) "tablet description after done or removed"
    pure w
  | .tablet seat phase, .done =>
    -- “This event is sent immediately to signal the end of the initial burst”.
    require (phase == .describing) "tablet done outside initialization"
    pure (update w id (.tablet seat .ready))
  | .tablet seat _, .removed =>
    -- “This event is sent when the tablet is removed from the system”.
    pure (update w id (.tablet seat .removed))
  | .tool t, .staticDescription name value =>
    -- “These capabilities are sent ... before any actual events from this tool.”
    require (t.phase == .describing) "tool description after done or removed"
    if name == "type" then
      require (value >= 320 && value <= 327) "undeclared tablet tool type"
      pure (onTool {t with reportedType := true})
    else if name == "hardware_serial" then
      pure (onTool {t with hasHardwareSerial := true})
    else if name == "capability" then
      -- “One event is sent for each extra capability available on this tool.”
      require (value >= 1 && value <= 6 && !t.capabilities.contains value)
        "invalid or repeated tablet tool capability"
      pure (onTool {t with capabilities := value :: t.capabilities})
    else pure w
  | .tool t, .done =>
    -- “This event signals the end of the initial burst of descriptive events.”
    require (t.phase == .describing && t.reportedType) "tool done outside a complete description"
    pure (onTool {t with phase := .ready})
  | .tool t, .removed =>
    -- “If the tool is currently in proximity, a proximity_out event will be
    -- sent before the removed event.” The removed tool “will send no further events.”
    require (t.focus.isNone) "tool removed without leaving proximity"
    pure (update (endCursorUse w t.cursor) id (.tool {t with phase := .removed, cursor := none}))
  | .tool t, .proximityIn serial tablet surface =>
    -- “that this tool is focused on a certain surface”; absent hardware
    -- serial, “the tool is tied to the tablet it first comes into proximity with.”
    let sameTablet := t.hasHardwareSerial || t.firstTablet.all (· == tablet)
    require (t.phase == .ready && t.focus.isNone && sameTablet && refsMatch w t.seat tablet surface)
      "proximity_in crossed lifecycle, focus, or tablet seat"
    pure (onTool {t with
      firstTablet := t.firstTablet.or (some tablet)
      focus := some (tablet, surface)
      serial := some serial
      needsMotion := true})
  | .tool t, .proximityOut =>
    -- “will receive a ... up event, followed by a ... proximity_out event” if contact
    -- persists when the tool moves out of the input region and the grab is dismissed.
    require (t.phase == .ready && t.focus.isSome && !t.tipDown) "unpaired proximity_out or missing up"
    pure (onTool {t with focus := none})
  | .tool t, .down =>
    -- “Sent whenever the tablet tool comes in contact with the surface of the tablet.”
    require (t.phase == .ready && t.focus.isSome && !t.needsMotion && !t.tipDown)
      "unpaired tool down or missing initial motion"
    pure (onTool {t with tipDown := true})
  | .tool t, .up =>
    -- “Sent whenever the tablet tool stops making contact with the surface”.
    require (t.phase == .ready && t.tipDown) "tool up without down"
    pure (onTool {t with tipDown := false})
  | .tool t, .motion =>
    -- “That event is followed by a motion event with the coordinates.”
    require (t.phase == .ready && t.focus.isSome) "tool motion without proximity"
    pure (onTool {t with needsMotion := false})
  | .tool t, .toolButton state =>
    -- “Sent whenever a button on the tool is pressed or released.” The XML
    -- allows a physical release to be deferred across surface focus changes.
    require (t.phase == .ready && !t.needsMotion && state <= 1) "invalid tool button event"
    pure w
  | .tool t, .toolAxis name value =>
    -- “One event is sent for each extra capability available on this tool”;
    -- normalized pressure/distance 0..65535, slider -65535..65535.
    require (t.phase == .ready && t.focus.isSome && !t.needsMotion &&
      t.capabilities.contains (axisCapability name) && validToolAxis name value)
      "undeclared, out-of-range, or unfocused tool axis"
    pure w
  | .tool t, .frame =>
    -- “Any events received before a ... frame event should be considered
    -- part of the same hardware state change.”
    require (t.phase == .ready && !t.needsMotion) "tool frame lacks initial motion or follows removal"
    pure w
  | .pad p, .staticDescription name value =>
    -- pad.path and pad.buttons are “sent in the initial burst of events”.
    require (p.phase == .describing && (name != "buttons" || value > 0))
      "invalid pad description"
    pure (if name == "buttons" then onPad {p with buttonCount := value} else w)
  | .pad p, .done =>
    -- “All pads have at least one group”; “one event per group before ... done.”
    require (p.phase == .describing && p.groupAnnounced) "pad done missing group or out of order"
    pure (onPad {p with phase := .ready})
  | .pad p, .removed =>
    -- “When this event is received, the client must destroy all rings, strips
    -- and groups that were offered by this pad”, then destroy the pad itself.
    pure (onPad {p with phase := .removed, focus := none})
  | .pad p, .padEnter tablet surface =>
    -- “Notification that this pad is focused on the specified surface.”
    require (p.phase == .ready && p.focus.isNone && refsMatch w p.seat tablet surface)
      "pad enter crossed lifecycle, focus, or tablet seat"
    pure (onPad {p with focus := some (tablet, surface)})
  | .pad p, .padLeave surface =>
    -- “Notification that this pad is no longer focused on the specified surface.”
    require (p.phase == .ready && p.focus.any (fun f => f.2 == surface)) "unpaired pad leave"
    pure (onPad {p with focus := none})
  | .pad p, .padButton button state =>
    -- “Sent whenever the physical state of a button changes.”
    require (p.phase == .ready && button < p.buttonCount && state <= 1) "invalid pad button event"
    pure w
  | .group g, .staticDescription "buttons" _ =>
    -- “Compositors may broadcast this event in the case of changes to the
    -- mapping of these reserved buttons.” The trace prints array size only.
    require (g.phase != .removed) "buttons on removed group"
    pure w
  | .group g, .staticDescription "modes" value =>
    -- “This event is only sent when more than one mode is available.”
    require (g.phase == .describing && value > 1) "invalid pad group modes announcement"
    pure (onGroup {g with modeCount := value})
  | .group g, .done =>
    -- “This event is sent immediately to signal the end of the initial burst”.
    require (g.phase == .describing) "pad group done outside initialization"
    pure (onGroup {g with phase := .ready})
  | .group g, .modeSwitch serial mode =>
    -- “Only one mode can be active per group”; “Mode indices start at 0.”
    require (g.phase == .ready && mode < g.modeCount) "invalid pad mode switch"
    pure (rememberModeSerial (onGroup {g with mode, serial := some serial}) id serial)
  | .axis a, .axisSource source =>
    -- “It is sent before a ... frame event and carries the source information
    -- for all events within that frame”; the declared source is finger=1.
    require (a.kind != .dial && source == 1) "invalid tablet pad axis source"
    pure (onAxis {a with sourcePending := true})
  | .axis a, .axisValue value =>
    -- Strip “normalized to a range from 0 to 65535”; dial “must not be zero.”
    require (validAxis a.kind value) "out-of-range tablet pad axis value"
    pure (onAxis {a with activityPending := true})
  | .axis a, .axisStop =>
    -- Ring and strip stop: “the interaction ... has terminated.”
    require (a.kind != .dial) "stop event on a pad dial"
    pure (onAxis {a with activityPending := true})
  | .axis a, .frame =>
    -- Ring and strip source: “This event does not occur on its own.”
    require (!a.sourcePending || a.activityPending) "tablet pad source without data in frame"
    pure (onAxis {a with sourcePending := false, activityPending := false})
  | _, _ => throw "unexpected tablet event for resource"

def observe (w : TabletWorld) (id : Id) (event : Observation) : Except String TabletWorld :=
  match resource w id with
  | none => .error "event on unannounced tablet resource"
  | some r =>
    -- Tool removal explicitly ends events; removed tablets and pads await destruction.
    if r.removed then .error "event on removed tablet resource" else observePresent w id r event

end Wayland.TabletV2
