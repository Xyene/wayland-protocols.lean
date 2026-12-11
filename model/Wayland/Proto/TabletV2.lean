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
  buttonsDown : List Nat := []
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

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/stable/tablet/tablet-v2.xml", iface, element, quote⟩

structure CursorRequest where
  state : TabletState
  id : Id
  tool : Tool
  serial : Serial
  surface : Option Id
  x : Int
  y : Int

def CursorRequest.eligible (c : CursorRequest) : Bool :=
  c.tool.phase == .ready &&
    (c.tool.focus.any (fun f => (c.state.world.surface f.2).isSome) ||
      (c.surface.isSome && (c.tool.cursor.map (·.surface)) == c.surface))

def CursorRequest.conflict (c : CursorRequest) : Bool :=
  c.surface.any (fun sid => c.state.roleConflicts sid (cursorRole c.id))

def cursorInactive : Clause CursorRequest (Decision Data) where
  id := "zwp_tablet_tool_v2.set_cursor.inactive"
  xml := anchor toolIface "request/set_cursor"
    "This request only takes effect if the tool is in proximity of one of the requesting client's surfaces or the surface parameter is the current pointer surface."
  phase := .state
  guard := Guard.ofBool (fun c => !c.eligible)
  effect c := .accept c.state.world

def cursorSerial : Clause CursorRequest (Decision Data) where
  id := "zwp_tablet_tool_v2.set_cursor.serial_source"
  xml := anchor toolIface "request/set_cursor/arg/serial" "serial of the proximity_in event"
  phase := .state
  guard := Guard.ofBool (fun c => c.eligible && c.tool.serial != some c.serial)
  effect _ := .gap ⟨"tabletV2.cursorSerial", false⟩

def cursorConflict : Clause CursorRequest (Decision Data) where
  id := "zwp_tablet_tool_v2.set_cursor.role"
  xml := anchor toolIface "request/set_cursor"
    "If the surface already has another role or has previously been used as cursor surface for a different tool, a protocol error is raised."
  phase := .state
  guard := Guard.ofBool CursorRequest.conflict
  effect c := err c.id toolIface Wire.zwp_tablet_tool_v2.Enum_error.role.value

def cursorShared : Clause CursorRequest (Decision Data) where
  id := "zwp_tablet_tool_v2.set_cursor.shared_cursor"
  xml := anchor toolIface "protocol/description"
    "This cursor surface may be the same as the mouse cursor, and it may be the same across tools but it is possible to be more fine-grained."
  phase := .state
  guard := Guard.ofBool (fun c =>
    c.conflict && c.surface.any (fun sid =>
      (c.state.roles sid).any (fun role => role == "wl_pointer.cursor" ||
        "zwp_tablet_tool_v2.cursor/".toList.isPrefixOf role.toList)))
  effect _ := .gap ⟨"tabletV2.cursorSharing", false⟩

def cursorReplace : Clause CursorRequest (Decision Data) where
  id := "zwp_tablet_tool_v2.set_cursor.replace"
  xml := anchor toolIface "request/set_cursor"
    "If there was a previous surface set with this request it is replaced."
  phase := .effect
  guard := Guard.ofBool (fun c => c.eligible && c.tool.serial == some c.serial && !c.conflict)
  effect c :=
    let cursor := c.surface.map fun sid =>
      {surface := sid, hotspotX := c.x, hotspotY := c.y,
        pendingOffset := (c.tool.cursor.filter (·.surface == sid)).bind (·.pendingOffset)}
    let give := c.surface.map fun sid => (sid, cursorRole c.id)
    let w := endCursorUse c.state.world (c.tool.cursor.filter (fun old => c.surface != some old.surface))
    let w := (c.surface.bind (fun sid => (w.surface sid).map (sid, ·))).elim w
      (fun (sid, wl) => w.put sid (.surface {wl with mapped := wl.buffer}))
    .accept (update w c.id (.tool {c.tool with cursor})) [] give

