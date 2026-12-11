import Wayland.Proto.PrimarySelection
import Wayland.Replay

open Replay

namespace Wayland.PrimarySelection

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml",
    iface, element, quote⟩

private def decode (_ : PState) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "zwp_primary_selection_device_manager_v1", "create_source" =>
    some (.createSource (num (m.arg 0)))
  | "zwp_primary_selection_device_manager_v1", "get_device" =>
    some (.getDevice (num (m.arg 0)) (num (m.arg 1)))
  | "zwp_primary_selection_source_v1", "offer" => some (.sourceOffer (str (m.arg 0)))
  | "zwp_primary_selection_offer_v1", "receive" => some (.receive (str (m.arg 0)))
  | _, _ => none

private def decodeChoices (s : PState) (m : Message) : List Op :=
  if m.interface == device && m.name == "set_selection" then
    let src := nullable (m.arg 0)
    let serial := num (m.arg 1)
    match s.world.data.devices.lookup m.object with
    | some seat =>
      if s.world.selection seat .primary == src then [.setSelection src serial true]
      else [.setSelection src serial true, .setSelection src serial false]
    | none => [.setSelection src serial true]
  else []

def announceOffer : Clause (PWorld × Id × Id × Id) PWorld where
  id := "zwp_primary_selection_device_v1.data_offer.announce"
  xml := anchor device "event/data_offer"
    "Introduces a new wp_primary_selection_offer object that may be used to receive the current primary selection."
  phase := .arguments
  guard := Guard.ofDecidable fun (w, dev, id, seat) =>
    w.fresh id = true ∧ w.data.devices.lookup dev = some seat
  effect := fun (w, dev, id, seat) =>
    putOffer (w.put id (.foreign offer)) id ⟨dev, seat, .announced, []⟩

def advertiseOfferMime : Clause (PWorld × Id × Offer × String) PWorld where
  id := "zwp_primary_selection_offer_v1.offer.announce_mime"
  xml := anchor offer "event/offer" "One event is sent per offered mime type."
  phase := .state
  guard := Guard.ofDecidable fun (_, _, entry, mime) =>
    entry.phase = .announced ∧ mime ∉ entry.mimes
  effect := fun (w, id, entry, mime) =>
    putOffer w id {entry with mimes := mime :: entry.mimes}

def expire (w : PWorld) (affected : Offer → Bool) : PWorld :=
  w.withData {w.data with offers := w.data.offers.map fun (id, entry) =>
    (id, if entry.phase == .selected && affected entry
      then {entry with phase := .expired} else entry)}

def selectOffer : Clause (PWorld × Id × Id × Offer) PWorld where
  id := "zwp_primary_selection_device_v1.selection.activate"
  xml := anchor device "event/selection"
    "This event is sent after the wp_primary_selection.data_offer event introducing this object, and after the offer has announced its mimetypes through wp_primary_selection_offer.offer."
  phase := .state
  guard := Guard.ofDecidable fun (w, dev, id, entry) =>
    w.data.offers.lookup id = some entry ∧ entry.deviceId = dev ∧ entry.phase = .announced
  effect := fun (w, dev, id, entry) =>
    putOffer (expire w (·.deviceId == dev)) id {entry with phase := .selected}

def deselectOffer : Clause (PWorld × Id) PWorld where
  id := "zwp_primary_selection_device_v1.selection.null"
  xml := anchor device "event/selection"
    "The data_offer is valid until a new offer or NULL is received or until the client loses keyboard focus."
  phase := .state
  guard := Guard.ofBool fun (w, dev) => (w.data.devices.lookup dev).isSome
  effect := fun (w, dev) => expire w (·.deviceId == dev)

def loseKeyboardFocus : Clause (PWorld × Id) PWorld where
  id := "zwp_primary_selection_device_v1.selection.focus_lost"
  xml := deselectOffer.xml
  phase := .state
  guard := Guard.ofBool fun (w, seat) => w.data.offers.any fun (_, entry) =>
    entry.seat == seat && entry.phase == .selected
  effect := fun (w, seat) => expire w (·.seat == seat)

def sendSource : Clause (PWorld × Id × Source × String) PWorld where
  id := "zwp_primary_selection_source_v1.send.transfer"
  xml := anchor source "event/send"
    "Request for the current primary selection contents from the client."
  phase := .state
  guard := Guard.ofDecidable fun (_, _, src, mime) => src.cancelled = false ∧ mime ∈ src.mimes
  effect := fun (w, _, _, _) => w

def cancelSource : Clause (PWorld × Id × Source) PWorld where
  id := "zwp_primary_selection_source_v1.cancelled.retire_contents"
  xml := anchor source "event/cancelled" "This primary selection source is no longer valid."
  phase := .state
  guard := Guard.ofBool fun (_, _, src) => !src.cancelled
  effect := fun (w, id, src) =>
    let next := putSource w id {src with cancelled := true}
    {next with selections := fun key => (next.selections key).filter (· != id)}

private def check (clause : Clause α PWorld) (ctx : α) (failure : String) :
    Except String (PWorld × List String) :=
  if clause.test ctx then .ok (clause.effect ctx, [clause.id])
  else .error failure

def observeEvent (w : PWorld) (m : Message) : Except String (PWorld × List String) := do
  let id := m.object
  match m.interface, m.name with
  | "zwp_primary_selection_device_v1", "data_offer" =>
    let some seat := w.data.devices.lookup id | throw "primarySelection.unknownDevice"
    check announceOffer (w, id, num (m.arg 0), seat) "primarySelection.invalidOfferAnnouncement"
  | "zwp_primary_selection_offer_v1", "offer" =>
    let some entry := w.data.offers.lookup id | throw "primarySelection.unknownOffer"
    check advertiseOfferMime (w, id, entry, str (m.arg 0)) "primarySelection.unexpectedMimeAnnouncement"
  | "zwp_primary_selection_device_v1", "selection" =>
    match nullable (m.arg 0) with
    | none => check deselectOffer (w, id) "primarySelection.unknownDevice"
    | some offerId =>
      let some entry := w.data.offers.lookup offerId | throw "primarySelection.unannouncedSelection"
      check selectOffer (w, id, offerId, entry) "primarySelection.invalidSelectionOffer"
  | "zwp_primary_selection_source_v1", "send" =>
    let some src := w.data.sources.lookup id | throw "primarySelection.unknownSource"
    check sendSource (w, id, src, str (m.arg 0)) "primarySelection.invalidSourceSend"
  | "zwp_primary_selection_source_v1", "cancelled" =>
    let some src := w.data.sources.lookup id | throw "primarySelection.unknownSource"
    check cancelSource (w, id, src) "primarySelection.repeatedCancellation"
  | "wl_keyboard", "leave" =>
    if let some seat := m.seat then
      if loseKeyboardFocus.test (w, seat) then
        return (loseKeyboardFocus.effect (w, seat), [loseKeyboardFocus.id])
    return (w, [])
  | _, _ => return (w, [])

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_seat", "wl_keyboard", "wl_pointer", "wl_touch"]
  rules
  decode
  decodeChoices
  validateEvent s m :=
    match observeEvent s.world m with
    | .ok _ => none
    | .error failure => some failure
  observe w m :=
    match observeEvent w m with
    | .ok (next, _) => next
    | .error _ => w
  observeClauses w m :=
    match observeEvent w m with
    | .ok (_, clauses) => clauses
    | .error _ => []

end Wayland.PrimarySelection
