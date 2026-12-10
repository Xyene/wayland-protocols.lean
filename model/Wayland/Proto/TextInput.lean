import Wayland.Core
import Wayland.Wire.TextInput

namespace Wayland.TextInput

open Lean

abbrev textInput := "zwp_text_input_v3"
abbrev textManager := "zwp_text_input_manager_v3"
abbrev inputMethod := "zwp_input_method_v2"
abbrev methodManager := "zwp_input_method_manager_v2"
abbrev popup := "zwp_input_popup_surface_v2"
abbrev keyboardGrab := "zwp_input_method_keyboard_grab_v2"

structure Rectangle where
  x : Int
  y : Int
  width : Int
  height : Int
  deriving Repr

structure TextRange where
  text : String
  cursor : Int
  anchor : Int
  deriving Repr

structure TextState where
  surrounding : Option TextRange := none
  cause : Nat := 0
  content : Option (Nat × Nat) := none
  rectangle : Option Rectangle := none
  actions : List Nat := []
  deriving Repr

structure Edits where
  insert : Option String := none
  preedit : Option TextRange := none
  delete : Option (Nat × Nat) := none
  deriving Repr, Inhabited

structure App where
  seat : Id
  version : Nat
  focus : Option Id := none
  pending : TextState := {}
  current : TextState := {}
  pendingEnable : Option Bool := none
  committedRectangle : Option Rectangle := none
  commits : Nat := 0
  incoming : Edits := {}
  applied : Edits := {}
  deriving Repr

structure Method where
  seat : Id
  available : Bool := true
  active : Bool := false
  pendingActive : Option Bool := none
  done : Nat := 0
  pendingText : TextState := {}
  currentText : TextState := {}
  pendingEdits : Edits := {}
  currentEdits : Edits := {}
  deriving Repr

structure Popup where
  method : Id
  surface : Id
  rectangle : Option Rectangle := none
  deriving Repr

structure Grab where
  method : Id
  repeated : Bool := false
  deriving Repr

structure Data where
  apps : List (Id × App) := []
  methods : List (Id × Method) := []
  popups : List (Id × Popup) := []
  grabs : List (Id × Grab) := []
  enabled : Id → Option Id := fun _ => none
  provider : Id → Option Id := fun _ => none

def replace (entries : List (Id × α)) (id : Id) (item : α) : List (Id × α) :=
  (id, item) :: entries.filter (·.1 != id)

def setOwner (owners : Id → Option Id) (seat : Id) (owner : Option Id) : Id → Option Id :=
  fun key => if key == seat then owner else owners key

def clearOwner (owners : Id → Option Id) (id : Id) : Id → Option Id :=
  fun key => if owners key == some id then none else owners key

def Data.putApp (d : Data) (id : Id) (a : App) : Data :=
  {d with apps := replace d.apps id a}

def Data.putMethod (d : Data) (id : Id) (m : Method) : Data :=
  {d with methods := replace d.methods id m}

def popupVisible (w : World Data) (id : Id) : Bool := Id.run do
  let some p := w.data.popups.lookup id | return false
  return (w.data.methods.lookup p.method).any (fun m => m.available && m.active)

def closePopup (w : World Data) (id : Id) (p : Popup) : World Data :=
  let w := (w.setRoleObject p.surface none).kill id
  w.withData {w.data with popups := w.data.popups.filter (·.1 != id)}

def closeGrab (w : World Data) (id : Id) : World Data :=
  let w := w.kill id
  w.withData {w.data with grabs := w.data.grabs.filter (·.1 != id)}

def closeMethod (w : World Data) (id : Id) : World Data :=
  let w := w.data.popups.foldl (fun acc (child, p) =>
    if p.method == id then closePopup acc child p else acc) w
  let w := w.data.grabs.foldl (fun acc (child, g) =>
    if g.method == id then closeGrab acc child else acc) w
  (w.kill id).withData {w.data with
    methods := w.data.methods.filter (·.1 != id)
    provider := clearOwner w.data.provider id}

