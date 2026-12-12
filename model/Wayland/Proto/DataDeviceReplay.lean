import Wayland.Proto.DataDevice
import Wayland.Replay

open Lean Replay

namespace Wayland.DataDevice

private def decode (_ : DState) (m : Message) (_ : List Message) : Option Op :=
  let n i := num (m.arg i)
  let o i := nullable (m.arg i)
  let t i := str (m.arg i)
  match m.interface, m.name with
  | "wl_data_device_manager", "create_data_source" => some (.createSource (n 0))
  | "wl_data_device_manager", "get_data_device" => some (.getDevice (n 0) (n 1))
  | "wl_data_source", "offer" => some (.sourceOffer (t 0))
  | "wl_data_source", "set_actions" => some (.sourceActions (n 0))
  | "wl_data_device", "start_drag" => some (.startDrag (o 0) (n 1) (o 2) (n 3))
  | "wl_data_offer", "accept" => some (.offerAccept (n 0) (m.arg 1).getStr?.toOption)
  | "wl_data_offer", "receive" => some (.offerReceive (t 0))
  | "wl_data_offer", "finish" => some .offerFinish
  | "wl_data_offer", "set_actions" => some (.offerActions (n 0) (n 1))
  | _, _ => none

private def decodeChoices (_ : DState) (m : Message) : List Op :=
  if m.interface == device && m.name == "set_selection" then
    let src := nullable (m.arg 0)
    let serial := num (m.arg 1)
    [.setSelection src serial true, .setSelection src serial false]
  else []

private def updateOffer (w : World Data) (id : Option Id) (f : Offer → Offer) : World Data :=
  id.elim w fun id => w.withData {w.data with offers := update w.data.offers id f}

private def updateSource (w : World Data) (id : Id) (f : Source → Source) : World Data :=
  w.withData {w.data with sources := update w.data.sources id f}

private def clearDragFor (w : World Data) (sourceId : Id) : World Data :=
  w.withData {w.data with drags := w.data.drags.filter (fun (_, d) => d.sourceId != some sourceId)}

private def withDevices (w : World Data) (f : Id → Device → Device) : World Data :=
  w.withData {w.data with devices := w.data.devices.map fun (id, d) => (id, f id d)}

def observeMessage (w : World Data) (m : Message) : World Data := Id.run do
  let id := m.object
  let o i := nullable (m.arg i)
  let n i := num (m.arg i)
  match m.interface, m.name with
  | "wl_data_device", name =>
    let some d := w.data.devices.lookup id | return w
    match name with
    | "data_offer" =>
      -- “The data_offer event introduces a new wl_data_offer object.”
      let some child := o 0 | return w
      if !w.fresh child then return w
      return World.putOffer (w.put child (.foreign offer)) child {deviceId := id, version := d.version}
    | "selection" =>
      -- “The data_offer is valid until a new data_offer or NULL is received
      -- or until the client loses keyboard focus.”
      let w := updateOffer w d.selection (fun p => {p with phase := .expired})
      let w := updateOffer w (o 0) (fun p => {p with phase := .selection})
      let replacementOwed := d.replacementOwed && (o 0).isNone
      return World.putDevice w id {d with selection := o 0, selectionSinceFocus := true, replacementOwed}
    | "enter" =>
      -- This offer “will subsequently be used in ... data_device.enter
      -- ... (for drag-and-drop)”.
      let localSource := (w.data.drags.lookup d.seat).bind (·.sourceId)
      let w := updateOffer w (o 4) (fun p => {p with phase := .dragging, localSource})
      return World.putDevice w id {d with dragFocused := true, dragDropped := false, dragOffer := o 4}
    | "drop" =>
      -- “The event is sent when ... the implicit grab is removed.”
      let w := updateOffer w d.dragOffer (fun p => {p with phase := .dropped})
      let w := World.putDevice w id {d with dragDropped := true}
      return w.withData {w.data with drags := remove w.data.drags d.seat}
    | "leave" =>
      -- A pre-drop leave ends the current target's offer. A dropped offer
      -- remains usable for the post-drop transfers explicitly allowed by receive.
      let w := updateOffer w d.dragOffer (fun p =>
        if p.phase == .dragging then {p with phase := .expired} else p)
      return World.putDevice w id {d with dragFocused := false, dragOffer := none}
    | _ => return w
  | "wl_data_offer", "offer" =>
    -- “One event per offered mime type.”
    return updateOffer w (some id) (fun p => {p with mimes := str (m.arg 0) :: p.mimes})
  | "wl_data_offer", "source_actions" =>
    return updateOffer w (some id) (fun p => {p with sourceMask := some (n 0)})
  | "wl_data_offer", "action" =>
    return updateOffer w (some id) (fun p => {p with action := n 0})
  | "wl_data_source", "action" =>
    return updateSource w id (fun src => {src with action := n 0})
  | "wl_data_source", "cancelled" =>
    -- “This data source is no longer valid.”
    let owed := (w.data.sources.lookup id).any fun src => src.version < 3 && src.used != some .drag
    let w := clearDragFor (updateSource w id (fun src => {src with cancelled := true})) id
    -- “For objects of version 2 or older, wl_data_source.cancelled will
    -- only be emitted if the data source was replaced by another data
    -- source.” A focused client sees the replacing selection.
    let w := if owed then withDevices w (fun _ d => {d with replacementOwed := true}) else w
    return {w with selections := fun key => (w.selections key).filter (· != id)}
  | "wl_keyboard", "enter" | "wl_keyboard", "leave" =>
    -- Keyboard focus changes start a new selection obligation. Without
    -- focus, the client is not sent a replacing selection.
    let w := withDevices w fun _ d =>
      if m.seat == some d.seat then {d with selectionSinceFocus := false, replacementOwed := false} else d
    let some seat := m.seat | return w
    let others := w.data.keyboardSeats.filter (· != seat)
    return w.withData {w.data with keyboardSeats := if m.name == "enter" then seat :: others else others}
  | "wl_data_source", "dnd_drop_performed" =>
    -- “The user performed the drop action. This event does not indicate acceptance.”
    return clearDragFor (updateSource w id (fun src => {src with dropPerformed := true})) id
  | "wl_data_source", "dnd_finished" =>
    -- “The drop destination finished interoperating with this data source.”
    return clearDragFor (updateSource w id (fun src => {src with finished := true})) id
  | _, _ => return w

