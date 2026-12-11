import Wayland.Core
import Wayland.Wire.PrimarySelection

namespace Wayland.PrimarySelection

abbrev manager := "zwp_primary_selection_device_manager_v1"
abbrev device := "zwp_primary_selection_device_v1"
abbrev source := "zwp_primary_selection_source_v1"
abbrev offer := "zwp_primary_selection_offer_v1"
def interfaces := [manager, device, source, offer]

structure Source where
  mimes : List String := []
  cancelled : Bool := false
  deriving Repr

inductive OfferPhase where
  | announced | selected | expired
  deriving DecidableEq, BEq, Repr

structure Offer where
  deviceId : Id
  seat : Id
  phase : OfferPhase := .announced
  mimes : List String := []
  deriving DecidableEq, Repr

structure Data where
  devices : List (Id × Id) := []
  sources : List (Id × Source) := []
  offers : List (Id × Offer) := []
  deriving Repr

abbrev PWorld := World Data
abbrev PState := State Data

inductive Op where
  | createSource (newId : Id)
  | getDevice (newId seatObject : Id)
  | sourceOffer (mime : String)
  | setSelection (sourceId : Option Id) (serial : Serial) (applied : Bool)
  | receive (mime : String)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/primary-selection/primary-selection-unstable-v1.xml",
    iface, element, quote⟩

def erase (entries : List (Id × α)) (id : Id) : List (Id × α) :=
  entries.filter (·.1 != id)

def put (entries : List (Id × α)) (id : Id) (value : α) : List (Id × α) :=
  (id, value) :: erase entries id

def putSource (w : PWorld) (id : Id) (entry : Source) : PWorld :=
  w.withData {w.data with sources := put w.data.sources id entry}

def putOffer (w : PWorld) (id : Id) (entry : Offer) : PWorld :=
  w.withData {w.data with offers := put w.data.offers id entry}

def bindManager : Clause (PWorld × Id × Nat) (Decision Data) where
  id := "zwp_primary_selection_device_manager_v1.bind.manager"
  xml := anchor manager "description"
    "The primary selection device manager is a singleton global object that provides access to the primary selection."
  phase := .receiver
  guard := Guard.ofDecidable fun (_, _, version) =>
    version = Wire.zwp_primary_selection_device_manager_v1.version
  effect := fun (w, id, _) => .accept (w.put id (.foreign manager))

def createSource : Clause (PWorld × Id) (Decision Data) where
  id := "zwp_primary_selection_device_manager_v1.create_source.create"
  xml := anchor manager "request/create_source" "Create a new primary selection source."
  phase := .arguments
  guard := Guard.ofBool fun (w, id) => w.fresh id
  effect := fun (w, id) => .accept (putSource (w.put id (.foreign source)) id {})

def createDevice : Clause (PWorld × Id × Id × Id) (Decision Data) where
  id := "zwp_primary_selection_device_manager_v1.get_device.create"
  xml := anchor manager "request/get_device" "Create a new data device for a given seat."
  phase := .arguments
  guard := Guard.ofDecidable fun (w, id, seatObject, seat) =>
    w.fresh id = true ∧ w.seatKey seatObject = some seat
  effect := fun (w, id, _, seat) =>
    .accept ((w.put id (.foreign device)).withData {w.data with
      devices := put w.data.devices id seat})

def destroyManager : Clause (PWorld × Id) (Decision Data) where
  id := "zwp_primary_selection_device_manager_v1.destroy.retire"
  xml := anchor manager "request/destroy" "Destroy the primary selection device manager."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept (w.kill id)

def destroyDevice : Clause (PWorld × Id) (Decision Data) where
  id := "zwp_primary_selection_device_v1.destroy.retire"
  xml := anchor device "request/destroy" "Destroy the primary selection device."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept ((w.kill id).withData {w.data with
    devices := erase w.data.devices id})

