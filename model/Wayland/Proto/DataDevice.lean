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
  askChoice : Option Nat := none
  localSource : Option Id := none
  deriving Repr

structure Device where
  version : Nat
  seat : Id
  selection : Option Id := none
  dragFocused : Bool := false
  dragDropped : Bool := false
  dragOffer : Option Id := none
  -- A selection event arrived since the seat's last keyboard enter or leave.
  selectionSinceFocus : Bool := false
  -- A selection source of version 2 or older was cancelled, so another
  -- source must have replaced the selection.
  replacementOwed : Bool := false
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
  -- Seats whose wl_keyboard enter this client has seen without a later leave.
  keyboardSeats : List Id := []
  deriving Repr

abbrev DState := State Data

inductive Op where
  | createSource (newId : Id)
  | getDevice (newId seat : Id)
  | sourceOffer (mime : String)
  | sourceActions (mask : Nat)
  | setSelection (sourceId : Option Id) (serial : Serial) (applied : Bool := true)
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

def Offer.finalAction (o : Offer) : Nat :=
  if o.action == 4 then o.askChoice.getD 4 else o.action

def finishFault (o : Offer) : Option String :=
  if o.phase = .finished then some "afterFinish"
  else if o.phase = .announced then some "offerPurpose"
  else if o.phase = .selection then some "finishSelection"
  else if o.phase ≠ .dropped ∨ o.accepted = none ∨ o.finalAction = 0 ∨ o.finalAction = 4 then
    some "invalidFinish"
  else none

private def requestAnchor (iface name quote : String) : XmlAnchor :=
  ⟨"wayland/wayland.xml", iface, s!"request/{name}", quote⟩

def activeCheck (c : Clause C (Decision Data)) (ctx : C) : Option (Decision Data) :=
  if c.test ctx then some (Decision.ofClause c ctx) else none

def resolveChecks (overlap : String) (clauses : List (Clause C (Decision Data)))
    (ctx : C) : Option (Decision Data) :=
  match Clause.active clauses .state [] ctx with
  | [] => none
  | [c] => some (Decision.ofClause c ctx)
  | active =>
    let mandatory := active.any fun c => match c.effect ctx with
      | .reject .. => true
      | .gap reason _ => reason.requiresError
      | .accept .. => false
    some ((gap overlap mandatory).withClauses (active.map (·.id)))

structure OfferContext where
  world : World Data
  id : Id
  value : Offer

private def invalidFinish : Clause OfferContext (Decision Data) where
  id := "wl_data_offer.finish.invalid_finish"
  xml := requestAnchor offer "finish"
    "If wl_data_offer.finish request is received for a non drag and drop operation, the invalid_finish protocol error is raised."
  phase := .state
  guard := Guard.ofBool fun c => finishFault c.value == some "finishSelection"
  effect c := err c.id offer Wire.wl_data_offer.Enum_error.invalid_finish.value

private def untimelyFinish : Clause OfferContext (Decision Data) where
  id := "wl_data_offer.finish.untimely"
  xml := ⟨"wayland/wayland.xml", offer, "enum/error/entry/invalid_finish", "finish request was called untimely"⟩
  phase := .state
  guard := Guard.ofBool fun c => finishFault c.value == some "invalidFinish"
  effect c := err c.id offer Wire.wl_data_offer.Enum_error.invalid_finish.value

private def completeFinish : Clause OfferContext (Decision Data) where
  id := "wl_data_offer.finish.complete"
  xml := requestAnchor offer "finish"
    "Upon receiving this request, the compositor will emit wl_data_source.dnd_finished on the drag source client."
  phase := .effect
  guard := Guard.ofBool fun c => (finishFault c.value).isNone
  effect c :=
    let finished := c.value.localSource.toList.filterMap fun sourceId =>
      if (c.world.data.sources.lookup sourceId).any (fun s => s.version >= 3) then
        some {messages := [⟨sourceId, source, "dnd_finished", []⟩]}
      else none
    .accept (World.putOffer c.world c.id {c.value with phase := .finished}) finished

def finishRule (w : World Data) (id : Id) (o : Offer) : Decision Data :=
  let c : OfferContext := ⟨w, id, o⟩
  ((activeCheck invalidFinish c).or (activeCheck untimelyFinish c) |>.or
    (activeCheck completeFinish c)).getD (gap ((finishFault o).getD "offerPurpose") (o.phase == .finished))

structure SourceActionContext where
  world : World Data
  id : Id
  value : Source
  mask : Nat

