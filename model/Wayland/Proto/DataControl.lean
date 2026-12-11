import Wayland.Core
import Wayland.Wire.DataControl

namespace Wayland.DataControl

inductive Family where
  | ext | wlr
  deriving BEq, DecidableEq, Repr

inductive Resource where
  | manager | device | source | offer
  deriving BEq, DecidableEq, Repr

def Family.iface (family : Family) (resource : Resource) : String :=
  let namespaceStem := match family with
    | .ext => "ext_data_control"
    | .wlr => "zwlr_data_control"
  let suffix := match resource with
    | .manager => "manager"
    | .device => "device"
    | .source => "source"
    | .offer => "offer"
  namespaceStem ++ "_" ++ suffix ++ "_v1"

def Family.xml (family : Family) (resource : Resource) (element quote : String) : XmlAnchor :=
  let path := match family with
    | .ext => "wayland-protocols/staging/ext-data-control/ext-data-control-v1.xml"
    | .wlr => "wlroots/wlr-data-control-unstable-v1.xml"
  ⟨path, family.iface resource, element, quote⟩

def identify (iface : String) : Option (Family × Resource) :=
  match iface with
  | "ext_data_control_manager_v1" => some (.ext, .manager)
  | "ext_data_control_device_v1" => some (.ext, .device)
  | "ext_data_control_source_v1" => some (.ext, .source)
  | "ext_data_control_offer_v1" => some (.ext, .offer)
  | "zwlr_data_control_manager_v1" => some (.wlr, .manager)
  | "zwlr_data_control_device_v1" => some (.wlr, .device)
  | "zwlr_data_control_source_v1" => some (.wlr, .source)
  | "zwlr_data_control_offer_v1" => some (.wlr, .offer)
  | _ => none

def interfaces : List String :=
  [.ext, .wlr].flatMap fun (f : Family) =>
    [.manager, .device, .source, .offer].map f.iface

def Family.maxVersion : Family → Nat
  | .ext => Wire.ext_data_control_manager_v1.version
  | .wlr => Wire.zwlr_data_control_manager_v1.version

def Family.primarySince : Family → Nat
  | .ext => 1
  | .wlr => 2

def Family.usedSourceSince : Family → Nat
  | .ext => Wire.ext_data_control_device_v1.Enum_error.used_source.since
  | .wlr => Wire.zwlr_data_control_device_v1.Enum_error.used_source.since

def Family.usedSourceCode : Family → Int
  | .ext => Wire.ext_data_control_device_v1.Enum_error.used_source.value
  | .wlr => Wire.zwlr_data_control_device_v1.Enum_error.used_source.value

def Family.invalidOfferCode : Family → Int
  | .ext => Wire.ext_data_control_source_v1.Enum_error.invalid_offer.value
  | .wlr => Wire.zwlr_data_control_source_v1.Enum_error.invalid_offer.value

def Family.deviceText : Family → String
  | .ext => "ext_data_control_device"
  | .wlr => "wlr_data_control_device"

def Family.offerText : Family → String
  | .ext => "ext_data_control_offer"
  | .wlr => "wlr_data_control_offer"

structure Device where
  seat : Id
  version : Nat
  finished : Bool := false
  pending : Option Id := none
  clipboard : Option Id := none
  primary : Option Id := none
  deriving Repr

def Device.current (device : Device) : SelectionKind → Option Id
  | .clipboard => device.clipboard
  | .primary => device.primary

def Device.assign (device : Device) (kind : SelectionKind) (offer : Option Id) : Device :=
  match kind with
  | .clipboard => {device with clipboard := offer, pending := none}
  | .primary => {device with primary := offer, pending := none}

structure Source where
  mimes : List String := []
  used : Option SelectionKind := none
  cancelled : Bool := false
  deriving Repr

inductive OfferPhase where
  | introduced | active (kind : SelectionKind) | expired
  deriving BEq, DecidableEq, Repr

structure Offer where
  device : Id
  mimes : List String := []
  phase : OfferPhase := .introduced
  deriving Repr

structure Data where
  managers : Id → Option Nat := fun _ => none
  devices : Id → Option Device := fun _ => none
  sources : Id → Option Source := fun _ => none
  offers : Id → Option Offer := fun _ => none
  primarySupport : Option Bool := none
  removedSeats : List Id := []

abbrev DWorld := World Data
abbrev DState := State Data