inductive Op where
  | getApp (id seat version : Nat)
  | getMethod (id seat : Nat)
  | appEnable (enable : Bool)
  | appSurrounding (value : TextRange)
  | appCause (cause : Nat)
  | appContent (hint purpose : Nat)
  | appRectangle (value : Rectangle)
  | appActions (actions : List Nat)
  | appPanelHint
  | appCommit
  | methodInsert (text : String)
  | methodPreedit (preedit : TextRange)
  | methodDelete (before after : Nat)
  | methodCommit (serial : Nat)
  | getPopup (id surface : Id)
  | getGrab (id : Id)
  deriving Repr

def validIndex (text : String) (offset : Int) : Bool :=
  offset >= 0 && (let bytes := text.toUTF8
                  offset.toNat == bytes.size ||
                    (bytes[offset.toNat]?).any (fun byte => byte < 0x80 || byte >= 0xc0))

def validRange (r : TextRange) : Bool :=
  r.text.utf8ByteSize <= 4000 && validIndex r.text r.cursor && validIndex r.text r.anchor

def validPreedit (r : TextRange) : Bool :=
  r.text.utf8ByteSize <= 4000 &&
    ((r.cursor == -1 && r.anchor == -1) ||
      (validIndex r.text r.cursor && validIndex r.text r.anchor))

def App.resetFocus (a : App) (focus : Option Id) : App :=
  {a with
    focus, pending := {}, current := {}, pendingEnable := none,
    committedRectangle := none, incoming := {}, applied := {}}

def App.commit (a : App) : App :=
  let count := (a.commits + 1) % 4294967296
  if a.focus.isNone then {a with commits := count}
  else
    let rectangle := if a.version >= 2 && a.pendingEnable.isNone then
      a.current.rectangle else if a.version >= 2 then none else a.pending.rectangle
    let committedRectangle := if a.version >= 2 then a.pending.rectangle else none
    {a with
      commits := count, current := {a.pending with rectangle}, pendingEnable := none,
      pending := {a.pending with
        cause := 0,
        rectangle := if a.version >= 2 then none else a.pending.rectangle},
      committedRectangle := committedRectangle.or
        (if a.pendingEnable.isNone then a.committedRectangle else none)}

def App.surfaceCommit (a : App) (surface : Id) : App :=
  if a.version >= 2 && a.focus == some surface then
    {a with
      current := {a.current with rectangle := a.committedRectangle.or a.current.rectangle},
      committedRectangle := none}
  else a

def Method.activate (m : Method) : Method :=
  {m with pendingActive := some true, pendingText := {}, pendingEdits := {}, currentEdits := {}}

def Method.finishEvents (m : Method) : Method :=
  {m with
    active := m.pendingActive.getD m.active, pendingActive := none,
    done := (m.done + 1) % 4294967296, currentText := m.pendingText,
    pendingText := {m.pendingText with cause := 0, surrounding := none}}

def Method.commit (m : Method) (serial : Nat) : Method :=
  if serial == m.done then
    {m with
      currentEdits := m.pendingEdits,
      pendingEdits := {m.pendingEdits with insert := none, delete := none}}
  else m

private def argument (i : Nat) (value : α) [ToJson α] : Nat × Json := (i, toJson value)

private def one (id : Id) (interface name : String) : Event :=
  {messages := [⟨id, interface, name, []⟩]}

private def methodBatch (d : Data) (id : Id) (app : App) (oldOwner : Option Id) : List Event := Id.run do
  let some target := d.provider app.seat | return []
  if app.focus.isNone then return []
  let event := fun name args => MessagePattern.mk target inputMethod name args
  let owner := d.enabled app.seat
  if oldOwner == some id && owner.isNone then
    return [{messages := [event "deactivate" [], event "done" []]}]
  if owner != some id then return []
  let start := if oldOwner != some id then [event "activate" []] else []
  return if start.isEmpty then [] else [{messages := start ++ [event "done" []]}]