def sourceMask : Clause SourceActionContext (Decision Data) where
  id := "wl_data_source.set_actions.invalid_action_mask"
  xml := requestAnchor source "set_actions"
    "The dnd_actions argument must contain only values expressed in the wl_data_device_manager.dnd_actions enum, otherwise it will result in a protocol error."
  phase := .state
  guard := Guard.ofBool fun c => !validMask c.mask
  effect c := err c.id source Wire.wl_data_source.Enum_error.invalid_action_mask.value

def sourceTiming : Clause SourceActionContext (Decision Data) where
  id := "wl_data_source.set_actions.timing"
  xml := requestAnchor source "set_actions"
    "This request must be made once only, and can only be made on sources used in drag-and-drop, so it must be performed before wl_data_device.start_drag."
  phase := .state
  guard := Guard.ofBool fun c => c.value.actions.isSome || c.value.used.isSome
  effect _ := gap "sourceActionsTiming" true

private def sourceActions : Clause SourceActionContext (Decision Data) where
  id := "wl_data_source.set_actions.record"
  xml := requestAnchor source "set_actions"
    "Sets the actions that the source side client supports for this operation."
  phase := .effect
  guard := Guard.ofBool fun c => validMask c.mask && !sourceTiming.test c
  effect c := .accept (World.putSource c.world c.id {c.value with actions := some c.mask})

def sourceActionsRule (w : World Data) (id : Id) (src : Source) (mask : Nat) : Decision Data :=
  let c : SourceActionContext := ⟨w, id, src, mask⟩
  (resolveChecks "sourceFaultOverlap" [sourceMask, sourceTiming] c).getD
    (Decision.ofClause sourceActions c)

private def acceptMime : Clause (OfferContext × Option String) (Decision Data) where
  id := "wl_data_offer.accept.record"
  xml := requestAnchor offer "accept" "Indicate that the client can accept the given mime type, or NULL for not accepted."
  phase := .effect
  guard := Guard.ofBool fun (c, mime) => mime.all (c.value.mimes.contains ·)
  effect := fun (c, mime) => .accept (World.putOffer c.world c.id {c.value with accepted := mime})

private def receiveMime : Clause (OfferContext × String) (Decision Data) where
  id := "wl_data_offer.receive.transfer"
  xml := requestAnchor offer "receive"
    "This request may happen multiple times for different mime types, both before and after wl_data_device.drop."
  phase := .effect
  guard := Guard.ofBool fun (c, mime) => c.value.mimes.contains mime
  effect := fun (c, _) => .accept c.world

structure OfferActionContext extends OfferContext where
  mask : Nat
  preferred : Nat

def actionsSelection : Clause OfferActionContext (Decision Data) where
  id := "wl_data_offer.set_actions.invalid_offer"
  xml := requestAnchor offer "set_actions"
    "This request can only be made on drag-and-drop offers, a protocol error will be raised otherwise."
  phase := .state
  guard := Guard.ofBool fun c => c.value.phase == .selection
  effect c := err c.id offer Wire.wl_data_offer.Enum_error.invalid_offer.value

def destinationMask : Clause OfferActionContext (Decision Data) where
  id := "wl_data_offer.set_actions.invalid_action_mask"
  xml := requestAnchor offer "set_actions"
    "The dnd_actions argument must contain only values expressed in the wl_data_device_manager.dnd_actions enum"
  phase := .state
  guard := Guard.ofBool fun c => !validMask c.mask
  effect c := err c.id offer Wire.wl_data_offer.Enum_error.invalid_action_mask.value

def preferredAction : Clause OfferActionContext (Decision Data) where
  id := "wl_data_offer.set_actions.invalid_action"
  xml := requestAnchor offer "set_actions"
    "the preferred_action argument must only contain one of those values set, otherwise it will result in a protocol error."
  phase := .state
  guard := Guard.ofBool fun c => maskActionFault c.mask c.preferred
  effect c := err c.id offer Wire.wl_data_offer.Enum_error.invalid_action.value

def askAction : Clause OfferActionContext (Decision Data) where
  id := "wl_data_offer.set_actions.ask_outside_source_mask"
  xml := requestAnchor offer "set_actions"
    "If the preferred action is not in the wl_data_offer.source_actions mask, an error will be raised."
  phase := .state
  guard := Guard.ofBool fun c => c.value.phase == .dropped && c.value.action == 4 &&
    c.value.sourceMask.any (fun mask => (c.preferred &&& mask) != c.preferred)
  effect _ := gap "askActionMismatch" true

private def actionFaults := [actionsSelection, destinationMask, preferredAction, askAction]