inductive Op where
  | createSource (newId : Id)
  | getDevice (newId seat : Id)
  | sourceOffer (mime : String)
  | setSelection (kind : SelectionKind) (source : Option Id) (primarySupported : Bool)
  | receive (mime : String)
  deriving Repr

def replace (values : Id → Option α) (key : Id) (value : Option α) : Id → Option α :=
  fun id => if id = key then value else values id

def putDevice (w : DWorld) (id : Id) (device : Option Device) : DWorld :=
  w.withData {w.data with devices := replace w.data.devices id device}

def putSource (w : DWorld) (id : Id) (source : Option Source) : DWorld :=
  w.withData {w.data with sources := replace w.data.sources id source}

def putOffer (w : DWorld) (id : Id) (offer : Option Offer) : DWorld :=
  w.withData {w.data with offers := replace w.data.offers id offer}

def editOffer (w : DWorld) (id : Option Id) (edit : Offer → Offer) : DWorld :=
  match id with
  | some key => putOffer w key ((w.data.offers key).map edit)
  | none => w

def withPrimary (w : DWorld) (supported : Bool) : DWorld :=
  w.withData {w.data with primarySupport := some supported}

def liveAs (w : DWorld) (family : Family) (resource : Resource) (id : Id) : Bool :=
  w.liveRecipient ⟨id, family.iface resource, "", []⟩

structure Bind where
  world : DWorld
  id : Id
  version : Nat

def bindClause (family : Family) : Clause Bind (Decision Data) where
  id := "data_control.manager.bind"
  xml := family.xml .manager "description" "This interface is a manager that allows creating per-seat data device controls."
  phase := .receiver
  guard := Guard.ofDecidable fun c => 1 ≤ c.version ∧ c.version ≤ family.maxVersion
  effect c :=
    let w := c.world.put c.id (.foreign (family.iface .manager))
    .accept (w.withData {w.data with managers := replace w.data.managers c.id (some c.version)})

structure NewSource where
  world : DWorld
  newId : Id

def newSourceClause (family : Family) : Clause NewSource (Decision Data) where
  id := "data_control.manager.create_data_source"
  xml := family.xml .manager "request/create_data_source" "Create a new data source."
  phase := .arguments
  guard := Guard.ofBool fun c => c.world.fresh c.newId
  effect c := .accept (putSource (c.world.put c.newId (.foreign (family.iface .source)))
    c.newId (some {}))

structure NewDevice where
  world : DWorld
  newId : Id
  seatProxy : Id
  seat : Id
  version : Nat

def newDeviceClause (family : Family) : Clause NewDevice (Decision Data) where
  id := "data_control.manager.get_data_device"
  xml := family.xml .manager "request/get_data_device"
    "Create a data device that can be used to manage a seat's selection."
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.world.fresh c.newId = true ∧
    c.world.seatKey c.seatProxy = some c.seat
  effect c := .accept (putDevice (c.world.put c.newId (.foreign (family.iface .device)))
    c.newId (some {seat := c.seat, version := c.version}))

structure Retirement where
  world : DWorld
  id : Id

def expireDeviceOffers (w : DWorld) (id : Id) : DWorld :=
  w.withData {w.data with offers := fun key =>
    (w.data.offers key).map fun offer =>
      if offer.device = id then {offer with phase := .expired} else offer}

def retireManagerClause (family : Family) : Clause Retirement (Decision Data) where
  id := "data_control.manager.destroy"
  xml := family.xml .manager "request/destroy"
    "All objects created by the manager will still remain valid, until their appropriate destroy request has been called."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.data.managers c.id).isSome
  effect c := .accept ((c.world.kill c.id).withData
    {c.world.data with managers := replace c.world.data.managers c.id none})

def retireDeviceClause (family : Family) : Clause Retirement (Decision Data) where
  id := "data_control.device.destroy"
  xml := family.xml .device "request/destroy" "Destroys the data device object."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.data.devices c.id).isSome
  effect c := .accept (putDevice (expireDeviceOffers (c.world.kill c.id) c.id) c.id none)

def retireSourceClause (family : Family) : Clause Retirement (Decision Data) where
  id := "data_control.source.destroy"
  xml := family.xml .source "request/destroy" "Destroys the data source object."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.data.sources c.id).isSome
  effect c := .accept (putSource (c.world.kill c.id) c.id none)

