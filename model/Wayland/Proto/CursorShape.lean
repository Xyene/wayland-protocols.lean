import Wayland.Core
import Wayland.Wire.CursorShape

namespace Wayland.CursorShape

open Wire.wp_cursor_shape_device_v1

def managerIface := "wp_cursor_shape_manager_v1"
def deviceIface := "wp_cursor_shape_device_v1"
def interfaces := [managerIface, deviceIface]

inductive Source where
  | pointer (object : Id) (seat : Option Id)
  | tablet (object : Id)
  deriving BEq, Repr

inductive Target where
  | pointer (seat : Id)
  | tablet (object : Id)
  deriving BEq, Repr

def Source.target : Source → Option Target
  | .pointer _ seat => seat.map Target.pointer
  | .tablet id => some (.tablet id)

structure Device where
  source : Source
  version : Nat
  inert : Bool := false
  deriving BEq, Repr

structure Proximity where
  serial : Option Serial := none
  surface : Option Id := none
  removed : Bool := false
  deriving Repr

inductive Cursor where
  | shape (value : Nat)
  | surface (object : Option Id)
  deriving BEq, Repr

structure Data where
  managers : List (Id × Nat) := []
  devices : List (Id × Device) := []
  pointerSeats : List (Id × Id) := []
  pointerCaps : List (Id × Bool) := []
  retiredPointers : List Id := []
  proximity : List (Id × Proximity) := []
  -- The last effective request we can establish on this connection.
  -- Server-side cursor selection remains outside the observation projection.
  cursors : List (Target × Cursor) := []

abbrev ShapeState := State Data
abbrev ShapeWorld := World Data

inductive Op where
  | getPointer (device pointer : Id)
  | getTablet (device tool : Id)
  | setShape (serial : Serial) (shape : Nat)
  deriving Repr

def store [BEq α] (entries : List (α × β)) (key : α) (value : β) : List (α × β) :=
  (key, value) :: entries.filter (·.1 != key)

def erase [BEq α] (entries : List (α × β)) (key : α) : List (α × β) :=
  entries.filter (·.1 != key)

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/cursor-shape/cursor-shape-v1.xml", iface, element, quote⟩

def sourceLive (w : ShapeWorld) : Source → Bool
  | .pointer id _ => w.liveRecipient ⟨id, "wl_pointer", "", []⟩
  | .tablet id => w.liveRecipient ⟨id, "zwp_tablet_tool_v2", "", []⟩

def learnPointer (w : ShapeWorld) (seatObject pointer : Id) : ShapeWorld :=
  match w.seatKey seatObject with
  | some key =>
    if sourceLive w (.pointer pointer (some key)) then
      w.withData {w.data with pointerSeats := store w.data.pointerSeats pointer key}
    else w
  | none => w

structure Binding where
  world : ShapeWorld
  object : Id
  version : Nat

def bindManager : Clause Binding (Decision Data) where
  id := "wp_cursor_shape_manager_v1.bind.manager"
  xml := anchor managerIface "description"
    "This global offers an alternative, optional way to set cursor images."
  phase := .receiver
  guard := Guard.ofDecidable fun c => 0 < c.version ∧ c.version ≤ Wire.wp_cursor_shape_manager_v1.version
  effect c := .accept ((c.world.put c.object (.foreign managerIface)).withData
    {c.world.data with managers := store c.world.data.managers c.object c.version})

structure Constructor where
  world : ShapeWorld
  newId : Id
  version : Nat
  source : Source

private def createDevice (c : Constructor) : Decision Data :=
  .accept ((c.world.put c.newId (.foreign deviceIface)).withData
    {c.world.data with devices := store c.world.data.devices c.newId ⟨c.source, c.version, false⟩})

def createPointer : Clause Constructor (Decision Data) where
  id := "wp_cursor_shape_manager_v1.get_pointer.create"
  xml := anchor managerIface "request/get_pointer"
    "Obtain a wp_cursor_shape_device_v1 for a wl_pointer object."
  phase := .arguments
  guard := Guard.ofBool fun c => c.world.fresh c.newId && sourceLive c.world c.source &&
    (match c.source with | .pointer .. => true | _ => false)
  effect := createDevice