private def textBatch (d : Data) (m : Method) : List Event := Id.run do
  if !m.active then return []
  let some target := d.enabled m.seat | return []
  let some a := d.apps.lookup target | return []
  let event := fun name args => MessagePattern.mk target textInput name args
  let edits := m.pendingEdits
  let deletion := edits.delete.toList.filter (· != (0, 0)) |>.map fun (b, f) =>
    event "delete_surrounding_text" [argument 0 b, argument 1 f]
  let insertion := edits.insert.toList.filter (!·.isEmpty) |>.map fun t =>
    event "commit_string" [argument 0 t]
  let preedit := edits.preedit.toList.filter (!·.text.isEmpty) |>.map fun p =>
    event "preedit_string" [argument 0 p.text, argument 1 p.cursor, argument 2 p.anchor]
  -- The order prescribed for applying the batch is a client operation, not
  -- an event transmission order. Each edit only has to precede done.
  let done := event "done" [argument 0 a.commits]
  let edits := deletion ++ insertion ++ preedit
  match edits with
  | [] => return []
  | first :: rest => return {messages := [first, done]} :: rest.map (fun edit => {messages := [edit]})

private def appDecision (w : World Data) (id : Id) (a : App) (op : Op) : Decision Data :=
  let d := w.data
  let put := fun b => Decision.accept (w.withData (d.putApp id b))
  let pending := fun p => put {a with pending := p}
  let owns := d.enabled a.seat
  let versionOK := a.version >= 2
  match op with
  | .appCommit =>
    -- “The compositor must count the number of commit requests coming from each ... object”
    -- “A commit request atomically applies all pending state, replacing the current state.”
    let after := a.commit
    let enabled := if a.focus.isNone then d.enabled else match a.pendingEnable with
      | some true =>
        if owns.all (· == id) then setOwner d.enabled a.seat (some id) else d.enabled
      | some false => clearOwner d.enabled id
      | none => d.enabled
    let afterData := {(d.putApp id after) with enabled}
    .accept (w.withData afterData) (methodBatch afterData id after owns)
  | .appEnable enabled =>
    -- “must ignore requests ... until next enter event”; “Requests to enable a
    -- text input when another text input is enabled on the same seat must be ignored”
    -- “This request resets all state associated with previous enable, disable ...”
    if a.focus.isNone || (enabled && owns.any (· != id)) then .accept w
    else put {a with pending := {}, pendingEnable := some enabled}
  | .appSurrounding r =>
    -- “Text is UTF-8 encoded”; “text can not be longer than 4000 bytes”;
    -- “Indices must not point to middle bytes inside a code point”
    if a.focus.isNone then .accept w
    else if !validRange r then .gap {name := "textInput.invalidText"}
    else pending {a.pending with surrounding := some r}
  | .appCause cause =>
    -- “The value set with this request is double-buffered. It must be applied
    -- and reset to initial at the next ... commit request.”
    if a.focus.isNone then .accept w else pending {a.pending with cause}
  | .appContent hint purpose =>
    -- “Values set with this request are double-buffered. They will get applied
    -- on the next zwp_text_input_v3.commit request.”
    if a.focus.isNone then .accept w else pending {a.pending with content := some (hint, purpose)}
  | .appRectangle rect =>
    -- “As of version 2 ... stores them in a separate ‘committed’ area.”
    -- “The committed values, if still valid, get applied on the next wl_surface.commit”.
    if a.focus.isNone then .accept w else pending {a.pending with rectangle := some rect}
  | .appActions actions =>
    -- “If the ... array contains the none action, or contains the same action
    -- multiple times, the compositor must raise the invalid_action protocol error.”
    if !versionOK then badMethod
    else if a.focus.isNone then .accept w
    else if actions.contains 0 || actions.any (fun n => (actions.filter (· == n)).length > 1)
    then err id textInput Wire.zwp_text_input_v3.Enum_error.invalid_action.value
    else pending {a.pending with actions}
  | .appPanelHint =>
    -- “This request only hints the desired interaction pattern ... its effect may be ignored”.
    if versionOK then .accept w else badMethod
  | _ => badMethod