def retireOfferClause (family : Family) : Clause Retirement (Decision Data) where
  id := "data_control.offer.destroy"
  xml := family.xml .offer "request/destroy" "Destroys the data offer object."
  phase := .effect
  guard := Guard.ofBool fun c => (c.world.data.offers c.id).isSome
  effect c := .accept (putOffer (c.world.kill c.id) c.id none)

structure Advertise where
  world : DWorld
  id : Id
  source : Source
  mime : String

def advertiseClause (family : Family) : Clause Advertise (Decision Data) where
  id := "data_control.source.offer.mime"
  xml := family.xml .source "request/offer"
    "This request adds a MIME type to the set of MIME types advertised to targets."
  phase := .state
  guard := Guard.ofDecidable fun c => c.source.used = none ∧ c.source.cancelled = false
  effect c := .accept (putSource c.world c.id
    (some {c.source with mimes := c.mime :: c.source.mimes}))

def invalidOfferClause (family : Family) : Clause Advertise (Decision Data) where
  id := "data_control.source.offer.after_clipboard"
  xml := family.xml .source "request/offer"
    ("Calling this after " ++ family.deviceText ++ ".set_selection is a protocol error.")
  phase := .state
  guard := Guard.ofDecidable fun c => c.source.used = some .clipboard
  effect c := err c.id (family.iface .source) family.invalidOfferCode

def latePrimaryOfferClause (family : Family) : Clause Advertise (Decision Data) where
  id := "data_control.source.offer.after_primary"
  xml := family.xml .source "request/offer"
    ("Calling this after " ++ family.deviceText ++ ".set_selection is a protocol error.")
  phase := .state
  guard := Guard.ofDecidable fun c => c.source.used = some .primary
  effect _ := .gap {name := "dataControl.offerAfterPrimary"}

structure Selection where
  world : DWorld
  deviceId : Id
  device : Device
  kind : SelectionKind
  sourceId : Option Id
  primarySupported : Bool

def Selection.method (kind : SelectionKind) : String :=
  match kind with
  | .clipboard => "set_selection"
  | .primary => "set_primary_selection"

def Selection.element (kind : SelectionKind) : String :=
  "request/" ++ Selection.method kind

def Selection.available (family : Family) (c : Selection) : Bool :=
  decide (c.kind = .clipboard) || family.primarySince ≤ c.device.version

def Selection.operational (c : Selection) : Bool :=
  !c.device.finished && !c.world.data.removedSeats.contains c.device.seat

def Selection.applies (family : Family) (c : Selection) : Bool :=
  c.available family && c.operational && (decide (c.kind = .clipboard) || c.primarySupported)

def Selection.source (c : Selection) : Option (Id × Source) := do
  let id ← c.sourceId
  let source ← c.world.data.sources id
  return (id, source)

def Selection.apply (c : Selection) : DWorld × List Event :=
  let w := if c.kind = .primary then withPrimary c.world true else c.world
  let w := match c.source with
    | none => w
    | some (id, source) => putSource w id (some {source with used := some c.kind})
  w.select c.device.seat c.kind c.sourceId

def Family.reuseText : Family → String
  | .ext => "Attempting to use a previously used source triggers the used_source protocol error."
  | .wlr => "Attempting to use a previously used source is a protocol error."

def primaryVersionClause (family : Family) : Clause Selection (Decision Data) where
  id := "data_control.device.set_primary_selection.version"
  xml := family.xml .device "request/set_primary_selection"
    ("<request name=\"set_primary_selection\"" ++ (if family == .wlr then " since=\"2\"" else "") ++ ">")
  phase := .receiver
  guard := Guard.ofBool fun c => !c.available family
  effect _ := badMethod

def unsupportedPrimaryClause (family : Family) : Clause Selection (Decision Data) where
  id := "data_control.device.set_primary_selection.unsupported"
  xml := family.xml .device "request/set_primary_selection"
    "The compositor will ignore this request if it does not support primary selection."
  phase := .state
  guard := Guard.ofBool fun c => c.available family && c.operational &&
    decide (c.kind = .primary) && !c.primarySupported
  effect c := .accept (withPrimary c.world false)

