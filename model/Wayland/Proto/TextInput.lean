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
  action : Option (Nat × Serial) := none
  deriving Repr, Inhabited

structure App where
  seat : Id
  version : Nat
  focus : Option Id := none
  language : String := ""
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
  unavailableObserved : Bool := false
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
  | appPanelHint (showPanelHint : Bool)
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
  let count := a.commits + 1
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
  {m with pendingActive := some true, pendingText := {}}

def Method.finishEvents (m : Method) : Method :=
  {m with
    active := m.pendingActive.getD m.active, pendingActive := none,
    done := (m.done + 1) % 4294967296, currentText := m.pendingText,
    pendingText := {m.pendingText with cause := 0, surrounding := none},
    pendingEdits := if m.pendingActive == some true then {} else m.pendingEdits,
    currentEdits := if m.pendingActive == some true then {} else m.currentEdits}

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
  let done := event "done" [argument 0 (a.commits % 4294967296)]
  let edits := deletion ++ insertion ++ preedit
  match edits with
  | [] => return []
  | first :: rest => return {messages := [first, done]} :: rest.map (fun edit => {messages := [edit]})

private def appXml (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/text-input/text-input-unstable-v3.xml", iface, element, quote⟩

private def methodXml (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/input-method-unstable-v2.xml", iface, element, quote⟩

structure AppRequest where
  world : World Data
  object : Id
  app : App

def AppRequest.put (c : AppRequest) (app : App) : Decision Data :=
  .accept (c.world.withData (c.world.data.putApp c.object app))

def AppRequest.pending (c : AppRequest) (pending : TextState) : Decision Data :=
  c.put {c.app with pending}

def appWithoutFocus : Clause AppRequest (Decision Data) where
  id := "zwp_text_input_v3.leave.ignore_requests"
  xml := appXml textInput "event/leave"
    "After leave event, compositor must ignore requests from any text input instances until next enter event."
  phase := .state
  guard := Guard.ofBool (fun c => c.app.focus.isNone)
  effect c := .accept c.world

def competingEnable : Clause AppRequest (Decision Data) where
  id := "zwp_text_input_v3.enable.already_enabled"
  xml := appXml textInput "request/enable"
    "Requests to enable a text input when another text input is enabled on the same seat must be ignored by compositor."
  phase := .state
  guard := Guard.ofBool (fun c => (c.world.data.enabled c.app.seat).any (· != c.object))
  effect c := .accept c.world

def appCommitState : Clause AppRequest (Decision Data) where
  id := "zwp_text_input_v3.commit.apply_state"
  xml := appXml textInput "request/commit"
    "A commit request atomically applies all pending state, replacing the current state."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect c := Id.run do
    let a := c.app
    let d := c.world.data
    let owns := d.enabled a.seat
    let enabled := if a.focus.isNone then d.enabled else match a.pendingEnable with
      | some true =>
        if owns.all (· == c.object) then setOwner d.enabled a.seat (some c.object) else d.enabled
      | some false => clearOwner d.enabled c.object
      | none => d.enabled
    let after := a.commit
    let afterData := {(d.putApp c.object after) with enabled}
    return .accept (c.world.withData afterData) (methodBatch afterData c.object after owns)

private def enableApp : Clause AppRequest (Decision Data) where
  id := "zwp_text_input_v3.enable.pending"
  xml := appXml textInput "request/enable"
    "State set with this request is double-buffered. It will get applied on the next zwp_text_input_v3.commit request"
  phase := .effect
  guard := Guard.ofBool (fun c => !appWithoutFocus.test c && !competingEnable.test c)
  effect c := c.put {c.app with pending := {}, pendingEnable := some true}

private def disableApp : Clause AppRequest (Decision Data) where
  id := "zwp_text_input_v3.disable.pending"
  xml := appXml textInput "request/disable"
    "State set with this request is double-buffered. It will get applied on the next zwp_text_input_v3.commit request."
  phase := .effect
  guard := Guard.ofBool (fun c => !appWithoutFocus.test c)
  effect c := c.put {c.app with pending := {}, pendingEnable := some false}

def invalidSurrounding : Clause (AppRequest × TextRange) (Decision Data) where
  id := "zwp_text_input_v3.set_surrounding_text.invalid_range"
  xml := appXml textInput "description"
    "Indices must not point to middle bytes inside a code point: they must either point to the first byte of a code point or to the end of the buffer."
  phase := .arguments
  guard := Guard.ofBool (fun (_, r) => !validRange r)
  effect _ := .gap {name := "textInput.invalidText"}

private def setSurrounding : Clause (AppRequest × TextRange) (Decision Data) where
  id := "zwp_text_input_v3.set_surrounding_text.pending"
  xml := appXml textInput "request/set_surrounding_text"
    "Values set with this request are double-buffered."
  phase := .effect
  guard := Guard.ofBool (fun (c, r) => !appWithoutFocus.test c && validRange r)
  effect := fun (c, r) => c.pending {c.app.pending with surrounding := some r}

private def setCause : Clause (AppRequest × Nat) (Decision Data) where
  id := "zwp_text_input_v3.set_text_change_cause.pending"
  xml := appXml textInput "request/set_text_change_cause"
    "The value set with this request is double-buffered."
  phase := .effect
  guard := Guard.ofBool (fun (c, _) => !appWithoutFocus.test c)
  effect := fun (c, cause) => c.pending {c.app.pending with cause}

private def setContent : Clause (AppRequest × Nat × Nat) (Decision Data) where
  id := "zwp_text_input_v3.set_content_type.pending"
  xml := appXml textInput "request/set_content_type"
    "Values set with this request are double-buffered."
  phase := .effect
  guard := Guard.ofBool (fun (c, _) => !appWithoutFocus.test c)
  effect := fun (c, hint, purpose) => c.pending {c.app.pending with content := some (hint, purpose)}

private def setRectangle : Clause (AppRequest × Rectangle) (Decision Data) where
  id := "zwp_text_input_v3.set_cursor_rectangle.pending"
  xml := appXml textInput "request/set_cursor_rectangle"
    "Values set with this request are double-buffered."
  phase := .effect
  guard := Guard.ofBool (fun (c, _) => !appWithoutFocus.test c)
  effect := fun (c, rectangle) => c.pending {c.app.pending with rectangle := some rectangle}

def invalidActions : Clause (AppRequest × List Nat) (Decision Data) where
  id := "zwp_text_input_v3.set_available_actions.invalid_action"
  xml := appXml textInput "request/set_available_actions"
    "If the available_actions array contains the none action, or contains the same action multiple times, the compositor must raise the invalid_action protocol error."
  phase := .state
  guard := Guard.ofBool (fun (c, actions) =>
    c.app.version >= 2 &&
      (actions.contains 0 || actions.any (fun n => (actions.filter (· == n)).length > 1)))
  effect := fun (c, _) => err c.object textInput Wire.zwp_text_input_v3.Enum_error.invalid_action.value

private def setActions : Clause (AppRequest × List Nat) (Decision Data) where
  id := "zwp_text_input_v3.set_available_actions.pending"
  xml := appXml textInput "request/set_available_actions"
    "Values set with this request are double-buffered."
  phase := .effect
  guard := Guard.ofBool (fun c =>
    c.1.app.version >= 2 && !appWithoutFocus.test c.1 && !invalidActions.test c)
  effect := fun (c, actions) => c.pending {c.app.pending with actions}

private def showPanel : Clause AppRequest (Decision Data) where
  id := "zwp_text_input_v3.show_input_panel.hint"
  xml := appXml textInput "request/show_input_panel"
    "This request only hints the desired interaction pattern from the client side, and its effect may be ignored by compositors given other environmental factors."
  phase := .effect
  guard := Guard.ofBool (fun c => c.app.version >= 2)
  effect c := .accept c.world

private def hidePanel : Clause AppRequest (Decision Data) where
  id := "zwp_text_input_v3.hide_input_panel.hint"
  xml := appXml textInput "request/hide_input_panel"
    "This request only hints the desired interaction pattern from the client side, and its effect may be ignored by compositors given other environmental factors."
  phase := .effect
  guard := Guard.ofBool (fun c => c.app.version >= 2)
  effect c := .accept c.world

def appDecision (c : AppRequest) (op : Op) : Decision Data :=
  let unfocused := appWithoutFocus.test c
  let ignore := Decision.ofClause appWithoutFocus c
  match op with
  | .appCommit => Decision.ofClause appCommitState c
  | .appEnable true =>
    if unfocused then
      if competingEnable.test c then ignore.withClauses [competingEnable.id] else ignore
    else if competingEnable.test c then Decision.ofClause competingEnable c
    else Decision.ofClause enableApp c
  | .appEnable false =>
    if unfocused then ignore else Decision.ofClause disableApp c
  | .appSurrounding r =>
    if unfocused then ignore
    else if invalidSurrounding.test (c, r) then Decision.ofClause invalidSurrounding (c, r)
    else Decision.ofClause setSurrounding (c, r)
  | .appCause cause =>
    if unfocused then ignore else Decision.ofClause setCause (c, cause)
  | .appContent hint purpose =>
    if unfocused then ignore else Decision.ofClause setContent (c, hint, purpose)
  | .appRectangle rectangle =>
    if unfocused then ignore else Decision.ofClause setRectangle (c, rectangle)
  | .appActions actions =>
    if c.app.version < 2 then badMethod
    else
      let invalid := invalidActions.test (c, actions)
      if unfocused && invalid then
        .gap {name := "textInput.actionWhileUnfocused"} [appWithoutFocus.id, invalidActions.id]
      else if unfocused then ignore
      else if invalid then Decision.ofClause invalidActions (c, actions)
      else Decision.ofClause setActions (c, actions)
  | .appPanelHint showPanelHint =>
    if c.app.version < 2 then badMethod
    else if unfocused then ignore
    else Decision.ofClause (if showPanelHint then showPanel else hidePanel) c
  | _ => badMethod

structure MethodRequest where
  state : State Data
  object : Id
  method : Method

def MethodRequest.edits (c : MethodRequest) (pendingEdits : Edits) : Decision Data :=
  let w := c.state.world
  .accept (w.withData (w.data.putMethod c.object {c.method with pendingEdits}))

def unavailableRequest : Clause MethodRequest (Decision Data) where
  id := "zwp_input_method_v2.unavailable.ignore_requests"
  xml := methodXml inputMethod "event/unavailable"
    "Any further requests and events except for the destroy request must be ignored."
  phase := .receiver
  guard := Guard.ofBool (fun c => !c.method.available)
  effect c := .accept c.state.world

private def longInsert : Clause (MethodRequest × String) (Decision Data) where
  id := "zwp_input_method_v2.commit_string.invalid_length"
  xml := methodXml inputMethod "request/commit_string" "text can not be longer than 4000 bytes."
  phase := .arguments
  guard := Guard.ofDecidable (fun c => c.2.utf8ByteSize > 4000)
  effect _ := .gap {name := "textInput.invalidText"}

private def insertText : Clause (MethodRequest × String) (Decision Data) where
  id := "zwp_input_method_v2.commit_string.pending"
  xml := methodXml inputMethod "request/commit_string" "Values set with this event are double-buffered."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.2.utf8ByteSize <= 4000)
  effect := fun (c, text) => c.edits {c.method.pendingEdits with insert := some text}

private def invalidPreedit : Clause (MethodRequest × TextRange) (Decision Data) where
  id := "zwp_input_method_v2.set_preedit_string.invalid_range"
  xml := methodXml inputMethod "request/set_preedit_string"
    "The arguments cursor_begin and cursor_end are counted in bytes relative to the beginning of the submitted string buffer. Cursor should be hidden by the text input when both are equal to -1."
  phase := .arguments
  guard := Guard.ofBool (fun c => !validPreedit c.2)
  effect _ := .gap {name := "textInput.invalidText"}

private def setPreedit : Clause (MethodRequest × TextRange) (Decision Data) where
  id := "zwp_input_method_v2.set_preedit_string.pending"
  xml := methodXml inputMethod "request/set_preedit_string"
    "Values set with this event are double-buffered."
  phase := .effect
  guard := Guard.ofBool (fun c => validPreedit c.2)
  effect := fun (c, preedit) => c.edits {c.method.pendingEdits with preedit := some preedit}

private def deleteText : Clause (MethodRequest × Nat × Nat) (Decision Data) where
  id := "zwp_input_method_v2.delete_surrounding_text.pending"
  xml := methodXml inputMethod "request/delete_surrounding_text"
    "Values set with this event are double-buffered."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (c, before, after) => c.edits {c.method.pendingEdits with delete := some (before, after)}

def staleCommit : Clause (MethodRequest × Serial) (Decision Data) where
  id := "zwp_input_method_v2.commit.stale_serial"
  xml := methodXml inputMethod "request/commit"
    "When the compositor receives a commit request with a serial different than the number of past done events, it must proceed as normal, except it should not change the current state of the zwp_input_method_v2 object."
  phase := .state
  guard := Guard.ofBool (fun (c, serial) => c.method.active && serial != c.method.done)
  effect _ := .gap {name := "textInput.staleMethodCommit"}

private def commitEdits : Clause (MethodRequest × Serial) (Decision Data) where
  id := "zwp_input_method_v2.commit.apply_state"
  xml := methodXml inputMethod "request/commit"
    "This request replaces the current state with the pending state."
  phase := .effect
  guard := Guard.ofBool (fun c => !staleCommit.test c)
  effect := fun (c, serial) =>
    let w := c.state.world
    let m := c.method
    .accept (w.withData (w.data.putMethod c.object (m.commit serial))) (textBatch w.data m)

private def popupRoleError : Clause (MethodRequest × Id) (Decision Data) where
  id := "zwp_input_method_v2.get_input_popup_surface.role"
  xml := methodXml inputMethod "request/get_input_popup_surface"
    "If the surface already has an assigned role, the compositor must issue a protocol error."
  phase := .state
  guard := Guard.ofBool (fun (c, surface) => (c.state.roles surface).isSome)
  effect := fun (c, _) => err c.object inputMethod Wire.zwp_input_method_v2.Enum_error.role.value

private def createPopup : Clause (MethodRequest × Id × Id) (Decision Data) where
  id := "zwp_input_method_v2.get_input_popup_surface.assign_role"
  xml := methodXml inputMethod "request/get_input_popup_surface"
    "The surface gets assigned the \"input_popup\" role."
  phase := .effect
  guard := Guard.ofBool (fun (c, _, surface) => !popupRoleError.test (c, surface))
  effect := fun (c, child, surface) =>
    let w := c.state.world
    let next := (w.put child (.foreign popup)).setRoleObject surface (some child)
    .accept (next.withData {w.data with popups := replace w.data.popups child ⟨c.object, surface, none⟩})
      [] (some (surface, popup))

private def competingGrab : Clause MethodRequest (Decision Data) where
  id := "zwp_input_method_v2.grab_keyboard.existing_grab"
  xml := methodXml inputMethod "request/grab_keyboard"
    "Releasing the resulting wl_keyboard object releases the grab."
  phase := .state
  guard := Guard.ofBool (fun c => c.state.world.data.grabs.any (fun (_, g) => g.method == c.object))
  effect _ := .gap {name := "textInput.duplicateKeyboardGrab"}

private def createGrab : Clause (MethodRequest × Id) (Decision Data) where
  id := "zwp_input_method_v2.grab_keyboard.construct"
  xml := methodXml keyboardGrab "event/repeat_info"
    "This event is sent as soon as the zwp_input_method_keyboard_grab_v2 object has been created, and is guaranteed to be received by the client before any key press event."
  phase := .effect
  guard := Guard.ofBool (fun (c, _) => !competingGrab.test c)
  effect := fun (c, child) =>
    let w := c.state.world.put child (.foreign keyboardGrab)
    .accept (w.withData {w.data with grabs := replace w.data.grabs child ⟨c.object, false⟩})
      [one child keyboardGrab "repeat_info"]

def methodDecision (c : MethodRequest) (op : Op) : Decision Data :=
  let w := c.state.world
  if unavailableRequest.test c then Decision.ofClause unavailableRequest c
  else match op with
  | .methodInsert text =>
    if longInsert.test (c, text) then Decision.ofClause longInsert (c, text)
    else Decision.ofClause insertText (c, text)
  | .methodPreedit preedit =>
    if invalidPreedit.test (c, preedit) then Decision.ofClause invalidPreedit (c, preedit)
    else Decision.ofClause setPreedit (c, preedit)
  | .methodDelete before after => Decision.ofClause deleteText (c, before, after)
  | .methodCommit serial =>
    if staleCommit.test (c, serial) then Decision.ofClause staleCommit (c, serial)
    else Decision.ofClause commitEdits (c, serial)
  | .getPopup child surface =>
    if (w.surface surface).isNone || !w.fresh child then badObject
    else if popupRoleError.test (c, surface) then Decision.ofClause popupRoleError (c, surface)
    else Decision.ofClause createPopup (c, child, surface)
  | .getGrab child =>
    if !w.fresh child then badObject
    else if competingGrab.test c then Decision.ofClause competingGrab c
    else Decision.ofClause createGrab (c, child)
  | _ => badMethod

private def destroyMethod : Clause (World Data × Id) (Decision Data) where
  id := "zwp_input_method_v2.destroy.retire_children"
  xml := methodXml inputMethod "request/destroy"
    "Destroys the zwp_text_input_v2 object and any associated child objects, i.e. zwp_input_popup_surface_v2 and zwp_input_method_keyboard_grab_v2."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (w, id) => .accept (closeMethod w id)

private def destroyApp : Clause (World Data × Id) (Decision Data) where
  id := "zwp_text_input_v3.destroy.clear_enabled"
  xml := appXml textInput "request/destroy"
    "Also disables all surfaces enabled through this wp_text_input object."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (w, id) => .accept ((w.kill id).withData {w.data with
    apps := w.data.apps.filter (·.1 != id), enabled := clearOwner w.data.enabled id})

private def destroyPopup : Clause (World Data × Id × Popup) (Decision Data) where
  id := "zwp_input_popup_surface_v2.destroy.retire_role_object"
  xml := methodXml popup "description"
    "The client must not destroy the underlying wl_surface while the zwp_input_popup_surface_v2 object exists."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (w, id, p) => .accept (closePopup w id p)

private def releaseGrab : Clause (World Data × Id) (Decision Data) where
  id := "zwp_input_method_keyboard_grab_v2.release.remove_grab"
  xml := methodXml inputMethod "request/grab_keyboard"
    "Releasing the resulting wl_keyboard object releases the grab."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (w, id) => .accept (closeGrab w id)

private def destroyTextManager : Clause (World Data × Id) (Decision Data) where
  id := "zwp_text_input_manager_v3.destroy.retire_manager"
  xml := appXml textManager "request/destroy" "Destroy the wp_text_input_manager object."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (w, id) => .accept (w.kill id)

private def destroyMethodManager : Clause (World Data × Id) (Decision Data) where
  id := "zwp_input_method_manager_v2.destroy.keep_children"
  xml := methodXml methodManager "request/destroy"
    "The zwp_input_method_v2 objects originating from it remain valid."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (w, id) => .accept (w.kill id)

private def createApp : Clause (World Data × Id × Id × Nat) (Decision Data) where
  id := "zwp_text_input_manager_v3.get_text_input.construct"
  xml := appXml textManager "request/get_text_input" "Creates a new text-input object for a given seat."
  phase := .effect
  guard := Guard.ofBool (fun _ => true)
  effect := fun (w, child, seat, version) => .accept ((w.put child (.foreign textInput)).withData
    (w.data.putApp child {seat, version}))

private def createMethod : Clause (World Data × Id × Id) (Decision Data) where
  id := "zwp_input_method_manager_v2.get_input_method.associate"
  xml := methodXml methodManager "description"
    "No more than one input method must be associated with any seat at any given time."
  phase := .effect
  guard := Guard.ofBool (fun (w, _, key) => (w.data.provider key).isNone)
  effect := fun (w, child, seat) =>
    let d := w.data.putMethod child {seat}
    .accept ((w.put child (.foreign inputMethod)).withData
      {d with provider := setOwner d.provider seat (some child)})

private def rejectAssociation : Clause (World Data × Id × Id) (Decision Data) where
  id := "zwp_input_method_manager_v2.get_input_method.unavailable"
  xml := methodXml inputMethod "event/unavailable"
    "The compositor must issue this event as the only event on the object if there was another input_method object associated with the same seat at the time of its creation."
  phase := .state
  guard := Guard.ofBool (fun (w, _, key) => (w.data.provider key).isSome)
  effect := fun (w, child, seat) => .accept ((w.put child (.foreign inputMethod)).withData
    (w.data.putMethod child {seat, available := false})) [one child inputMethod "unavailable"]

def rules : Rules Data Op := fun s id obj action => Id.run do
  let w := s.world
  let d := w.data
  let iface := obj.iface
  match action with
  | .core .destroy =>
    if iface == inputMethod then return some (Decision.ofClause destroyMethod (w, id))
    if iface == popup then
      return (d.popups.lookup id).map (fun p => Decision.ofClause destroyPopup (w, id, p))
    if iface == keyboardGrab then return some (Decision.ofClause releaseGrab (w, id))
    if iface == textInput then return some (Decision.ofClause destroyApp (w, id))
    if iface == textManager then return some (Decision.ofClause destroyTextManager (w, id))
    if iface == methodManager then return some (Decision.ofClause destroyMethodManager (w, id))
    return none
  | .protocol (.getApp child seat version) =>
    if iface != textManager then return some badMethod
    let some key := w.seatKey seat | return some badObject
    if !w.fresh child then return some badObject
    return some (Decision.ofClause createApp (w, child, key, version))
  | .protocol (.getMethod child seat) =>
    if iface != methodManager then return some badMethod
    let some key := w.seatKey seat | return some badObject
    if !w.fresh child then return some badObject
    let context := (w, child, key)
    return some (Decision.ofClause
      (if rejectAssociation.test context then rejectAssociation else createMethod) context)
  | .protocol op =>
    if iface == textInput then return some ((d.apps.lookup id).elim badObject (fun app =>
      appDecision ⟨w, id, app⟩ op))
    if iface == inputMethod then return some ((d.methods.lookup id).elim badObject (fun method =>
      methodDecision ⟨s, id, method⟩ op))
    return none
  | _ => return none

end Wayland.TextInput