def createTablet : Clause Constructor (Decision Data) where
  id := "wp_cursor_shape_manager_v1.get_tablet_tool_v2.create"
  xml := anchor managerIface "request/get_tablet_tool_v2"
    "Obtain a wp_cursor_shape_device_v1 for a zwp_tablet_tool_v2 object."
  phase := .arguments
  guard := Guard.ofBool fun c => c.world.fresh c.newId && sourceLive c.world c.source &&
    (match c.source with | .tablet _ => true | _ => false)
  effect := createDevice

structure Retirement where
  world : ShapeWorld
  object : Id

def destroyManager : Clause Retirement (Decision Data) where
  id := "wp_cursor_shape_manager_v1.destroy.retire"
  xml := anchor managerIface "request/destroy" "Destroy the cursor shape manager."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.world.kill c.object).withData
    {c.world.data with managers := erase c.world.data.managers c.object})

def destroyDevice : Clause Retirement (Decision Data) where
  id := "wp_cursor_shape_device_v1.destroy.retire"
  xml := anchor deviceIface "request/destroy" "The device cursor shape remains unchanged."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept ((c.world.kill c.object).withData
    {c.world.data with devices := erase c.world.data.devices c.object})

structure Capability where
  world : ShapeWorld
  seat : Id
  available : Bool

def observedRemoval (c : Capability) : Bool :=
  c.world.data.pointerCaps.lookup c.seat == some true && !c.available

private def hasActiveDevice (d : Data) (targets : Source → Bool) : Bool :=
  d.devices.any fun (_, device) => !device.inert && targets device.source

private def makeInert (d : Data) (targets : Source → Bool) : Data :=
  {d with devices := d.devices.map fun (id, device) =>
    (id, if targets device.source then {device with inert := true} else device)}

def capabilityRemoval : Clause Capability Data where
  id := "wp_cursor_shape_device_v1.pointer_capability_removed.inert"
  xml := anchor managerIface "request/get_pointer"
    "When the pointer capability is removed from the wl_seat, the wp_cursor_shape_device_v1 object becomes inert."
  phase := .state
  guard := Guard.ofBool fun c => observedRemoval c &&
    hasActiveDevice c.world.data (fun source => source.target == some (.pointer c.seat))
  effect c := makeInert c.world.data (fun source => source.target == some (.pointer c.seat))

def observeCapability (c : Capability) : ShapeWorld :=
  let d := if capabilityRemoval.test c then capabilityRemoval.effect c else c.world.data
  let retiredPointers := if observedRemoval c then
      (d.pointerSeats.filterMap fun (id, seat) => if seat == c.seat then some id else none) ++ d.retiredPointers
    else d.retiredPointers
  c.world.withData {d with pointerCaps := store d.pointerCaps c.seat c.available, retiredPointers}

structure ToolRemoval where
  world : ShapeWorld
  object : Id

def tabletRemoval : Clause ToolRemoval Data where
  id := "wp_cursor_shape_device_v1.tablet_removed.inert"
  xml := anchor managerIface "request/get_tablet_tool_v2"
    "When the zwp_tablet_tool_v2 is removed, the wp_cursor_shape_device_v1 object becomes inert."
  phase := .state
  guard := Guard.ofBool fun c => sourceLive c.world (.tablet c.object) &&
    hasActiveDevice c.world.data (· == .tablet c.object)
  effect c := makeInert c.world.data (· == .tablet c.object)

def observeToolRemoval (c : ToolRemoval) : ShapeWorld :=
  let d := if tabletRemoval.test c then tabletRemoval.effect c else c.world.data
  c.world.withData {d with proximity := store d.proximity c.object {removed := true}}

def observeProximity (w : ShapeWorld) (object : Id) (focus : Option (Serial × Id)) : ShapeWorld :=
  let prev := (w.data.proximity.lookup object).getD {}
  let next := match focus with
    | some (serial, surface) => {prev with serial := some serial, surface := some surface}
    | none => {prev with surface := none}
  w.withData {w.data with proximity := store w.data.proximity object next}

