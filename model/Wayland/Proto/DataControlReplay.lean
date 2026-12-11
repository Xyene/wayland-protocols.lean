import Wayland.Proto.DataControl
import Wayland.Replay

open Replay

namespace Wayland.DataControl

private def decode (_ : DState) (m : Message) (_ : List Message) : Option Op := do
  let (_, resource) ← identify m.interface
  let n i := num (m.arg i)
  match resource, m.name with
  | .manager, "create_data_source" => some (.createSource (n 0))
  | .manager, "get_data_device" => some (.getDevice (n 0) (n 1))
  | .device, "set_selection" => some (.setSelection .clipboard (nullable (m.arg 0)) true)
  | .source, "offer" => some (.sourceOffer (str (m.arg 0)))
  | .offer, "receive" => some (.receive (str (m.arg 0)))
  | _, _ => none

private def decodeChoices (s : DState) (m : Message) : List Op :=
  if (identify m.interface).any (·.2 == .device) && m.name == "set_primary_selection" then
    let make := Op.setSelection .primary (nullable (m.arg 0))
    match s.world.data.primarySupport with
    | some supported => [make supported]
    | none => [make true, make false]
  else []

private abbrev Observation := StateT (List String) (Except String)

private def eventClause (clause : Clause Context Effect) (context : Context) : Observation Effect := do
  if !clause.test context then throw clause.id
  modify (clause.id :: ·)
  return clause.effect context

def observeMessage (w : DWorld) (m : Message) : Observation DWorld := do
  if m.interface == "wl_registry" && m.name == "global_remove" then
    let seat := num (m.arg 0)
    return w.withData {w.data with removedSeats := seat :: w.data.removedSeats}
  let some (family, resource) := identify m.interface | return w
  let id := m.object
  match resource with
  | .device =>
    let some d := w.data.devices id | throw "dataControl.device.unprovenReceiver"
    let context : DeviceEvent := ⟨w, id, d⟩
    match m.name with
    | "data_offer" =>
      let some newId := nullable (m.arg 0) | throw "dataControl.device.unprovenNewOffer"
      eventClause (introduceOfferClause family) ⟨context, newId⟩
    | "selection" | "primary_selection" =>
      let kind := if m.name == "primary_selection" then SelectionKind.primary else .clipboard
      let c : SelectionEvent := ⟨context, kind, nullable (m.arg 0)⟩
      if kind == .primary then
        eventClause (selectionEventVersionClause family) c
      eventClause (selectionEventClause family kind) c
    | "finished" => eventClause (finishClause family) context
    | _ => throw "dataControl.device.unsupportedEvent"
  | .source =>
    let some source := w.data.sources id | throw "dataControl.source.unprovenReceiver"
    let context : SourceEvent := ⟨w, id, source⟩
    match m.name with
    | "send" => eventClause (sendEventClause family) ⟨context, str (m.arg 0)⟩
    | "cancelled" => eventClause (cancelledClause family) context
    | _ => throw "dataControl.source.unsupportedEvent"
  | .offer =>
    let some offer := w.data.offers id | throw "dataControl.offer.unprovenReceiver"
    match m.name with
    | "offer" => eventClause (mimeEventClause family) ⟨w, id, offer, str (m.arg 0)⟩
    | _ => throw "dataControl.offer.unsupportedEvent"
  | .manager => throw "dataControl.manager.unsupportedEvent"

def protocol : Protocol Data Op where
  initial := {}
  interfaces
  traceInterfaces := ["wl_registry"]
  rules
  decode
  decodeChoices
  observe w m := (((observeMessage w m).run []).map Prod.fst).toOption.getD w
  observeClauses w m := (((observeMessage w m).run []).map Prod.snd).toOption.getD []
  validateEvent s m :=
    match (observeMessage s.world m).run [] with
    | .ok _ => none
    | .error reason => some reason

end Wayland.DataControl
