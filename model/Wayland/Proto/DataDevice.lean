import Wayland.Core
import Wayland.Wire.DataDevice

namespace Wayland.DataDevice

abbrev manager := "wl_data_device_manager"
abbrev device := "wl_data_device"
abbrev source := "wl_data_source"
abbrev offer := "wl_data_offer"
def dragIcon : Role := "wl_data_device-icon"

inductive SourceUse where
  | selection | drag
  deriving Repr, BEq

structure Source where
  version : Nat
  mimes : List String := []
  actions : Option Nat := none
  used : Option SourceUse := none
  cancelled : Bool := false
  dropPerformed : Bool := false
  action : Nat := 0
  finished : Bool := false
  deriving Repr

inductive OfferPhase where
  | announced | selection | dragging | dropped | expired | finished
  deriving Repr, BEq, DecidableEq

structure Offer where
  deviceId : Id
  version : Nat
  phase : OfferPhase := .announced
  mimes : List String := []
  accepted : Option String := none
  sourceMask : Option Nat := none
  destinationMask : Option Nat := none
  preferred : Nat := 0
  action : Nat := 0
  localSource : Option Id := none
  deriving Repr

structure Device where
  version : Nat
  seat : Id
  selection : Option Id := none
  dragFocused : Bool := false
  dragOffer : Option Id := none
  deriving Repr

structure Drag where
  sourceId : Option Id
  origin : Id
  icon : Option Id
  serial : Serial
  deriving Repr

structure Data where
  managers : List (Id × Nat) := []
  devices : List (Id × Device) := []
  sources : List (Id × Source) := []
  offers : List (Id × Offer) := []
  drags : List (Id × Drag) := []
  deriving Repr

abbrev DState := State Data

inductive Op where
  | createSource (newId : Id)
  | getDevice (newId seat : Id)
  | sourceOffer (mime : String)
  | sourceActions (mask : Nat)
  | setSelection (sourceId : Option Id) (serial : Serial)
  | startDrag (sourceId : Option Id) (origin : Id) (icon : Option Id) (serial : Serial)
  | offerAccept (serial : Serial) (mime : Option String)
  | offerReceive (mime : String)
  | offerFinish
  | offerActions (mask preferred : Nat)
  deriving Repr

def remove (entries : List (Id × α)) (id : Id) : List (Id × α) :=
  entries.filter (·.1 != id)

def store (entries : List (Id × α)) (id : Id) (value : α) : List (Id × α) :=
  (id, value) :: remove entries id

def update (entries : List (Id × α)) (id : Id) (f : α → α) : List (Id × α) :=
  (entries.lookup id).elim entries (fun value => store entries id (f value))

def World.putDevice (w : World Data) (id : Id) (d : Device) : World Data :=
  w.withData {w.data with devices := store w.data.devices id d}

def World.putSource (w : World Data) (id : Id) (d : Source) : World Data :=
  w.withData {w.data with sources := store w.data.sources id d}

def World.putOffer (w : World Data) (id : Id) (d : Offer) : World Data :=
  w.withData {w.data with offers := store w.data.offers id d}

def usedSource (s : Source) (use : SourceUse) : Source :=
  {s with used := some use}

def World.useSource (w : World Data) (id : Option Id) (use : SourceUse) : World Data :=
  id.elim w fun id => w.withData
    {w.data with sources := update w.data.sources id (usedSource · use)}

def gap (reason : String) (requiresError : Bool := false) : Decision Data :=
  .gap ⟨s!"dataDevice.{reason}", requiresError⟩

def validMask (value : Nat) : Bool := value <= 7

def singleAction (value : Nat) : Bool := [0, 1, 2, 4].contains value

def activeTouchGrab (input : InputState) (seat origin : Id) (serial : Serial) : Bool :=
  input.contacts.any fun ((key, contact), surface) =>
    key == seat && surface == origin &&
      (input.presses.find? fun p =>
        p.kind == .touch && p.seat == key && p.contact == some contact).any
          (fun p => p.serial == serial && p.surface == some origin)

def activeGrab (input : InputState) (seat origin : Id) (serial : Serial) : Bool :=
  (input.pointerGrab seat).any (fun p => p.serial == serial && p.surface == some origin) ||
    activeTouchGrab input seat origin serial

def maskActionFault (mask preferred : Nat) : Bool :=
  !singleAction preferred || (preferred != 0 && preferred &&& mask != preferred)