def negotiateAction : Clause OfferActionContext (Decision Data) where
  id := "wl_data_offer.set_actions.negotiate"
  xml := requestAnchor offer "set_actions"
    "Sets the actions that the destination side client supports for this operation."
  phase := .effect
  guard := Guard.ofBool fun c => !actionFaults.any (·.test c)
  effect c :=
    let askChoice := if c.value.phase == .dropped && c.value.action == 4 then
      some c.preferred else c.value.askChoice
    .accept (World.putOffer c.world c.id
      {c.value with destinationMask := some c.mask, preferred := c.preferred, askChoice})

private def afterFinish : Clause Offer (Decision Data) where
  id := "wl_data_offer.finish.requests_after_finish"
  xml := requestAnchor offer "finish"
    "It is a client error to perform other requests than wl_data_offer.destroy after this one."
  phase := .receiver
  guard := Guard.ofBool fun o => o.phase == .finished
  effect _ := gap "afterFinish" true

def offerRule (w : World Data) (id : Id) (o : Offer) (op : Op) : Decision Data := Id.run do
  if let some result := activeCheck afterFinish o then return result
  if o.phase == .expired then return gap "expiredOffer"
  let c : OfferContext := ⟨w, id, o⟩
  return match op with
  | .offerAccept _ mime => (activeCheck acceptMime (c, mime)).getD (gap "unofferedMime")
  | .offerReceive mime => (activeCheck receiveMime (c, mime)).getD (gap "unofferedMime")
  | .offerFinish => if o.version < 3 then badMethod else finishRule w id o
  | .offerActions mask preferred =>
    if o.version < 3 then badMethod
    else if o.phase == .announced then gap "offerPurpose"
    else
      let c : OfferActionContext := ⟨c, mask, preferred⟩
      (resolveChecks "offerActionOverlap" actionFaults c).getD (Decision.ofClause negotiateAction c)
  | _ => badMethod

private structure SelectionContext where
  world : World Data
  seat : Id
  sourceId : Option Id

private def selectionEffect : Clause SelectionContext (Decision Data) where
  id := "wl_data_device.set_selection.select"
  xml := requestAnchor device "set_selection"
    "This request asks the compositor to set the selection to the data from the source on behalf of the client."
  phase := .effect
  guard := Guard.ofBool fun c => c.sourceId.isSome
  effect c :=
    let (selected, events) := (World.useSource c.world c.sourceId .selection).select c.seat .clipboard c.sourceId
    .accept selected events

private def unsetSelection : Clause SelectionContext (Decision Data) where
  id := "wl_data_device.set_selection.unset"
  xml := requestAnchor device "set_selection" "To unset the selection, set the source to NULL."
  phase := .effect
  guard := Guard.ofBool fun c => c.sourceId.isNone
  effect c :=
    let (selected, events) := c.world.select c.seat .clipboard none
    let previous := (c.world.selection c.seat .clipboard).bind (c.world.data.sources.lookup ·)
    .accept selected (if previous.any (·.version < 3) then [] else events)

def selectionUsesActions : Clause Source (Decision Data) where
  id := "wl_data_device.set_selection.drag_source"
  xml := requestAnchor source "set_actions" "Attempting to use the source other than for drag-and-drop will raise a protocol error."
  phase := .state
  guard := Guard.ofBool fun src => src.actions.isSome
  effect _ := gap "selectionWithActions" true

def selectionRule (w : World Data) (seat : Id) (sourceId : Option Id)
    (applied : Bool := true) : Decision Data := Id.run do
  let c : SelectionContext := ⟨w, seat, sourceId⟩
  let some srcId := sourceId |
    return if applied then Decision.ofClause unsetSelection c else .accept w
  let some src := w.data.sources.lookup srcId | return badObject
  if let some fault := activeCheck selectionUsesActions src then return fault
  if src.used.isSome then return gap "usedSource"
  if src.cancelled then return gap "cancelledSource"
  -- “The given source may not be used in any further set_selection or
  -- start_drag requests.” This holds whether or not the compositor applied
  -- the request, so an ignored request still uses the source.
  return if applied then Decision.ofClause selectionEffect c
    else .accept (World.useSource w sourceId .selection)