private def reportedOffer (s : DState) (m : Message) (arg : Nat) : Option String := do
  let id ← nullable (m.arg arg)
  let some p := s.world.data.offers.lookup id
    | return "offer was referenced before wl_data_device.data_offer introduced it"
  if p.deviceId != m.object then
    some "offer belongs to a different wl_data_device"
  else if p.phase != .announced then
    some "offer was already introduced to a selection or drag target"
  else none

private def eventInfo (iface : String) : List Wire.MessageInfo :=
  match iface with
  | "wl_data_device" => Wire.wl_data_device.events
  | "wl_data_source" => Wire.wl_data_source.events
  | "wl_data_offer" => Wire.wl_data_offer.events
  | _ => []

private def refuteEvent (s : DState) (m : Message) : Bool :=
  (m.interface == offer && m.name == "action" &&
    (s.world.data.offers.lookup m.object).any fun p =>
      -- “This event will no longer be emitted after wl_data_device.drop
      -- happened on the drag-and-drop destination.”
      p.phase == .dropped || p.phase == .finished) ||
  -- “The selection event is sent to a client immediately before receiving
  -- keyboard focus”. A device created before this enter was processed
  -- must have seen a selection since the previous focus change.
  (m.interface == "wl_keyboard" && m.name == "enter" &&
    s.world.data.devices.any fun (_, d) => m.seat == some d.seat && !d.selectionSinceFocus) ||
  -- A cancelled version-2 selection source owes a replacement. Clearing
  -- the selection instead is not a replacement.
  (m.interface == device && m.name == "selection" && (nullable (m.arg 0)).isNone &&
    (s.world.data.devices.lookup m.object).any fun d =>
      d.replacementOwed && s.world.data.keyboardSeats.contains d.seat)