-- The generated wire definitions provide the endpoints and entry versions.
-- XML currently assigns each integer in the first range, then adds two in v2.
def shapeValid (version value : Nat) : Bool :=
  let inRange := Enum_shape.default.value.toNat ≤ value && value ≤ Enum_shape.zoom_out.value.toNat
  (inRange && Enum_shape.default.since ≤ version) ||
    (value == Enum_shape.dnd_ask.value.toNat && Enum_shape.dnd_ask.since ≤ version) ||
    (value == Enum_shape.all_resize.value.toNat && Enum_shape.all_resize.since ≤ version)

def latestEnter (inputs : InputState) (seat : Id) : Option Serial :=
  (inputs.serials.find? fun e => e.seat == seat && e.kind == .pointerEnter).map (·.serial)

def latestPointingEvent (inputs : InputState) (seat : Id) : Option SerialKind :=
  (inputs.serials.find? fun e => e.seat == seat &&
    [SerialKind.pointerEnter, .pointerLeave].contains e.kind).map (·.kind)

def latestSerial (s : ShapeState) : Target → Option Serial
  | .pointer seat => latestEnter s.input seat
  | .tablet object => (s.world.data.proximity.lookup object).bind (·.serial)

def observedFocus (s : ShapeState) : Target → Option Bool
  | .pointer seat =>
    if (s.input.focused seat .pointer).isSome then some true
    else if latestPointingEvent s.input seat == some .pointerLeave then some false
    else none
  | .tablet object => do
    let tool ← s.world.data.proximity.lookup object
    match tool.surface with
    | some surface => if (s.world.surface surface).isSome then some true else none
    | none => if tool.serial.isSome then some false else none

def sourceActivityUnknown (d : Data) : Source → Bool
  | .pointer id seat => d.retiredPointers.contains id ||
      seat.any (fun key => d.pointerCaps.lookup key == some false)
  | .tablet object => (d.proximity.lookup object).any (·.removed)

def sourceAvailable (s : ShapeState) (src : Source) : Bool :=
  sourceLive s.world src && src.target.isSome && !sourceActivityUnknown s.world.data src

structure SetShape where
  state : ShapeState
  object : Id
  device : Device
  serial : Serial
  value : Nat

def SetShape.available (c : SetShape) : Bool := !c.device.inert && sourceAvailable c.state c.device.source

def SetShape.matchingSerial (c : SetShape) : Option Bool :=
  c.device.source.target.bind fun target =>
    match target, latestSerial c.state target with
    | _, some serial => some (serial == c.serial)
    -- No enter was sent on this seat, so no serial can match the latest one.
    | .pointer _, none => some false
    | .tablet _, none => none

def SetShape.focus (c : SetShape) : Option Bool :=
  c.device.source.target.bind (observedFocus c.state)

def setInactive : Clause SetShape (Decision Data) where
  id := "wp_cursor_shape_device_v1.set_shape.inert"
  xml := anchor managerIface "request/get_pointer"
    "When the pointer capability is removed from the wl_seat, the wp_cursor_shape_device_v1 object becomes inert."
  phase := .state
  guard := Guard.ofBool (·.device.inert)
  effect c := .accept c.state.world

def staleSerial : Clause SetShape (Decision Data) where
  id := "wp_cursor_shape_device_v1.set_shape.ignore_serial"
  xml := anchor deviceIface "request/set_shape"
    "The serial parameter must match the latest wl_pointer.enter or zwp_tablet_tool_v2.proximity_in serial number sent to the client. Otherwise the request will be ignored."
  phase := .state
  guard := Guard.ofBool (fun c => c.available && c.matchingSerial == some false)
  effect c := .accept c.state.world

def invalidShape : Clause SetShape (Decision Data) where
  id := "wp_cursor_shape_device_v1.set_shape.invalid_shape"
  xml := anchor deviceIface "request/set_shape"
    "The \"shape\" argument must be a valid enum entry, otherwise the invalid_shape protocol error is raised."
  phase := .state
  guard := Guard.ofBool (fun c => c.available && !shapeValid c.device.version c.value)
  effect c := err c.object deviceIface Enum_error.invalid_shape.value