theorem clipboardSelectionResolved
    (applied : selectionRule w seat sourceId true = .accept next events role clauses) :
    next.selection seat .clipboard = sourceId := by
  cases sourceId with
  | none =>
    simp [selectionRule, Id.run, pure, unsetSelection, Decision.ofClause, Decision.withClauses] at applied
    obtain ⟨rfl, _, _, _⟩ := applied
    exact select_owns _ _ _ _
  | some srcId =>
    cases present : w.data.sources.lookup srcId with
    | none => simp [selectionRule, present, Id.run, pure, badObject, err] at applied
    | some src =>
      cases actions : src.actions.isSome <;> cases used : src.used.isSome <;>
        cases cancelled : src.cancelled <;>
        simp [selectionRule, present, Id.run, pure, activeCheck, Clause.test,
          selectionUsesActions, Guard.ofBool, actions, used, cancelled,
          Decision.ofClause, Decision.withClauses, selectionEffect, gap] at applied
      obtain ⟨rfl, _, _, _⟩ := applied
      exact select_owns _ _ _ _

#print axioms clipboardSelectionResolved

structure DragContext where
  state : DState
  id : Id
  target : Device
  sourceId : Option Id
  origin : Id
  icon : Option Id
  serial : Serial

def dragRoleConflict : Clause DragContext (Decision Data) where
  id := "wl_data_device.start_drag.role"
  xml := requestAnchor device "start_drag"
    "If the icon surface already has another role, it raises a protocol error."
  phase := .state
  guard := Guard.ofBool fun c => c.icon.any (c.state.roleConflicts · dragIcon)
  effect c := err c.id device Wire.wl_data_device.Enum_error.role.value

def dragGrabRequired : Clause DragContext (Decision Data) where
  id := "wl_data_device.start_drag.invalid_grab"
  xml := requestAnchor device "start_drag"
    "The origin surface is the surface where the drag originates and the client must have an active implicit grab that matches the serial."
  phase := .state
  guard := Guard.ofBool fun c => !activeGrab c.state.input c.target.seat c.origin c.serial
  effect c := if c.state.input.presses.any (·.serial == c.serial) then gap "invalidGrab"
    else gap "unobservedGrab"

private def beginDrag : Clause DragContext (Decision Data) where
  id := "wl_data_device.start_drag.start"
  xml := requestAnchor device "start_drag" "The icon surface is given the role of a drag-and-drop icon."
  phase := .effect
  guard := Guard.ofBool fun c => !dragGrabRequired.test c && !dragRoleConflict.test c
  effect c :=
    let w := World.useSource c.state.world c.sourceId .drag
    let drag : Drag := ⟨c.sourceId, c.origin, c.icon, c.serial⟩
    let w := w.withData {w.data with drags := store w.data.drags c.target.seat drag}
    .accept w [] (c.icon.map (·, dragIcon))

def startDragRule (s : DState) (id : Id) (d : Device)
    (sourceId : Option Id) (origin : Id) (icon : Option Id) (serial : Serial) : Decision Data := Id.run do
  let w := s.world
  if (w.surface origin).isNone || icon.any (fun i => (w.surface i).isNone) then return badObject
  if sourceId.any (fun i => (w.data.sources.lookup i).isNone) then return badObject
  let c : DragContext := ⟨s, id, d, sourceId, origin, icon, serial⟩
  if dragGrabRequired.test c && dragRoleConflict.test c then
    return (gap "dragRoleAndGrab").withClauses [dragGrabRequired.id, dragRoleConflict.id]
  if let some fault := activeCheck dragGrabRequired c then return fault
  if let some fault := activeCheck dragRoleConflict c then return fault
  if sourceId.any (fun n => (w.data.sources.lookup n).any (·.used.isSome)) then
    return gap "usedSource"
  if sourceId.any (fun n => (w.data.sources.lookup n).any (·.cancelled)) then
    return gap "cancelledSource"
  if (w.data.drags.lookup d.seat).isSome then return gap "overlappingDrag"
  return Decision.ofClause beginDrag c

private def createSource : Clause (World Data × Id × Nat) (Decision Data) where
  id := "wl_data_device_manager.create_data_source.create"
  xml := requestAnchor manager "create_data_source" "Create a new data source."
  phase := .effect
  guard := Guard.ofBool fun (w, id, _) => w.fresh id
  effect := fun (w, id, v) => .accept (World.putSource (w.put id (.foreign source)) id {version := v})

private def getDevice : Clause (World Data × Id × Nat × Id) (Decision Data) where
  id := "wl_data_device_manager.get_data_device.create"
  xml := requestAnchor manager "get_data_device" "Create a new data device for a given seat."
  phase := .effect
  guard := Guard.ofBool fun (w, id, _, _) => w.fresh id
  effect := fun (w, id, v, seat) =>
    .accept (World.putDevice (w.put id (.foreign device)) id {version := v, seat})