def cursorDecision (s : TabletState) (id : Id) (t : Tool)
    (serial : Serial) (surface : Option Id) (x y : Int) : Decision Data :=
  if surface.any (fun sid => (s.world.surface sid).isNone) then badObject
  else
    let c : CursorRequest := ⟨s, id, t, serial, surface, x, y⟩
    let active := Clause.active [cursorInactive, cursorSerial, cursorConflict, cursorShared] .state [] c
    match active with
    | [] => Decision.ofClause cursorReplace c
    | [one] => Decision.ofClause one c
    | _ =>
      let name := if cursorInactive.test c then "tabletV2.inactiveCursorRoleCheck"
        else if cursorSerial.test c then "tabletV2.cursorSerialAndRole"
        else "tabletV2.cursorSharing"
      (.gap ⟨name, false⟩ : Decision Data).withClauses (active.map (·.id))

private def bindManager : Clause (TabletWorld × Id) (Decision Data) where
  id := "zwp_tablet_manager_v2.bind"
  xml := anchor managerIface "description"
    "An object that provides access to the graphics tablets available on this system."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c := .accept (add c.1 c.2 .manager)

private def getTabletSeat : Clause (TabletWorld × Id × Id) (Decision Data) where
  id := "zwp_tablet_manager_v2.get_tablet_seat.create"
  xml := anchor managerIface "request/get_tablet_seat"
    "Get the zwp_tablet_seat_v2 object for the given seat."
  phase := .effect
  guard := Guard.ofBool (fun (w, fresh, _) => w.fresh fresh)
  effect c := .accept (add c.1 c.2.1 (.seat c.2.2))

private def cursorAttach : Clause (TabletWorld × Id × Tool × Cursor × Id × Surface × Bool × Int × Int)
    (Decision Data) where
  id := "zwp_tablet_tool_v2.wl_surface.attach.defer_hotspot"
  xml := anchor toolIface "request/set_cursor"
    "On surface.attach requests to the pointer surface, hotspot_x and hotspot_y are decremented by the x and y parameters passed to the request."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c :=
    let (w, tool, t, cursor, id, wl, b, x, y) := c
    let w := w.put id (.surface {wl with pendingBuffer := some b, pendingBufferId := none})
    .accept (update w tool (.tool {t with cursor := some {cursor with pendingOffset := some (x, y)}}))

private def cursorCommit : Clause (TabletWorld × Id × Tool × Cursor × Id × Surface)
    (Decision Data) where
  id := "zwp_tablet_tool_v2.wl_surface.commit.apply_hotspot"
  xml := anchor toolIface "request/set_cursor" "Attach must be confirmed by wl_surface.commit as usual."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c :=
    let (w, tool, t, cursor, id, wl) := c
    let (x, y) := cursor.pendingOffset.getD (0, 0)
    let cursor := {cursor with
      hotspotX := cursor.hotspotX - x, hotspotY := cursor.hotspotY - y, pendingOffset := none}
    let next := wl.commit
    let w := w.put id (.surface {next with mapped := next.buffer})
    .accept (update w tool (.tool {t with cursor := some cursor}))

private abbrev AxisFeedback := TabletWorld × Id × Axis × String × Serial

def axisFeedbackStale (kind : AxisKind) : Clause AxisFeedback (Decision Data) where
  id := kind.iface ++ ".set_feedback.stale"
  xml := anchor kind.iface "request/set_feedback"
    "Requests providing other serials than the most recent one will be ignored."
  phase := .effect
  guard := Guard.ofBool (fun (_, _, a, _, serial) => a.serial != some serial)
  effect c := .accept c.1

def axisFeedbackCurrent (kind : AxisKind) : Clause AxisFeedback (Decision Data) where
  id := kind.iface ++ ".set_feedback.current"
  xml := anchor kind.iface "request/set_feedback"
    "compositors may use this information to offer visual feedback"
  phase := .effect
  guard := Guard.ofBool (fun (_, _, a, _, serial) => a.serial == some serial)
  effect c :=
    let (w, id, a, text, _) := c
    .accept (update w id (.axis {a with feedback := some text}))

private def padFeedback : Clause TabletWorld (Decision Data) where
  id := "zwp_tablet_pad_v2.set_feedback.optional_display"
  xml := anchor padIface "request/set_feedback"
    "compositors may use this information to offer visual feedback on the button layout"
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect w := .accept w