def noFocus : Clause SetShape (Decision Data) where
  id := "wp_cursor_shape_device_v1.set_shape.unfocused"
  xml := anchor deviceIface "request/set_shape"
    "The cursor actually changes only if the input device focus is one of the requesting client's surfaces."
  phase := .effect
  guard := Guard.ofBool fun c =>
    c.available && c.matchingSerial == some true && shapeValid c.device.version c.value &&
      c.focus == some false
  effect c := .accept c.state.world

def changeShape : Clause SetShape (Decision Data) where
  id := "wp_cursor_shape_device_v1.set_shape.replace"
  xml := anchor deviceIface "request/set_shape"
    "If any, the previous cursor image (surface or shape) is replaced."
  phase := .effect
  guard := Guard.ofBool fun c =>
    c.available && c.matchingSerial == some true && shapeValid c.device.version c.value &&
      c.focus == some true
  effect c :=
    let w := c.state.world
    let next := c.device.source.target.elim w.data.cursors
      (fun target => store w.data.cursors target (.shape c.value))
    .accept (w.withData {w.data with cursors := next})

def setShape (c : SetShape) : Decision Data :=
  if setInactive.test c then Decision.ofClause setInactive c
  else if !c.available then .gap {name := "cursorShape.sourceActivityUnknown"}
  else if c.matchingSerial.isNone then .gap {name := "cursorShape.latestSerialUnobserved"}
  else
    match Clause.active [staleSerial, invalidShape] .state [] c with
    | [rule] => Decision.ofClause rule c
    | [] =>
      if changeShape.test c then Decision.ofClause changeShape c
      else if noFocus.test c then Decision.ofClause noFocus c
      else .gap {name := "cursorShape.focusUnobserved"}
    | rules => (.gap {name := "cursorShape.invalidAndStale"} : Decision Data).withClauses (rules.map (·.id))

-- Other cursor protocols can displace an observed shape for the same input.
-- If the other request could have applied with missing evidence, clear the
-- remembered result until the next effective request.
def observeCursorSurface (s : ShapeState) (src : Source) (serial : Serial)
    (surface : Option Id) : ShapeState :=
  match src.target with
  | none => s
  | some target =>
    let w := s.world
    let cursors := match latestSerial s target, observedFocus s target with
      | some previous, some true =>
        if previous == serial then store w.data.cursors target (.surface surface) else w.data.cursors
      | some previous, _ =>
        if previous == serial then erase w.data.cursors target else w.data.cursors
      | none, _ => erase w.data.cursors target
    {s with world := w.withData {w.data with cursors}}

private def construct (w : ShapeWorld) (manager newId : Id) (src : Source) : Decision Data :=
  match w.data.managers.lookup manager with
  | none => badObject
  | some version =>
    let c := ⟨w, newId, version, src⟩
    let rule := match src with | .pointer .. => createPointer | .tablet _ => createTablet
    if !rule.test c then .gap {name := "cursorShape.invalidConstructorArguments", requiresError := true}
    else if sourceActivityUnknown w.data src then .gap {name := "cursorShape.inactiveConstructorSource"}
    else Decision.ofClause rule c

def rules : Rules Data Op := fun s id object action => do
  let .foreign iface := object | none
  let w := s.world
  if iface == managerIface then
    match action with
    | .core (.bind _ version) =>
      let c := ⟨w, id, version⟩
      return if bindManager.test c then Decision.ofClause bindManager c
        else .gap {name := "cursorShape.unsupportedBindVersion"}
    | .core .destroy => return Decision.ofClause destroyManager ⟨w, id⟩
    | .protocol (.getPointer newId pointer) =>
      return construct w id newId (.pointer pointer (w.data.pointerSeats.lookup pointer))
    | .protocol (.getTablet newId tool) => return construct w id newId (.tablet tool)
    | _ => return badMethod
  else if iface == deviceIface then
    match action with
    | .core .destroy => return Decision.ofClause destroyDevice ⟨w, id⟩
    | .protocol (.setShape serial value) =>
      let some device := w.data.devices.lookup id | return badObject
      return setShape ⟨s, id, device, serial, value⟩
    | _ => return badMethod
  else none

def step := Wayland.step rules

end Wayland.CursorShape