private def useSourceClauseFor (family : Family) (kind : SelectionKind) (id : String) : Clause Selection (Decision Data) where
  id := id
  xml := family.xml .device (Selection.element kind)
    (if kind == .clipboard then
      "This request asks the compositor to set the selection to the data from the source on behalf of the client."
    else "This request asks the compositor to set the primary selection to the data from the source on behalf of the client.")
  phase := .state
  guard := Guard.ofBool fun c => decide (c.kind = kind) && c.applies family &&
    c.source.any fun (id, source) =>
      liveAs c.world family .source id && source.used.isNone && !source.cancelled
  effect c := let (w, events) := c.apply; .accept w events

def useSourceClause (family : Family) : SelectionKind → Clause Selection (Decision Data)
  | .clipboard =>
    useSourceClauseFor family .clipboard (id := "data_control.device.set_selection.use_source")
  | .primary =>
    useSourceClauseFor family .primary (id := "data_control.device.set_primary_selection.use_source")

private def clearSelectionClauseFor (family : Family) (kind : SelectionKind) (id : String) : Clause Selection (Decision Data) where
  id := id
  xml := family.xml .device (Selection.element kind)
    (if kind == .clipboard then "To unset the selection, set the source to NULL."
    else "To unset the primary selection, set the source to NULL.")
  phase := .state
  guard := Guard.ofBool fun c => decide (c.kind = kind) && c.applies family && c.sourceId.isNone
  effect c := let (w, events) := c.apply; .accept w events

def clearSelectionClause (family : Family) : SelectionKind → Clause Selection (Decision Data)
  | .clipboard =>
    clearSelectionClauseFor family .clipboard (id := "data_control.device.set_selection.clear")
  | .primary =>
    clearSelectionClauseFor family .primary (id := "data_control.device.set_primary_selection.clear")

private def usedSourceClauseFor (family : Family) (kind : SelectionKind) (id : String) : Clause Selection (Decision Data) where
  id := id
  xml := family.xml .device (Selection.element kind) family.reuseText
  phase := .state
  guard := Guard.ofBool fun c => decide (c.kind = kind) && c.applies family &&
    family.usedSourceSince ≤ c.device.version &&
    c.source.any fun (_, source) => source.used.isSome
  effect c := err c.deviceId (family.iface .device) family.usedSourceCode

def usedSourceClause (family : Family) : SelectionKind → Clause Selection (Decision Data)
  | .clipboard =>
    usedSourceClauseFor family .clipboard (id := "data_control.device.set_selection.used_source")
  | .primary =>
    usedSourceClauseFor family .primary (id := "data_control.device.set_primary_selection.used_source")

def earlyUsedSourceClause (family : Family) : Clause Selection (Decision Data) where
  id := "data_control.device.selection.used_source_before_enum"
  xml := family.xml .device "request/set_selection" family.reuseText
  phase := .state
  guard := Guard.ofBool fun c => c.applies family && c.device.version < family.usedSourceSince &&
    c.source.any fun (_, source) => source.used.isSome
  effect _ := .gap {name := "dataControl.usedSourceBeforeEnum", requiresError := true}

def deadDeviceClause (family : Family) : Clause Selection (Decision Data) where
  id := "data_control.device.selection.after_finished"
  xml := family.xml .device "event/finished"
    "This data control object is no longer valid and should be destroyed by the client."
  phase := .receiver
  guard := Guard.ofBool fun c => c.available family && !c.operational
  effect _ := .gap {name := "dataControl.requestAfterFinished"}

def selectionDecision (family : Family) (c : Selection) : Decision Data := Id.run do
  let receiver := [primaryVersionClause family, deadDeviceClause family]
  if let [clause] := Clause.active receiver .receiver [] c then
    return Decision.ofClause clause c
  if !c.sourceId.all (liveAs c.world family .source) then return badObject
  let branches := [unsupportedPrimaryClause family, useSourceClause family c.kind,
    clearSelectionClause family c.kind, usedSourceClause family c.kind, earlyUsedSourceClause family]
  match Clause.active branches .state [] c with
  | [clause] => return Decision.ofClause clause c
  | [] => return .gap {name := "dataControl.selectionSourceUnproven"}
  | _ => return .gap {name := "dataControl.selectionClauseOverlap"}

structure Receive where
  world : DWorld
  offer : Offer
  mime : String

def Receive.active (c : Receive) : Bool :=
  match c.offer.phase with
  | .active _ => true
  | _ => false

def receiveClause (family : Family) : Clause Receive (Decision Data) where
  id := "data_control.offer.receive"
  xml := family.xml .offer "request/receive"
    "This request may happen multiple times for different MIME types."
  phase := .state
  guard := Guard.ofBool fun c => c.active && c.offer.mimes.contains c.mime
  effect c := .accept c.world