private def releaseManager : Clause (World Data × Id) (Decision Data) where
  id := "wl_data_device_manager.release.destroy"
  xml := requestAnchor manager "release" "This request destroys the wl_data_device_manager. This has no effect on any other objects."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => (w.data.managers.lookup id).any (· >= 4)
  effect := fun (w, id) => .accept ((w.kill id).withData {w.data with managers := remove w.data.managers id})

private def releaseDevice : Clause (World Data × Id) (Decision Data) where
  id := "wl_data_device.release.destroy"
  xml := requestAnchor device "release" "This request destroys the data device."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => (w.data.devices.lookup id).any (·.version >= 2)
  effect := fun (w, id) => .accept ((w.kill id).withData {w.data with devices := remove w.data.devices id})

private def destroySource : Clause (World Data × Id) (Decision Data) where
  id := "wl_data_source.destroy.cancel"
  xml := requestAnchor device "start_drag" "If source is destroyed, the drag-and-drop session will be cancelled."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => (w.data.sources.lookup id).isSome
  effect := fun (w, id) => .accept ((w.kill id).withData {w.data with
    sources := remove w.data.sources id
    drags := w.data.drags.filter (fun (_, drag) => drag.sourceId != some id)})

private def destroyOffer : Clause (World Data × Id) (Decision Data) where
  id := "wl_data_offer.destroy.destroy"
  xml := requestAnchor offer "destroy" "Destroy the data offer."
  phase := .effect
  guard := Guard.ofBool fun (w, id) => (w.data.offers.lookup id).isSome
  effect := fun (w, id) =>
    let devices := w.data.devices.map fun (deviceId, d) => (deviceId, {d with
      selection := d.selection.filter (· != id)
      dragOffer := d.dragOffer.filter (· != id)})
    .accept ((w.kill id).withData {w.data with offers := remove w.data.offers id, devices})

private def sourceOffer : Clause (World Data × Id × Source × String) (Decision Data) where
  id := "wl_data_source.offer.advertise"
  xml := requestAnchor source "offer" "This request adds a mime type to the set of mime types advertised to targets."
  phase := .effect
  guard := Guard.ofBool fun (_, _, src, _) => !src.cancelled && !src.finished
  effect := fun (w, id, src, mime) => .accept (World.putSource w id {src with mimes := mime :: src.mimes})

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  let iface := obj.iface
  match iface, action with
  | "wl_data_device_manager", .core (.bind _ version) =>
    return some (.accept ((w.put id obj).withData
      {w.data with managers := store w.data.managers id version}))
  | "wl_data_device_manager", .protocol (.createSource newId) =>
    let some version := w.data.managers.lookup id | return some badObject
    return some ((activeCheck createSource (w, newId, version)).getD badObject)
  | "wl_data_device_manager", .protocol (.getDevice newId seatId) =>
    let some version := w.data.managers.lookup id | return some badObject
    let some seat := w.seatKey seatId | return some badObject
    return some ((activeCheck getDevice (w, newId, version, seat)).getD badObject)
  | "wl_data_device_manager", .core .destroy =>
    return some ((activeCheck releaseManager (w, id)).getD badMethod)
  | "wl_data_source", .protocol (.sourceOffer mime) =>
    let some src := w.data.sources.lookup id | return some badObject
    return some ((activeCheck sourceOffer (w, id, src, mime)).getD (gap "cancelledSource"))
  | "wl_data_source", .protocol (.sourceActions mask) =>
    let some src := w.data.sources.lookup id | return some badObject
    return some (if src.version < 3 then badMethod else sourceActionsRule w id src mask)
  | "wl_data_source", .core .destroy =>
    return some ((activeCheck destroySource (w, id)).getD badObject)
  | "wl_data_device", .protocol (.setSelection sourceId _ applied) =>
    let some d := w.data.devices.lookup id | return some badObject
    return some (selectionRule w d.seat sourceId applied)
  | "wl_data_device", .protocol (.startDrag sourceId origin icon serial) =>
    let some d := w.data.devices.lookup id | return some badObject
    return some (startDragRule s id d sourceId origin icon serial)
  | "wl_data_device", .core .destroy =>
    return some ((activeCheck releaseDevice (w, id)).getD badMethod)
  | "wl_data_offer", .protocol op =>
    let some o := w.data.offers.lookup id | return some badObject
    return some (offerRule w id o op)
  | "wl_data_offer", .core .destroy =>
    return some ((activeCheck destroyOffer (w, id)).getD badObject)
  | _, _ => return none

end Wayland.DataDevice