def finishFault (o : Offer) : Option String :=
  if o.phase = .finished then some "afterFinish"
  else if o.phase = .announced then some "offerPurpose"
  else if o.phase = .selection then some "finishSelection"
  else if o.phase ≠ .dropped ∨ o.accepted = none ∨ o.action = 0 ∨ o.action = 4 then
    some "invalidFinish"
  else none

def finishRule (w : World Data) (id : Id) (o : Offer) : Decision Data :=
  -- “If ... finish ... is received for a non drag and drop operation,
  -- the invalid_finish protocol error is raised.” “It is also an error
  -- to perform this request after a NULL mime type has been set ... or no
  -- action was received”. invalid_finish: “finish request was called untimely”.
  match finishFault o with
  | some "finishSelection" | some "invalidFinish" =>
    err id offer Wire.wl_data_offer.Enum_error.invalid_finish.value
  | some "afterFinish" => gap "afterFinish" true
  | some reason => gap reason
  | none =>
    -- “Upon receiving this request, the compositor will emit
    -- wl_data_source.dnd_finished on the drag source client.”
    let finished := o.localSource.toList.filterMap fun sourceId =>
      if (w.data.sources.lookup sourceId).any (fun s => s.version >= 3) then
        some {messages := [⟨sourceId, source, "dnd_finished", []⟩]}
      else none
    .accept (World.putOffer w id {o with phase := .finished}) finished

def sourceActionsRule (w : World Data) (id : Id) (src : Source) (mask : Nat) : Decision Data :=
  -- “The dnd_actions argument must contain only values expressed in the
  -- wl_data_device_manager.dnd_actions enum”. “This request must be made
  -- once only ... before wl_data_device.start_drag”.
  if !validMask mask then err id source Wire.wl_data_source.Enum_error.invalid_action_mask.value
  else if src.actions.isSome || src.used.isSome then gap "sourceActionsTiming" true
  else .accept (World.putSource w id {src with actions := some mask})

def offerRule (w : World Data) (id : Id) (o : Offer) (op : Op) : Decision Data :=
  if o.phase == .finished then
    -- “It is a client error to perform other requests than
    -- wl_data_offer.destroy after [finish]”.
    gap "afterFinish" true
  else if o.phase == .expired then gap "expiredOffer"
  else match op with
  | .offerAccept _ mime =>
    -- “Indicate that the client can accept the given mime type, or
    -- NULL for not accepted.”
    if mime.any (!o.mimes.contains ·) then gap "unofferedMime"
    else .accept (World.putOffer w id {o with accepted := mime})
  | .offerReceive mime =>
    -- “This request may happen multiple times ... both before and after
    -- wl_data_device.drop.”
    if !o.mimes.contains mime then gap "unofferedMime" else .accept w
  | .offerFinish =>
    -- The request was added in version 3.
    if o.version < 3 then badMethod else finishRule w id o
  | .offerActions mask preferred =>
    -- “This request can only be made on drag-and-drop offers, a
    -- protocol error will be raised otherwise.”
    if o.version < 3 then badMethod
    else if o.phase == .announced then gap "offerPurpose"
    else if o.phase == .selection then err id offer Wire.wl_data_offer.Enum_error.invalid_offer.value
    else if !validMask mask then err id offer Wire.wl_data_offer.Enum_error.invalid_action_mask.value
    else if maskActionFault mask preferred then err id offer Wire.wl_data_offer.Enum_error.invalid_action.value
    -- “If the preferred action is not in the wl_data_offer.source_actions
    -- mask, an error will be raised” while resolving an ask action.
    else if o.phase == .dropped && o.action == 4 &&
      o.sourceMask.any (fun sourceMask => (preferred &&& sourceMask) != preferred) then
        gap "askActionMismatch" true
    else .accept (World.putOffer w id {o with destinationMask := some mask, preferred})
  | _ => badMethod

def selectionRule (w : World Data) (sourceId : Option Id) : Decision Data := Id.run do
  -- “To unset the selection, set the source to NULL.”
  let some srcId := sourceId | return .accept w
  let some src := w.data.sources.lookup srcId | return badObject
  -- “Attempting to reuse a previously-used source may send a used_source error.”
  if src.used.isSome then return gap "usedSource"
  if src.cancelled then return gap "cancelledSource"
  -- “Attempting to use the source other than for drag-and-drop will raise a
  -- protocol error” after setting source actions.
  if src.actions.isSome then return gap "selectionWithActions" true
  return .accept (World.useSource w (some srcId) .selection)