def receiveUnlistedMimeClause (family : Family) : Clause Receive (Decision Data) where
  id := "data_control.offer.receive.unlisted_mime"
  xml := family.xml .offer "request/receive"
    "To transfer the offered data, the client issues this request and indicates the MIME type it wants to receive."
  phase := .state
  guard := Guard.ofBool fun c => c.active && !c.offer.mimes.contains c.mime
  effect c := .accept c.world

def receiveBoundaryClause (family : Family) : Clause Receive (Decision Data) where
  id := "data_control.offer.receive.inactive"
  xml := family.xml .offer "request/receive"
    "To transfer the offered data, the client issues this request and indicates the MIME type it wants to receive."
  phase := .state
  guard := Guard.ofBool fun c => !c.active
  effect _ := .gap {name := "dataControl.inactiveOffer"}

def rules : Rules Data Op := fun state id object action => do
  let .foreign iface := object | none
  let (family, resource) ← identify iface
  let w := state.world
  match resource, action with
  | .manager, .core (.bind _ version) =>
    let c : Bind := ⟨w, id, version⟩
    let clause := bindClause family
    return if clause.test c then Decision.ofClause clause c else badMethod
  | .manager, .protocol (.createSource newId) =>
    let c : NewSource := ⟨w, newId⟩
    let clause := newSourceClause family
    return if clause.test c then Decision.ofClause clause c else badObject
  | .manager, .protocol (.getDevice newId proxy) =>
    let some seat := w.seatKey proxy | return badObject
    let some version := w.data.managers id | return badObject
    let c : NewDevice := ⟨w, newId, proxy, seat, version⟩
    let clause := newDeviceClause family
    return if clause.test c then Decision.ofClause clause c else badObject
  | resource, .core .destroy =>
    let c : Retirement := ⟨w, id⟩
    let clause := match resource with
      | .manager => retireManagerClause family
      | .device => retireDeviceClause family
      | .source => retireSourceClause family
      | .offer => retireOfferClause family
    return if clause.test c then Decision.ofClause clause c else badObject
  | .device, .protocol (.setSelection kind sourceId supported) =>
    let some device := w.data.devices id | return badObject
    return selectionDecision family ⟨w, id, device, kind, sourceId, supported⟩
  | .source, .protocol (.sourceOffer mime) =>
    let some source := w.data.sources id | return badObject
    let c : Advertise := ⟨w, id, source, mime⟩
    let clauses := [advertiseClause family, invalidOfferClause family, latePrimaryOfferClause family]
    match Clause.active clauses .state [] c with
    | [clause] => return Decision.ofClause clause c
    | [] => return .gap {name := "dataControl.offerOnInvalidSource"}
    | _ => return .gap {name := "dataControl.sourceClauseOverlap"}
  | .offer, .protocol (.receive mime) =>
    let some offer := w.data.offers id | return badObject
    let c : Receive := ⟨w, offer, mime⟩
    let clauses := [receiveClause family, receiveUnlistedMimeClause family, receiveBoundaryClause family]
    match Clause.active clauses .state [] c with
    | [clause] => return Decision.ofClause clause c
    | _ => return .gap {name := "dataControl.receiveClauseOverlap"}
  | _, _ => return badMethod

def step := Wayland.step rules

structure DeviceEvent where
  world : DWorld
  id : Id
  device : Device

structure NewOffer extends DeviceEvent where
  offerId : Id

def introduceOfferClause (family : Family) : Clause NewOffer DWorld where
  id := "data_control.device.data_offer.introduce"
  xml := family.xml .device "event/data_offer"
    ("The data_offer event introduces a new " ++ family.offerText ++ " object, which will subsequently be used in either the " ++
      family.deviceText ++ ".selection event (for the regular clipboard selections) or the " ++
      family.deviceText ++ ".primary_selection event (for the primary clipboard selections).")
  phase := .arguments
  guard := Guard.ofBool fun c => !c.device.finished && c.device.pending.isNone &&
    c.world.fresh c.offerId
  effect c :=
    let w := c.world.put c.offerId (.foreign (family.iface .offer))
    let w := putOffer w c.offerId (some {device := c.id})
    putDevice w c.id (some {c.device with pending := some c.offerId})

structure AnnounceMime where
  world : DWorld
  id : Id
  offer : Offer
  mime : String