private def validateEvent (s : DState) (m : Message) : Option String := do
  if (eventInfo m.interface).any (fun info =>
    info.name == m.name && m.version.any (· < info.since)) then
    return "data-device event was introduced after the negotiated version"
  let id := m.object
  let n i := num (m.arg i)
  match m.interface, m.name with
  | "wl_data_device", "selection" => reportedOffer s m 0
  | "wl_data_device", "enter" => reportedOffer s m 4
  | "wl_data_device", "leave" | "wl_data_device", "motion" | "wl_data_device", "drop" =>
    let d ← s.world.data.devices.lookup id
    if !d.dragFocused then some "drag-target event arrived without a preceding enter"
    else if m.name == "drop" && d.dragDropped then
      some "drop repeated for the same drag offer"
    else none
  | "wl_data_offer", "offer" =>
    let p ← s.world.data.offers.lookup id
    if p.phase != .announced then some "MIME offer arrived after the offer was presented" else none
  | "wl_data_offer", "source_actions" =>
    if !validMask (n 0) then some "source_actions advertises values outside dnd_action" else none
  | "wl_data_offer", "action" =>
    let p ← s.world.data.offers.lookup id
    if !singleAction (n 0) then some "action event carries several or unknown actions"
    else if p.phase == .selection then some "drag action advertised for a selection offer"
    else if p.sourceMask.any (fun mask => (n 0 &&& mask) != n 0) then
      some "chosen action falls outside the source mask"
    else if p.destinationMask.any (fun mask => (n 0 &&& mask) != n 0) then
      some "chosen action falls outside the destination mask"
    else none
  | "wl_data_source", "action" =>
    let src ← s.world.data.sources.lookup id
    if !singleAction (n 0) then some "action event carries several or unknown actions"
    else if src.dropPerformed && src.action != 4 then
      some "source action changed after a non-ask drop"
    else none
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [manager, device, source, offer]
  traceInterfaces := ["wl_pointer", "wl_touch", "wl_keyboard"]
  rules
  decode
  decodeChoices
  observe := observeMessage
  refuteEvent
  validateEvent := validateEvent

private def actionObservation : Message :=
  ⟨"event", 4, 4, offer, "action", #[toJson (1 : Nat)], none, some 3, .null, none⟩

private def dragging : DState :=
  let state := Wayland.initial ({} : Data)
  let world := World.putDevice state.world 3
    {version := 3, seat := 1, dragOffer := some 4, dragFocused := true}
  let world := World.putOffer world 4 {deviceId := 3, version := 3, phase := .dragging, action := 4}
  {state with world}

private def dropObservation : Message :=
  ⟨"event", 3, 3, device, "drop", #[], none, some 3, .null, none⟩

theorem destinationActionStopsAtDrop :
    let dropped := {dragging with world := protocol.observe dragging.world dropObservation}
    protocol.refuteEvent dragging actionObservation = false ∧
    protocol.refuteEvent dropped actionObservation = true ∧
    protocol.refuteEvent dropped {actionObservation with object := 5, interface := source} = false := by
  exact ⟨rfl, rfl, rfl⟩

#print axioms destinationActionStopsAtDrop

private def keyboardEvent (name : String) : Message :=
  ⟨"event", 1, 2, "wl_keyboard", name, #[toJson (1 : Nat), toJson (7 : Nat)], some 1, some 5, .null, none⟩

private def selectionEvent (offerId : Option Nat) : Message :=
  ⟨"event", 2, 3, device, "selection", #[toJson offerId], none, some 2, .null, none⟩

private def cancelledEvent : Message :=
  ⟨"event", 3, 6, source, "cancelled", #[], none, some 2, .null, none⟩

-- A device on seat 1, and a version-2 source 6 that was the clipboard selection.
private def clipboard : DState :=
  let state := Wayland.initial ({} : Data)
  let world := World.putDevice state.world 3 {version := 2, seat := 1}
  {state with world := world.withData {world.data with
    sources := [(6, {version := 2, used := some .selection})]}}

private def afterEvents (s : DState) (events : List Message) : DState :=
  events.foldl (fun s m => {s with world := protocol.observe s.world m}) s

-- “The selection event is sent to a client immediately before receiving
-- keyboard focus.” A version-2 source is cancelled only on replacement, so
-- a focused client must not then see the selection cleared.
theorem selectionOrderingRefuted :
    protocol.refuteEvent clipboard (keyboardEvent "enter") = true ∧
    protocol.refuteEvent (afterEvents clipboard [selectionEvent none]) (keyboardEvent "enter") = false ∧
    protocol.refuteEvent (afterEvents clipboard [selectionEvent none, keyboardEvent "enter", cancelledEvent])
      (selectionEvent none) = true ∧
    protocol.refuteEvent (afterEvents clipboard [selectionEvent none, keyboardEvent "enter", cancelledEvent])
      (selectionEvent (some 9)) = false ∧
    protocol.refuteEvent (afterEvents clipboard [cancelledEvent]) (selectionEvent none) = false := by
  exact ⟨rfl, rfl, rfl, rfl, rfl⟩

#print axioms selectionOrderingRefuted

end Wayland.DataDevice