def startDragRule (s : DState) (id : Id) (d : Device)
    (sourceId : Option Id) (origin : Id) (icon : Option Id) (serial : Serial) : Decision Data := Id.run do
  let w := s.world
  if (w.surface origin).isNone || icon.any (fun i => (w.surface i).isNone) then return badObject
  if sourceId.any (fun i => (w.data.sources.lookup i).isNone) then return badObject
  -- “If the icon surface already has another role, it raises a protocol error.”
  let roleConflict := icon.any (s.roleConflicts · dragIcon)
  let valid := activeGrab s.input d.seat origin serial
  let observed := s.input.presses.any (·.serial == serial)
  if roleConflict && (valid || !observed) then
    return err id device Wire.wl_data_device.Enum_error.role.value
  -- “The client must have an active implicit grab that matches the serial.”
  -- The XML supplies no disposition or role-assignment ordering on failure.
  if !valid then return if observed then gap "invalidGrab" else gap "unobservedGrab"
  if sourceId.any (fun n => (w.data.sources.lookup n).any (·.used.isSome)) then
    return gap "usedSource"
  if sourceId.any (fun n => (w.data.sources.lookup n).any (·.cancelled)) then
    return gap "cancelledSource"
  if (w.data.drags.lookup d.seat).isSome then return gap "overlappingDrag"
  -- “The icon surface is given the role of a drag-and-drop icon.”
  -- start_drag creates no separate role resource.
  let w := World.useSource w sourceId .drag
  let w := w.withData {w.data with drags := store w.data.drags d.seat ⟨sourceId, origin, icon, serial⟩}
  return .accept w [] (icon.map fun icon => (icon, dragIcon))

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  let iface := obj.iface
  match iface, action with
  | "wl_data_device_manager", .core (.bind _ version) =>
    return some (.accept ((w.put id obj).withData
      {w.data with managers := store w.data.managers id version}))
  | "wl_data_device_manager", .protocol (.createSource newId) =>
    -- “Create a new data source.”
    let some version := w.data.managers.lookup id | return some badObject
    return some (if w.fresh newId then
      .accept (World.putSource (w.put newId (.foreign source)) newId {version}) else badObject)
  | "wl_data_device_manager", .protocol (.getDevice newId seatId) =>
    -- “Create a new data device for a given seat.”
    let some version := w.data.managers.lookup id | return some badObject
    let some seat := w.seatKey seatId | return some badObject
    return some (if w.fresh newId then
      .accept (World.putDevice (w.put newId (.foreign device)) newId {version, seat}) else badObject)
  | "wl_data_device_manager", .core .destroy =>
    -- since="4": “This has no effect on any other objects.”
    return some (if (w.data.managers.lookup id).any (· >= 4) then
      .accept ((w.kill id).withData {w.data with managers := remove w.data.managers id})
      else badMethod)
  | "wl_data_source", .protocol (.sourceOffer mime) =>
    -- “This request adds a mime type to the set ... advertised to targets.”
    let some src := w.data.sources.lookup id | return some badObject
    return some (if src.cancelled || src.finished then gap "cancelledSource" else
      .accept (World.putSource w id {src with mimes := mime :: src.mimes}))
  | "wl_data_source", .protocol (.sourceActions mask) =>
    let some src := w.data.sources.lookup id | return some badObject
    return some (if src.version < 3 then badMethod else sourceActionsRule w id src mask)
  | "wl_data_source", .core .destroy =>
    -- “Destroy the data source.” “If source is destroyed, the drag-and-drop
    -- session will be cancelled.”
    return some (.accept ((w.kill id).withData {w.data with
      sources := remove w.data.sources id
      drags := w.data.drags.filter (fun (_, d) => d.sourceId != some id)}))
  | "wl_data_device", .protocol (.setSelection sourceId _) =>
    return some (selectionRule w sourceId)
  | "wl_data_device", .protocol (.startDrag sourceId origin icon serial) =>
    let some d := w.data.devices.lookup id | return some badObject
    return some (startDragRule s id d sourceId origin icon serial)
  | "wl_data_device", .core .destroy =>
    -- since="2": “This request destroys the data device.”
    return some (if (w.data.devices.lookup id).any (fun d => d.version >= 2) then
      .accept ((w.kill id).withData {w.data with devices := remove w.data.devices id})
      else badMethod)
  | "wl_data_offer", .protocol op =>
    let some o := w.data.offers.lookup id | return some badObject
    return some (offerRule w id o op)
  | "wl_data_offer", .core .destroy =>
    -- “Destroy the data offer.”
    return some (.accept ((w.kill id).withData {w.data with offers := remove w.data.offers id}))
  | _, _ => return none

end Wayland.DataDevice