private def destroyText : Resource → String
  | .manager | .seat _ | .pad _ | .group _ =>
    "Objects created from this object are unaffected and should be destroyed separately."
  | .tablet .. => "This destroys the client's resource for this tablet object."
  | .tool _ => "This destroys the client's resource for this tool object."
  | .axis a => match a.kind with
    | .ring => "This destroys the client's resource for this ring object."
    | .strip => "This destroys the client's resource for this strip object."
    | .dial => "This destroys the client's resource for this dial object."

def destroyClause (r : Resource) : Clause (TabletWorld × Id) (Decision Data) where
  id := r.iface ++ ".destroy.retire"
  xml := anchor r.iface "request/destroy" (destroyText r)
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c := .accept (destroyResource c.1 c.2 r)

def rememberModeSerial (w : TabletWorld) (group : Id) (serial : Serial) : TabletWorld :=
  let updateChild (entry : Id × Resource) := match entry with
    | (id, .axis a) =>
      if a.group == group then (id, Resource.axis {a with serial := some serial}) else entry
    | _ => entry
  w.withData ⟨w.data.resources.map updateChild⟩

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  if let .core (.bind _ _) := action then
    return if obj.iface == managerIface then some (Decision.ofClause bindManager (w, id)) else none
  if let .surface wl := obj then
    match action with
    | .core (.attach b x y) =>
      let some (tool, t, cursor) := cursorFor w id | return none
      if let some fault := attachError id wl x y then return some fault
      return some (Decision.ofClause cursorAttach (w, tool, t, cursor, id, wl, b, x, y))
    | .core .commit =>
      let some (tool, t, cursor) := cursorFor w id | return none
      return some (Decision.ofClause cursorCommit (w, tool, t, cursor, id, wl))
    | _ => return none
  let some r := resource w id | return none
  match r, action with
  | .manager, .protocol (.getSeat fresh seat) =>
    let some key := w.seatKey seat | return some badObject
    let args := (w, fresh, key)
    return some (if getTabletSeat.test args then Decision.ofClause getTabletSeat args else badObject)
  | .tool t, .protocol (.setCursor serial surface x y) =>
    return some (cursorDecision s id t serial surface x y)
  | .axis a, .protocol (.axisFeedback text serial) =>
    let args := (w, id, a, text, serial)
    let current := axisFeedbackCurrent a.kind
    let stale := axisFeedbackStale a.kind
    return some (if current.test args then Decision.ofClause current args else Decision.ofClause stale args)
  | .pad _, .protocol (.padFeedback _ _ _) =>
    return some (Decision.ofClause padFeedback w)
  | _, .core .destroy =>
    return some (Decision.ofClause (destroyClause r) (w, id))
  | _, _ => return none

inductive Observation where
  | deviceAdded (child : Id) (interface : String)
  | groupAdded (child : Id)
  | axisAdded (child : Id) (kind : AxisKind)
  | staticDescription (name : String) (value : Nat)
  | done | removed
  | proximityIn (serial : Serial) (tablet surface : Id)
  | proximityOut | down | up | motion
  | toolButton (button state : Nat)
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

def observationClause (iface element branch quote : String) (enabled : Bool)
    (effect : Unit → Except String TabletWorld) : Clause Unit (Except String TabletWorld) where
  id := iface ++ "." ++ element ++ "." ++ branch
  xml := anchor iface element quote
  phase := .state
  guard := Guard.ofBool (fun () => enabled)
  effect

