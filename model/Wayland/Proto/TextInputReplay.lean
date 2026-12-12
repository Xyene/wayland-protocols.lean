import Wayland.Proto.TextInput
import Wayland.Replay

open Replay

namespace Wayland.TextInput

private def actionBytes (s : String) : Option (List Nat) := do
  let chars := (s.drop 2).toString.toList
  if !s.startsWith "a:" || chars.length % 8 != 0 ||
      !chars.all (fun c => c.isDigit || ('a' <= c.toLower && c.toLower <= 'f')) then none else
    let hex := fun (c : Char) =>
      if c.isDigit then c.toNat - '0'.toNat
      else c.toLower.toNat - 'a'.toNat + 10
    let rec collect : List Char → List Nat
      | a :: b :: c :: d :: e :: f :: g :: h :: rest =>
        ((hex a * 16 + hex b) + (hex c * 16 + hex d) * 256 +
          (hex e * 16 + hex f) * 65536 + (hex g * 16 + hex h) * 16777216) :: collect rest
      | _ => []
    return collect chars

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op :=
  let u := fun i => num (m.arg i)
  let i := fun x => integer (m.arg x)
  let t := str (m.arg 0)
  match m.interface, m.name with
  | "zwp_text_input_manager_v3", "get_text_input" => some (.getApp (u 0) (u 1) (m.version.getD 1))
  | "zwp_input_method_manager_v2", "get_input_method" => some (.getMethod (u 1) (u 0))
  | "zwp_text_input_v3", "enable" => some (.appEnable true)
  | "zwp_text_input_v3", "disable" => some (.appEnable false)
  | "zwp_text_input_v3", "set_surrounding_text" => some (.appSurrounding ⟨t, i 1, i 2⟩)
  | "zwp_text_input_v3", "set_text_change_cause" => some (.appCause (u 0))
  | "zwp_text_input_v3", "set_content_type" => some (.appContent (u 0) (u 1))
  | "zwp_text_input_v3", "set_cursor_rectangle" => some (.appRectangle ⟨i 0, i 1, i 2, i 3⟩)
  | "zwp_text_input_v3", "set_available_actions" => (actionBytes t).map Op.appActions
  | "zwp_text_input_v3", "show_input_panel" => some (.appPanelHint true)
  | "zwp_text_input_v3", "hide_input_panel" => some (.appPanelHint false)
  | "zwp_text_input_v3", "commit" => some .appCommit
  | "zwp_input_method_v2", "commit_string" => some (.methodInsert t)
  | "zwp_input_method_v2", "set_preedit_string" => some (.methodPreedit ⟨t, i 1, i 2⟩)
  | "zwp_input_method_v2", "delete_surrounding_text" => some (.methodDelete (u 0) (u 1))
  | "zwp_input_method_v2", "commit" => some (.methodCommit (u 0))
  | "zwp_input_method_v2", "get_input_popup_surface" => some (.getPopup (u 0) (u 1))
  | "zwp_input_method_v2", "grab_keyboard" => some (.getGrab (u 0))
  | _, _ => none

def observeApp (d : Data) (a : App) (m : Message) : Data :=
  let id := m.object
  let u := fun i => num (m.arg i)
  let i := fun x => integer (m.arg x)
  let text := (m.arg 0).getStr?.toOption
  let put := d.putApp id
  match m.name with
  | "enter" | "leave" =>
    -- “After an enter event ... all state information is invalidated.”
    -- Leave “clears the current surface”; the next enter starts clean.
    let focus := if m.name == "enter" then nullable (m.arg 0) else none
    {(put (a.resetFocus focus)) with enabled := clearOwner d.enabled id}
  | "preedit_string" =>
    put {a with incoming := {a.incoming with preedit := some ⟨text.getD "", i 1, i 2⟩}}
  | "commit_string" => put {a with incoming := {a.incoming with insert := text}}
  | "delete_surrounding_text" => put {a with incoming := {a.incoming with delete := some (u 0, u 1)}}
  | "action" =>
    put {a with incoming := {a.incoming with action := some (u 0, u 1)}}
  | "language" => put {a with language := text.getD ""}
  | "done" =>
    -- “This event replaces the current state with the pending state.”
    put {a with applied := a.incoming, incoming := {}}
  | _ => d

def observeMethod (d : Data) (i : Method) (m : Message) : Data :=
  let put := d.putMethod m.object
  let u := fun n => num (m.arg n)
  match m.name with
  | "activate" => put i.activate
  | "deactivate" => put {i with pendingActive := some false}
  | "done" => put i.finishEvents
  | "unavailable" =>
    let unavailable := {i with
      available := false, unavailableObserved := true, active := false, pendingActive := none}
    {(put unavailable) with provider := clearOwner d.provider m.object}
  | "surrounding_text" =>
    let range := ⟨str (m.arg 0), integer (m.arg 1), integer (m.arg 2)⟩
    put {i with pendingText := {i.pendingText with surrounding := some range}}
  | "text_change_cause" => put {i with pendingText := {i.pendingText with cause := u 0}}
  | "content_type" => put {i with pendingText := {i.pendingText with content := some (u 0, u 1)}}
  | _ => d