def mimeEventClause (family : Family) : Clause AnnounceMime DWorld where
  id := "data_control.offer.offer.mime"
  xml := family.xml .offer "event/offer" "One event per offered MIME type."
  phase := .state
  guard := Guard.ofBool fun c => c.offer.phase == .introduced &&
    !c.offer.mimes.contains c.mime &&
    (c.world.data.devices c.offer.device).any fun device =>
      !device.finished && device.pending == some c.id
  effect c := putOffer c.world c.id (some {c.offer with mimes := c.mime :: c.offer.mimes})

structure SelectionEvent extends DeviceEvent where
  kind : SelectionKind
  offerId : Option Id

def SelectionEvent.announcesPrimary (c : SelectionEvent) : Bool := decide (c.kind = .primary)

def SelectionEvent.referenceValid (family : Family) (c : SelectionEvent) : Bool :=
  match c.offerId with
  | none => c.device.pending.isNone
  | some id => c.device.pending == some id && liveAs c.world family .offer id &&
    (c.world.data.offers id).any fun offer =>
      offer.device == c.id && offer.phase == .introduced

def SelectionEvent.replace (c : SelectionEvent) : DWorld :=
  let w := editOffer c.world (c.device.current c.kind) fun offer => {offer with phase := .expired}
  let w := editOffer w c.offerId fun offer => {offer with phase := .active c.kind}
  let w := putDevice w c.id (some (c.device.assign c.kind c.offerId))
  if c.announcesPrimary then withPrimary w true else w

def selectionEventVersionClause (family : Family) : Clause SelectionEvent Unit where
  id := "data_control.device.primary_selection.version"
  xml := family.xml .device "event/primary_selection"
    ("<event name=\"primary_selection\"" ++ (if family == .wlr then " since=\"2\"" else "") ++ ">")
  phase := .receiver
  guard := Guard.ofBool fun c => !c.announcesPrimary || family.primarySince ≤ c.device.version
  effect _ := ()

private def selectionEventClauseFor (family : Family) (kind : SelectionKind) (id : String) : Clause SelectionEvent DWorld where
  id := id
  xml := family.xml .device
    (if kind == .clipboard then "event/selection" else "event/primary_selection")
    ("The " ++ family.offerText ++ " is valid until a new " ++
      family.offerText ++ " or NULL is received.")
  phase := .state
  guard := Guard.ofBool fun c => decide (c.kind = kind) && !c.device.finished &&
    (!c.announcesPrimary || c.world.data.primarySupport != some false) &&
    c.referenceValid family
  effect c := c.replace

def selectionEventClause (family : Family) : SelectionKind → Clause SelectionEvent DWorld
  | .clipboard =>
    selectionEventClauseFor family .clipboard (id := "data_control.device.selection.replace_offer")
  | .primary =>
    selectionEventClauseFor family .primary (id := "data_control.device.primary_selection.replace_offer")

def finishClause (family : Family) : Clause DeviceEvent DWorld where
  id := "data_control.device.finished"
  xml := family.xml .device "event/finished"
    "This data control object is no longer valid and should be destroyed by the client."
  phase := .state
  guard := Guard.ofBool fun c => !c.device.finished
  effect c := putDevice (expireDeviceOffers c.world c.id) c.id
    (some {c.device with finished := true, pending := none, clipboard := none, primary := none})

structure SourceEvent where
  world : DWorld
  id : Id
  source : Source

structure SendEvent extends SourceEvent where
  mime : String

def sendEventClause (family : Family) : Clause SendEvent DWorld where
  id := "data_control.source.send"
  xml := family.xml .source "event/send"
    "Send the data as the specified MIME type over the passed file descriptor, then close it."
  phase := .state
  guard := Guard.ofBool fun c => c.source.used.isSome && !c.source.cancelled
  effect c := c.world

def cancelSource (w : DWorld) (id : Id) (source : Source) : DWorld :=
  let w := putSource w id (some {source with cancelled := true})
  {w with selections := fun key => (w.selections key).filter (· != id)}

def cancelledClause (family : Family) : Clause SourceEvent DWorld where
  id := "data_control.source.cancelled"
  xml := family.xml .source "event/cancelled" "This data source is no longer valid."
  phase := .state
  guard := Guard.ofBool fun c => c.source.used.isSome && !c.source.cancelled
  effect c := cancelSource c.world c.id c.source

end Wayland.DataControl