def destroySource : Clause (PWorld × Id) (Decision Data) where
  id := "zwp_primary_selection_source_v1.destroy.retire"
  xml := anchor source "request/destroy" "Destroy the primary selection source."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept ((w.kill id).withData {w.data with
    sources := erase w.data.sources id})

def destroyOffer : Clause (PWorld × Id) (Decision Data) where
  id := "zwp_primary_selection_offer_v1.destroy.retire"
  xml := anchor offer "request/destroy" "Destroy the primary selection offer."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := fun (w, id) => .accept ((w.kill id).withData {w.data with
    offers := erase w.data.offers id})

structure SelectionContext where
  state : PState
  seat : Id
  sourceId : Option Id
  serial : Serial
  applied : Bool

def selectPrimary (w : PWorld) (seat : Id) (sourceId : Option Id) : Decision Data :=
  let (next, events) := w.select seat .primary sourceId
  .accept next events

def setSelection : Clause SelectionContext (Decision Data) where
  id := "zwp_primary_selection_device_v1.set_selection.replace"
  xml := anchor device "request/set_selection"
    "Replaces the current selection. The previous owner of the primary selection will receive a wp_primary_selection_source.cancelled event."
  phase := .effect
  guard := Guard.ofBool fun c => c.applied && c.sourceId.isSome
  effect := fun c => selectPrimary c.state.world c.seat c.sourceId

def clearSelection : Clause SelectionContext (Decision Data) where
  id := "zwp_primary_selection_device_v1.set_selection.clear"
  xml := anchor device "request/set_selection" "To unset the selection, set the source to NULL."
  phase := .effect
  guard := Guard.ofBool fun c => c.applied && c.sourceId.isNone
  effect := fun c => selectPrimary c.state.world c.seat none

def selectionSerial : XmlAnchor :=
  anchor "" "description" "if the compositor deems the serial valid and recent"

-- The recorded press proves its provenance, without deciding compositor recency.
def witnessedPress : Clause SelectionContext (Decision Data) where
  id := "zwp_primary_selection_device_v1.set_selection.press_witness"
  xml := selectionSerial
  phase := .state
  guard := Guard.ofBool fun c => c.state.input.sawPress c.seat c.serial
  effect := fun c => .accept c.state.world

def ignoredSelection : Clause SelectionContext (Decision Data) where
  id := "zwp_primary_selection_device_v1.set_selection.no_change"
  xml := selectionSerial
  phase := .effect
  guard := Guard.ofBool fun c => !c.applied
  effect := fun c => .accept c.state.world

def cancelledSource : Clause (PWorld × Source) (Decision Data) where
  id := "zwp_primary_selection_source_v1.cancelled.invalid"
  xml := anchor source "event/cancelled" "This primary selection source is no longer valid."
  phase := .state
  guard := Guard.ofBool fun (_, src) => src.cancelled
  effect := fun _ => .gap {name := "primarySelection.cancelledSource"}

def advertiseSourceMime : Clause (PWorld × Id × Source × String) (Decision Data) where
  id := "zwp_primary_selection_source_v1.offer.mime"
  xml := anchor source "request/offer"
    "This request adds a mime type to the set of mime types advertised to targets."
  phase := .effect
  guard := Guard.ofBool fun (_, _, src, _) => !src.cancelled
  effect := fun (w, id, src, mime) =>
    let mimes := if src.mimes.contains mime then src.mimes else mime :: src.mimes
    .accept (putSource w id {src with mimes})

def receiveMime : Clause (PWorld × Offer × String) (Decision Data) where
  id := "zwp_primary_selection_offer_v1.receive.mime"
  xml := anchor offer "request/receive"
    "To transfer the contents of the primary selection clipboard, the client issues this request and indicates the mime type that it wants to receive."
  phase := .state
  guard := Guard.ofDecidable fun (_, entry, mime) =>
    entry.phase = .selected ∧ mime ∈ entry.mimes
  effect := fun (w, _, _) => .accept w