def observe (w : World Data) (m : Message) : World Data := Id.run do
  let d := w.data
  let id := m.object
  if m.interface == textInput then
    let some a := d.apps.lookup id | return w
    return w.withData (observeApp d a m)
  if m.interface == inputMethod then
    let some i := d.methods.lookup id | return w
    return w.withData (observeMethod d i m)
  if m.interface == keyboardGrab && m.name == "repeat_info" then
    let some g := d.grabs.lookup id | return w
    return w.withData {d with grabs := replace d.grabs id {g with repeated := true}}
  if m.interface == popup && m.name == "text_input_rectangle" then
    let some p := d.popups.lookup id | return w
    let i := fun x => integer (m.arg x)
    let popups := replace d.popups id {p with rectangle := some ⟨i 0, i 1, i 2, i 3⟩}
    return w.withData {d with popups}
  return w

def validateEvent (s : State Data) (m : Message) : Option String := Id.run do
  let d := s.world.data
  if m.interface == textInput then
    let some a := d.apps.lookup m.object | return none
    let since := Wayland.Wire.zwp_text_input_v3.events.find? (·.name == m.name)
    if since.any (fun info => a.version < info.since) then
      return some "text-input event unavailable at the resource version"
    -- Earlier done events can be in flight. Count requests without wrapping:
    -- after a full serial cycle, a wire serial may be from an earlier cycle.
    if m.name == "done" && num (m.arg 0) > a.commits then
      return some "text-input done refers to a commit not issued"
    if m.name == "enter" && a.focus.any (fun surface => (s.world.surface surface).isSome) then
      return some "text-input enter arrived before leave"
    if m.name == "leave" && a.focus.isSome && a.focus != nullable (m.arg 0) &&
        (nullable (m.arg 0)).isSome then
      return some "text-input leave names a different surface"
  if m.interface == inputMethod then
    let some i := d.methods.lookup m.object | return none
    if i.unavailableObserved || (!i.available && m.name != "unavailable") then
      return some "event after input method became unavailable"
  if m.interface == keyboardGrab then
    let some g := d.grabs.lookup m.object | return none
    if m.name == "key" && num (m.arg 3) == 1 && !g.repeated then
      return some "grabbed key press arrived before repeat_info"
    if m.name == "repeat_info" && (integer (m.arg 0) < 0 || integer (m.arg 1) < 0) then
      return some "keyboard grab sent negative repeat rate or delay"
  return none

-- “Requests to enable a text input when another text input is enabled on
-- the same seat must be ignored by compositor.” Edits from the input method
-- therefore reach only the enabled text input of the seat.
def refuteEvent (s : State Data) (m : Message) : Bool :=
  m.interface == textInput &&
    ["preedit_string", "commit_string", "delete_surrounding_text"].contains m.name &&
    (s.world.data.apps.lookup m.object).any fun a =>
      (s.world.data.enabled a.seat).any (· != m.object)

def surfaceCommit (d : Data) (surface : Id) : Data :=
  {d with apps := d.apps.map fun (id, a) => (id, a.surfaceCommit surface)}

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [textManager, textInput, methodManager, inputMethod, popup, keyboardGrab]
  rules
  decode
  observe
  refuteEvent
  validateEvent
  afterRequest _ m after :=
    if m.interface == "wl_surface" && m.name == "commit" then
      {after with world := after.world.withData (surfaceCommit after.world.data m.object)}
    else after
  coverage m :=
    if m.interface == textInput && m.name == "set_available_actions" then
      some "available_actions array contents were not decoded"
    else none

private def editEvent (object : Nat) : Message :=
  ⟨"event", 1, object, textInput, "commit_string", #[Lean.toJson "edit"], none, some 1, .null, none⟩

-- Text inputs 4 and 5 share seat 1, and 4 holds the enable.
private def competing : State Data :=
  let state := Wayland.initial ({} : Data)
  let data := ((({} : Data).putApp 4 {seat := 1, version := 1, focus := some 9}).putApp 5
    {seat := 1, version := 1, focus := some 9})
  {state with world := state.world.withData {data with enabled := setOwner data.enabled 1 (some 4)}}

theorem competingEditRefuted :
    protocol.refuteEvent competing (editEvent 5) = true ∧
    protocol.refuteEvent competing (editEvent 4) = false := by
  exact ⟨rfl, rfl⟩

#print axioms competingEditRefuted

end Wayland.TextInput