private def methodDecision (s : State Data) (id : Id) (m : Method) (op : Op) : Decision Data :=
  let w := s.world
  let d := w.data
  let edits := fun pendingEdits => Decision.accept (w.withData (d.putMethod id {m with pendingEdits}))
  -- “Any further requests and events except for the destroy request must be ignored.”
  if !m.available then .accept w
  else match op with
  | .methodInsert text =>
    -- “text can not be longer than 4000 bytes”; “The initial value of text is an empty string.”
    if text.utf8ByteSize > 4000 then .gap {name := "textInput.invalidText"}
    else edits {m.pendingEdits with insert := some text}
  | .methodPreedit p =>
    -- “cursor_begin and cursor_end are counted in bytes”; “hidden ... when both are equal to -1.”
    if !validPreedit p then .gap {name := "textInput.invalidText"}
    else edits {m.pendingEdits with preedit := some p}
  | .methodDelete before after =>
    -- “before_length and after_length are the number of bytes ... to delete.”
    -- “They must be applied and reset to initial on the next ... commit request.”
    edits {m.pendingEdits with delete := some (before, after)}
  | .methodCommit serial =>
    -- “When ... a serial different than the number of past done events, it must
    -- proceed as normal, except it should not change the current state”.
    if m.active && serial != m.done then .gap {name := "textInput.staleMethodCommit"}
    else .accept (w.withData (d.putMethod id (m.commit serial))) (textBatch d m)
  | .getPopup child surface =>
    -- “The surface gets assigned the ‘input_popup’ role. If the surface already
    -- has an assigned role, the compositor must issue a protocol error.”
    if (w.surface surface).isNone || !w.fresh child then badObject
    else if (s.roles surface).isSome then err id inputMethod Wire.zwp_input_method_v2.Enum_error.role.value
    else
      let next := (w.put child (.foreign popup)).setRoleObject surface (some child)
      .accept (next.withData {d with popups := replace d.popups child ⟨id, surface, none⟩})
        [] (some (surface, popup))
  | .getGrab child =>
    -- “Allow an input method to receive hardware keyboard input”; “exclusive grab”;
    -- “This event is sent as soon as the ... grab ... object has been created”.
    if !w.fresh child then badObject
    else if d.grabs.any (fun (_, g) => g.method == id) then
      .gap {name := "textInput.duplicateKeyboardGrab"}
    else
      let w := w.put child (.foreign keyboardGrab)
      .accept (w.withData {d with grabs := replace d.grabs child ⟨id, false⟩})
        [one child keyboardGrab "repeat_info"]
  | _ => badMethod

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  let d := w.data
  let iface := obj.iface
  let accepted := fun next : World Data => some (Decision.accept next)
  match action with
  | .core .destroy =>
    if iface == inputMethod then
      -- “Destroys the ... object and any associated child objects.”
      return accepted (closeMethod w id)
    if iface == popup then
      -- Popup “destroy” is a destructor; the core retains the permanent role.
      return (d.popups.lookup id).map (closePopup w id ·) |>.map (Decision.accept ·)
    if iface == keyboardGrab then
      -- “Releasing the resulting ... object releases the grab.”
      return accepted (closeGrab w id)
    if iface == textInput then
      -- “Also disables all surfaces enabled through this ... object.”
      return accepted ((w.kill id).withData {d with
        apps := d.apps.filter (·.1 != id), enabled := clearOwner d.enabled id})
    -- The two manager destructor rules preserve children. Core retires the only receiver.
    return none
  | .protocol (.getApp child seat version) =>
    if iface != textManager then return some badMethod
    -- “Creates a new text-input object for a given seat.”
    let some key := w.seatKey seat | return some badObject
    if !w.fresh child then return some badObject
    return accepted ((w.put child (.foreign textInput)).withData
      (d.putApp child {seat := key, version}))
  | .protocol (.getMethod child seat) =>
    if iface != methodManager then return some badMethod
    -- “Request a new input ... object associated with a given seat.”
    -- “must issue this event as the only event ... if there was another input_method object”.
    let some key := w.seatKey seat | return some badObject
    if !w.fresh child then return some badObject
    let available := (d.provider key).isNone
    let d := d.putMethod child {seat := key, available}
    let d := if available then {d with provider := setOwner d.provider key (some child)} else d
    return some (.accept ((w.put child (.foreign inputMethod)).withData d)
      (if available then [] else [one child inputMethod "unavailable"]))
  | .protocol op =>
    if iface == textInput then return some ((d.apps.lookup id).elim badObject (appDecision w id · op))
    if iface == inputMethod then
      return some ((d.methods.lookup id).elim badObject (methodDecision s id · op))
    return none
  | _ => return none

end Wayland.TextInput