def observeIf (iface element branch quote : String) (enabled : Bool)
    (problem : String) (effect : Unit → Except String TabletWorld) :
    Except String (TabletWorld × String) :=
  let rule := observationClause iface element branch quote enabled effect
  if rule.test () then (rule.effect ()).map (·, rule.id) else .error problem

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
    Except String (TabletWorld × String) := do
  let onTool := fun t => update w id (.tool t)
  let onPad := fun p => update w id (.pad p)
  let onGroup := fun g => update w id (.group g)
  let onAxis := fun a => update w id (.axis a)
  match r, event with
  | .seat seat, .deviceAdded child iface =>
    if iface == tabletIface then
      observeIf seatIface "event/tablet_added" "allocate" "This event only provides the object id of the tablet"
        true "" (fun () => announce w child (.tablet seat))
    else if iface == toolIface then
      observeIf seatIface "event/tool_added" "allocate" "This event only provides the object id of the tool"
        true "" (fun () => announce w child (.tool {seat}))
    else if iface == padIface then
      observeIf seatIface "event/pad_added" "allocate" "This event only provides the object id of the pad."
        true "" (fun () => announce w child (.pad {seat}))
    else throw "unknown tablet seat child"
  | .pad p, .groupAdded child =>
    observeIf padIface "event/group" "initial_group" "At least one group will be announced."
      (p.phase == .describing) "pad group announced outside initialization"
      (fun () => announce (onPad {p with groupAnnounced := true}) child (.group {pad := id}))
  | .group g, .axisAdded child kind =>
    let name := match kind with | .ring => "ring" | .strip => "strip" | .dial => "dial"
    observeIf groupIface ("event/" ++ name) "initial_axis"
      "This event is sent in the initial burst of events before the zwp_tablet_pad_group_v2.done event."
      (g.phase == .describing) "axis announced outside group initialization"
      (fun () => announce w child (.axis {kind, group := id}))
  | .tablet _ phase, .staticDescription name _ =>
    observeIf tabletIface ("event/" ++ name) "initial_description"
      "This event is sent in the initial burst of events before the zwp_tablet_v2.done event."
      (phase == .describing) "tablet description after done or removed" (fun () => .ok w)
  | .tablet seat phase, .done =>
    observeIf tabletIface "event/done" "complete" "This event is sent immediately to signal the end of the initial burst of descriptive events."
      (phase == .describing) "tablet done outside initialization"
      (fun () => .ok (update w id (.tablet seat .ready)))
  | .tablet seat _, .removed =>
    observeIf tabletIface "event/removed" "retire_device" "Sent when the tablet has been removed from the system."
      true "" (fun () => .ok (update w id (.tablet seat .removed)))
  | .tool t, .staticDescription name value =>
    let describe := fun branch guard problem effect =>
      observeIf toolIface ("event/" ++ name) branch
        "This event is sent in the initial burst of events before the zwp_tablet_tool_v2.done event."
        (t.phase == .describing && guard) problem effect
    if name == "type" then
      describe "tool_type" (value >= 320 && value <= 327) "tool type outside initialization or declared enum"
        (fun () => .ok (onTool {t with reportedType := true}))
    else if name == "hardware_serial" then
      describe "hardware_serial" true "tool hardware serial outside initialization"
        (fun () => .ok (onTool {t with hasHardwareSerial := true}))
    else if name == "capability" then
      observeIf toolIface "event/capability" "one_per_capability"
        "One event is sent for each extra capability available on this tool."
        (t.phase == .describing && value >= 1 && value <= 6 && !t.capabilities.contains value)
        "invalid or repeated tablet tool capability"
        (fun () => .ok (onTool {t with capabilities := value :: t.capabilities}))
    else describe "hardware_id" true "tool hardware ID outside initialization" (fun () => .ok w)
  | .tool t, .done =>
    observeIf toolIface "event/done" "complete" "This event signals the end of the initial burst of descriptive events."
      (t.phase == .describing && t.reportedType) "tool done outside a complete description"
      (fun () => .ok (onTool {t with phase := .ready}))
  | .tool t, .removed =>
    observeIf toolIface "event/removed" "proximity_out_first"
      "If the tool is currently in proximity, a proximity_out event will be sent before the removed event."
      (t.focus.isNone) "tool removed without leaving proximity"
      (fun () => .ok (update (endCursorUse w t.cursor) id (.tool {t with phase := .removed, cursor := none})))
  | .tool t, .proximityIn serial tablet surface =>
    let sameTablet := t.hasHardwareSerial || t.firstTablet.all (· == tablet)
    observeIf toolIface "event/proximity_in" "focus"
      "Notification that this tool is focused on a certain surface."
      (t.phase == .ready && t.focus.isNone && sameTablet && refsMatch w t.seat tablet surface)
      "proximity_in crossed lifecycle, focus, or tablet seat"
      (fun () => .ok (onTool {t with
        firstTablet := t.firstTablet.or (some tablet), focus := some (tablet, surface),
        serial := some serial, needsMotion := true}))
  | .tool t, .proximityOut =>
    observeIf toolIface "event/proximity_out" "unfocus"
      "Notification that this tool has either left proximity, or is no longer focused on a certain surface."
      (t.phase == .ready && t.focus.isSome && !t.needsMotion && !t.tipDown)
      "unpaired proximity_out or missing motion or up"
      (fun () => .ok (onTool {t with focus := none}))
  | .tool t, .down =>
    observeIf toolIface "event/down" "contact"
      "Sent whenever the tablet tool comes in contact with the surface of the tablet."
      (t.phase == .ready && t.focus.isSome && !t.needsMotion && !t.tipDown)
      "unpaired tool down or missing initial motion"
      (fun () => .ok (onTool {t with tipDown := true}))
  | .tool t, .up =>
    observeIf toolIface "event/up" "end_contact"
      "Sent whenever the tablet tool stops making contact with the surface of the tablet"
      (t.phase == .ready && t.tipDown) "tool up without down"
      (fun () => .ok (onTool {t with tipDown := false}))
  | .tool t, .motion =>
    observeIf toolIface "event/motion" "coordinates" "Sent whenever a tablet tool moves."
      (t.phase == .ready && t.focus.isSome) "tool motion without proximity"
      (fun () => .ok (onTool {t with needsMotion := false}))
  | .tool t, .toolButton button state =>
    observeIf toolIface "event/button" "record_state"
      "Sent whenever a button on the tool is pressed or released."
      (t.phase == .ready && !t.needsMotion && state <= 1) "invalid tool button event"
      (fun () =>
        let other := t.buttonsDown.filter (· != button)
        .ok (onTool {t with buttonsDown := if state == 1 then button :: other else other}))
  | .tool t, .toolAxis name value =>
    observeIf toolIface "event/capability" ("use_" ++ name)
      "One event is sent for each extra capability available on this tool."
      (t.phase == .ready && t.focus.isSome && !t.needsMotion &&
        t.capabilities.contains (axisCapability name) && validToolAxis name value)
      "undeclared, out-of-range, or unfocused tool axis" (fun () => .ok w)
  | .tool t, .frame =>
    observeIf toolIface "description" "frame"
      "Any events received before a zwp_tablet_tool_v2.frame event should be considered part of the same hardware state change."
      (t.phase == .ready && !t.needsMotion) "tool frame lacks initial motion or follows removal"
      (fun () => .ok w)
  | .pad p, .staticDescription "buttons" value =>
    observeIf padIface "event/buttons" "initial_count"
      "This event is only sent when at least one button is available."
      (p.phase == .describing && value > 0) "invalid pad button count"
      (fun () => .ok (onPad {p with buttonCount := value}))
  | .pad p, .staticDescription "path" _ =>
    observeIf padIface "event/path" "initial_path"
      "This event is sent in the initial burst of events before the zwp_tablet_pad_v2.done event."
      (p.phase == .describing) "pad path outside initialization" (fun () => .ok w)
  | .pad p, .done =>
    observeIf padIface "description" "complete"
      "the compositor will emit one event per group before emitting zwp_tablet_pad_v2.done."
      (p.phase == .describing && p.groupAnnounced) "pad done missing group or out of order"
      (fun () => .ok (onPad {p with phase := .ready}))
  | .pad p, .removed =>
    observeIf padIface "event/removed" "retire_device" "Sent when the pad has been removed from the system."
      true "" (fun () => .ok (onPad {p with phase := .removed, focus := none}))
  | .pad p, .padEnter tablet surface =>
    observeIf padIface "event/enter" "focus" "Notification that this pad is focused on the specified surface."
      (p.phase == .ready && p.focus.isNone && refsMatch w p.seat tablet surface)
      "pad enter crossed lifecycle, focus, or tablet seat"
      (fun () => .ok (onPad {p with focus := some (tablet, surface)}))
  | .pad p, .padLeave surface =>
    observeIf padIface "event/leave" "unfocus" "Notification that this pad is no longer focused on the specified surface."
      (p.phase == .ready && p.focus.any (fun f => f.2 == surface)) "unpaired pad leave"
      (fun () => .ok (onPad {p with focus := none}))
  | .pad p, .padButton button state =>
    observeIf padIface "event/button" "state" "Sent whenever the physical state of a button changes."
      (p.phase == .ready && button < p.buttonCount && state <= 1) "invalid pad button event"
      (fun () => .ok w)
  | .group g, .staticDescription "buttons" _ =>
    observeIf groupIface "event/buttons" "advertise_membership"
      "Compositors may broadcast this event in the case of changes to the mapping of these reserved buttons."
      (g.phase != .removed) "buttons on removed group" (fun () => .ok w)
  | .group g, .staticDescription "modes" value =>
    observeIf groupIface "event/modes" "initial_count" "This event is only sent when more than one mode is available."
      (g.phase == .describing && value > 1) "invalid pad group modes announcement"
      (fun () => .ok (onGroup {g with modeCount := value}))
  | .group g, .done =>
    observeIf groupIface "event/done" "complete" "This event is sent immediately to signal the end of the initial burst of descriptive events."
      (g.phase == .describing) "pad group done outside initialization"
      (fun () => .ok (onGroup {g with phase := .ready}))
  | .group g, .modeSwitch serial mode =>
    observeIf groupIface "event/mode_switch" "activate" "A mode applies to all buttons, rings, strips and dials in a group simultaneously"
      (g.phase == .ready && mode < g.modeCount) "invalid pad mode switch"
      (fun () => .ok (rememberModeSerial (onGroup {g with mode, serial := some serial}) id serial))
  | .axis a, .axisSource source =>
    observeIf a.kind.iface "event/source" "start_frame" "This event does not occur on its own."
      (a.kind != .dial && source == 1) "invalid tablet pad axis source"
      (fun () => .ok (onAxis {a with sourcePending := true}))
  | .axis a, .axisValue value =>
    let (name, quote) := match a.kind with
      | .ring => ("angle", "Sent whenever the angle on a ring changes.")
      | .strip => ("position", "The position is normalized to a range of [0, 65535]")
      | .dial => ("delta", "The value120 must not be zero.")
    observeIf a.kind.iface ("event/" ++ name) "record_value" quote
      (validAxis a.kind value) "out-of-range tablet pad axis value"
      (fun () => .ok (onAxis {a with activityPending := true}))
  | .axis a, .axisStop =>
    let quote := if a.kind == .ring then
      "event is sent to notify a client that the interaction with the ring has terminated."
      else "event is sent to notify a client that the interaction with the strip has terminated."
    observeIf a.kind.iface "event/stop" "end_interaction" quote
      (a.kind != .dial) "stop event on a pad dial"
      (fun () => .ok (onAxis {a with activityPending := true}))
  | .axis a, .frame =>
    let (element, quote) := if a.kind == .dial then
      ("event/frame", "Indicates the end of a set of events that represent one logical hardware dial event.")
      else ("event/source", "This event does not occur on its own.")
    observeIf a.kind.iface element "close_frame" quote
      (!a.sourcePending || a.activityPending) "tablet pad source without data in frame"
      (fun () => .ok (onAxis {a with sourcePending := false, activityPending := false}))
  | _, _ => throw "unexpected tablet event for resource"

def observeWithClause (w : TabletWorld) (id : Id) (event : Observation) :
    Except String (TabletWorld × String) :=
  match resource w id with
  | none => .error "event on unannounced tablet resource"
  | some r =>
    -- Tool removal explicitly ends events; removed tablets and pads await destruction.
    if r.removed then .error "event on removed tablet resource" else observePresent w id r event

def observe (w : TabletWorld) (id : Id) (event : Observation) : Except String TabletWorld :=
  (observeWithClause w id event).map Prod.fst

end Wayland.TabletV2