def receiveInactive : Clause (PWorld × Offer × String) (Decision Data) where
  id := "zwp_primary_selection_offer_v1.receive.inactive"
  xml := anchor device "event/selection"
    "The data_offer is valid until a new offer or NULL is received or until the client loses keyboard focus."
  phase := .state
  guard := Guard.ofDecidable fun (_, entry, _) => entry.phase ≠ .selected
  effect := fun _ => .gap {name := "primarySelection.inactiveOffer"}

def receiveUnadvertised : Clause (PWorld × Offer × String) (Decision Data) where
  id := "zwp_primary_selection_offer_v1.receive.unadvertised"
  xml := anchor offer "description"
    "the offer also describes the mime types that the data can be converted to"
  phase := .state
  guard := Guard.ofDecidable fun (_, entry, mime) => mime ∉ entry.mimes
  effect := fun _ => .gap {name := "primarySelection.unadvertisedMime"}

def selectionRule (c : SelectionContext) : Decision Data := Id.run do
  if let some id := c.sourceId then
    let some src := c.state.world.data.sources.lookup id | return badObject
    if cancelledSource.test (c.state.world, src) then
      return Decision.ofClause cancelledSource (c.state.world, src)
  let decision := if ignoredSelection.test c then Decision.ofClause ignoredSelection c
    else if clearSelection.test c then Decision.ofClause clearSelection c
    else Decision.ofClause setSelection c
  return if witnessedPress.test c then decision.withClauses [witnessedPress.id] else decision

def receiveRule (w : PWorld) (entry : Offer) (mime : String) : Decision Data :=
  let c := (w, entry, mime)
  match receiveInactive.test c, receiveUnadvertised.test c with
  | true, true =>
    (.gap {name := "primarySelection.inactiveAndUnadvertised"} : Decision Data)
      |>.withClauses [receiveInactive.id, receiveUnadvertised.id]
  | true, false => Decision.ofClause receiveInactive c
  | false, true => Decision.ofClause receiveUnadvertised c
  | false, false => Decision.ofClause receiveMime c

def rules : Rules Data Op := fun s id object action => do
  let .foreign iface := object | none
  let w := s.world
  if iface == manager then
    match action with
    | .core (.bind _ version) =>
      let c := (w, id, version)
      return if bindManager.test c then Decision.ofClause bindManager c
        else .gap {name := "primarySelection.unsupportedBindVersion"}
    | .core .destroy => return Decision.ofClause destroyManager (w, id)
    | .protocol (.createSource newId) =>
      return if createSource.test (w, newId) then Decision.ofClause createSource (w, newId)
        else badObject
    | .protocol (.getDevice newId seatObject) =>
      let some seat := w.seatKey seatObject | return badObject
      let c := (w, newId, seatObject, seat)
      return if createDevice.test c then Decision.ofClause createDevice c else badObject
    | _ => return badMethod
  else if iface == device then
    match action with
    | .core .destroy => return Decision.ofClause destroyDevice (w, id)
    | .protocol (.setSelection sourceId serial applied) =>
      let some seat := w.data.devices.lookup id | return badObject
      return selectionRule ⟨s, seat, sourceId, serial, applied⟩
    | _ => return badMethod
  else if iface == source then
    match action with
    | .core .destroy => return Decision.ofClause destroySource (w, id)
    | .protocol (.sourceOffer mime) =>
      let some src := w.data.sources.lookup id | return badObject
      return if advertiseSourceMime.test (w, id, src, mime) then
        Decision.ofClause advertiseSourceMime (w, id, src, mime)
      else Decision.ofClause cancelledSource (w, src)
    | _ => return badMethod
  else if iface == offer then
    match action with
    | .core .destroy => return Decision.ofClause destroyOffer (w, id)
    | .protocol (.receive mime) =>
      let some entry := w.data.offers.lookup id | return badObject
      return receiveRule w entry mime
    | _ => return badMethod
  else none

end Wayland.PrimarySelection
