import Wayland.Core
import Wayland.Wire.ForeignToplevel

namespace Wayland.ForeignToplevel

inductive Family where
  | wlr | ext
  deriving Repr, BEq, DecidableEq

def Family.manager : Family → String
  | .wlr => "zwlr_foreign_toplevel_manager_v1"
  | .ext => "ext_foreign_toplevel_list_v1"

def Family.handle : Family → String
  | .wlr => "zwlr_foreign_toplevel_handle_v1"
  | .ext => "ext_foreign_toplevel_handle_v1"

def Family.path : Family → String
  | .wlr => "wlroots/wlr-foreign-toplevel-management-unstable-v1.xml"
  | .ext => "wayland-protocols/staging/ext-foreign-toplevel-list/ext-foreign-toplevel-list-v1.xml"

def interfaces : List String :=
  [Family.wlr.manager, Family.wlr.handle, Family.ext.manager, Family.ext.handle]

def managerFamily (iface : String) : Option Family :=
  [Family.wlr, Family.ext].find? (·.manager == iface)

def handleFamily (iface : String) : Option Family :=
  [Family.wlr, Family.ext].find? (·.handle == iface)

def Family.xml (f : Family) (handle : Bool) (element quote : String) : XmlAnchor :=
  ⟨f.path, if handle then f.handle else f.manager, element, quote⟩

inductive ManagerPhase where
  | active | stopping | finished
  deriving Repr, BEq, DecidableEq

structure Manager where
  family : Family
  version : Nat
  phase : ManagerPhase := .active
  announced : Bool := false

structure Properties where
  identifier : Option String := none
  title : Option String := none
  appId : Option String := none
  stateBytes : Option Nat := none
  outputs : List Id := []
  parent : Option Id := none
  deriving Repr, DecidableEq

structure Rectangle where
  surface : Id
  x : Int
  y : Int
  width : Int
  height : Int
  deriving Repr, DecidableEq

structure Handle where
  family : Family
  manager : Id
  version : Nat
  closed : Bool := false
  pending : Properties := {}
  published : Option Properties := none
  entered : List Id := []
  rectangle : Option Rectangle := none

structure Data where
  managers : Id → Option Manager := fun _ => none
  handles : Id → Option Handle := fun _ => none

abbrev TWorld := World Data
abbrev TState := State Data
abbrev TDecision := Decision Data

def store (entries : Id → Option α) (id : Id) (value : Option α) : Id → Option α :=
  fun key => if key = id then value else entries key

def putManager (w : TWorld) (id : Id) (value : Option Manager) : TWorld :=
  w.withData {w.data with managers := store w.data.managers id value}

def putHandle (w : TWorld) (id : Id) (value : Option Handle) : TWorld :=
  w.withData {w.data with handles := store w.data.handles id value}

def liveAs (w : TWorld) (id : Id) (iface : String) : Bool :=
  w.liveRecipient ⟨id, iface, "", []⟩

inductive Control where
  | maximize | unmaximize | minimize | unminimize
  | activate (seat : Id) | close
  | fullscreen (output : Option Id) | unfullscreen
  deriving Repr

def Control.supported (control : Control) (version : Nat) : Bool :=
  match control with
  | .fullscreen _ | .unfullscreen => version ≥ 2
  | _ => true

def Control.liveArgument (w : TWorld) : Control → Bool
  | .activate seat => (w.seatKey seat).isSome
  | .fullscreen output => output.all (liveAs w · "wl_output")
  | _ => true

inductive Op where
  | stop
  | control (control : Control)
  | rectangle (rectangle : Rectangle)
  deriving Repr

structure ManagerContext where
  world : TWorld
  id : Id
  manager : Manager

structure HandleContext where
  world : TWorld
  id : Id
  handle : Handle

def bindManager : Clause (TWorld × Id × Family × Nat) TDecision where
  id := "foreign_toplevel.manager.bind"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "request/bind",
    "Binds a new, client-created object to the server using the specified name as the identifier."⟩
  phase := .effect
  guard := Guard.ofBool fun (w, id, _, _) => w.fresh id
  effect := fun (w, id, family, version) =>
    .accept (putManager (w.put id (.foreign family.manager)) id (some ⟨family, version, .active, false⟩))

def stopClause (family : Family) : Clause ManagerContext TDecision where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_manager_v1.stop.notifications"
    | .ext => "ext_foreign_toplevel_list_v1.stop.notifications"
  xml := family.xml false "request/stop" (match family with
    | .wlr => "Indicates the client no longer wishes to receive events for new toplevels."
    | .ext => "This request indicates that the client no longer wishes to receive events for new toplevels.")
  phase := .state
  guard := Guard.ofBool fun c => c.manager.phase == .active
  effect c := .accept (putManager c.world c.id (some {c.manager with phase := .stopping}))

def stopAgain (family : Family) : Clause ManagerContext TDecision where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_manager_v1.stop.repeated"
    | .ext => "ext_foreign_toplevel_list_v1.stop.repeated"
  xml := family.xml false "request/stop" (match family with
    | .wlr => "The client must not send any more requests after this one."
    | .ext => "The client should wait for a ext_foreign_toplevel_list_v1.finished event before destroying this object.")
  phase := .state
  guard := Guard.ofBool fun c => c.manager.phase != .active
  effect _ := .gap {name := "foreignToplevel.stopRepeated"}

def destroyList : Clause ManagerContext TDecision where
  id := "ext_foreign_toplevel_list_v1.destroy.list"
  xml := Family.ext.xml false "request/destroy"
    "This request should be called either when the client will no longer use the ext_foreign_toplevel_list_v1 or after the finished event has been received to allow destruction of the object."
  phase := .effect
  guard := Guard.ofBool fun c => c.manager.family == .ext
  effect c := .accept (putManager (c.world.kill c.id) c.id none)

def destroyHandle (family : Family) : Clause HandleContext TDecision where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_handle_v1.destroy.handle"
    | .ext => "ext_foreign_toplevel_handle_v1.destroy.handle"
  xml := family.xml true "request/destroy" (match family with
    | .wlr => "Destroys the zwlr_foreign_toplevel_handle_v1 object."
    | .ext => "This request should be used when the client will no longer use the handle or after the closed event has been received to allow destruction of the object.")
  phase := .effect
  guard := Guard.ofBool fun c => c.handle.family == family
  effect c := .accept (putHandle (c.world.kill c.id) c.id none)

def ignoreClosed : Clause HandleContext TDecision where
  id := "zwlr_foreign_toplevel_handle_v1.closed.ignore_request"
  xml := Family.wlr.xml true "event/closed"
    "The toplevel itself becomes inert so any requests will be ignored except the destroy request."
  phase := .receiver
  guard := Guard.ofBool (·.handle.closed)
  effect c := .accept c.world

def controlClause (control : Control) : Clause HandleContext TDecision where
  id := match control with
    | .maximize => "zwlr_foreign_toplevel_handle_v1.set_maximized.policy"
    | .unmaximize => "zwlr_foreign_toplevel_handle_v1.unset_maximized.policy"
    | .minimize => "zwlr_foreign_toplevel_handle_v1.set_minimized.policy"
    | .unminimize => "zwlr_foreign_toplevel_handle_v1.unset_minimized.policy"
    | .activate _ => "zwlr_foreign_toplevel_handle_v1.activate.policy"
    | .close => "zwlr_foreign_toplevel_handle_v1.close.policy"
    | .fullscreen _ => "zwlr_foreign_toplevel_handle_v1.set_fullscreen.policy"
    | .unfullscreen => "zwlr_foreign_toplevel_handle_v1.unset_fullscreen.policy"
  xml := match control with
    | .maximize => Family.wlr.xml true "request/set_maximized"
        "If the maximized state actually changes, this will be indicated by the state event."
    | .unmaximize => Family.wlr.xml true "request/unset_maximized"
        "If the maximized state actually changes, this will be indicated by the state event."
    | .minimize => Family.wlr.xml true "request/set_minimized"
        "If the minimized state actually changes, this will be indicated by the state event."
    | .unminimize => Family.wlr.xml true "request/unset_minimized"
        "If the minimized state actually changes, this will be indicated by the state event."
    | .activate _ => Family.wlr.xml true "request/activate"
        "There is no guarantee the toplevel will be actually activated."
    | .close => Family.wlr.xml true "request/close"
        "However, this gives no guarantees the toplevel will actually be destroyed."
    | .fullscreen _ => Family.wlr.xml true "request/set_fullscreen"
        "The output parameter is only a hint to the compositor."
    | .unfullscreen => Family.wlr.xml true "request/unset_fullscreen"
        "If the fullscreen state actually changes, this will be indicated by the state event."
  phase := .state
  guard := Guard.ofBool fun c =>
    !c.handle.closed && control.supported c.handle.version && control.liveArgument c.world
  effect c := .accept c.world

def rectangleSet : Clause (HandleContext × Rectangle) TDecision where
  id := "zwlr_foreign_toplevel_handle_v1.set_rectangle.replace"
  xml := Family.wlr.xml true "request/set_rectangle"
    "If the client specifies more than one rectangle, only the last one is considered."
  phase := .state
  guard := Guard.ofDecidable fun (_, r) => 0 < r.width ∧ 0 < r.height
  effect := fun (c, r) => .accept (putHandle c.world c.id (some {c.handle with rectangle := some r}))

def rectangleClear : Clause (HandleContext × Rectangle) TDecision where
  id := "zwlr_foreign_toplevel_handle_v1.set_rectangle.remove"
  xml := Family.wlr.xml true "request/set_rectangle"
    "Setting width=height=0 removes the already-set rectangle."
  phase := .state
  guard := Guard.ofDecidable fun (_, r) => r.width = 0 ∧ r.height = 0
  effect := fun (c, _) => .accept (putHandle c.world c.id (some {c.handle with rectangle := none}))

def rectangleUnspecified : Clause (HandleContext × Rectangle) TDecision where
  id := "zwlr_foreign_toplevel_handle_v1.set_rectangle.unspecified_dimensions"
  xml := Family.wlr.xml true "enum/error/entry/invalid_rectangle"
    "the provided rectangle is invalid"
  phase := .state
  guard := Guard.ofBool fun c => !(rectangleSet.test c || rectangleClear.test c)
  effect _ := .gap {name := "foreignToplevel.invalidRectangleDefinition"}

def rectangleDecision (c : HandleContext) (r : Rectangle) : TDecision :=
  if (c.world.surface r.surface).isNone then badObject
  else if ignoreClosed.test c then Decision.ofClause ignoreClosed c
  else
    let state := (c, r)
    match Clause.active [rectangleSet, rectangleClear, rectangleUnspecified] .state [] state with
    | [clause] => Decision.ofClause clause state
    | _ => .gap {name := "foreignToplevel.rectangleOverlap"}

def rules : Rules Data Op := fun s id obj action => do
  let w := s.world
  if let some family := managerFamily obj.iface then
    if let .core (.bind _ version) := action then
      return Decision.ofClause bindManager (w, id, family, version)
    let some manager := w.data.managers id | return badObject
    let context : ManagerContext := ⟨w, id, manager⟩
    return match action with
    | .protocol .stop =>
      if (stopClause family).test context then Decision.ofClause (stopClause family) context
      else Decision.ofClause (stopAgain family) context
    | .core .destroy =>
      if destroyList.test context then Decision.ofClause destroyList context else badMethod
    | _ => badMethod
  let family ← handleFamily obj.iface
  let some handle := w.data.handles id | return badObject
  let context : HandleContext := ⟨w, id, handle⟩
  return match action with
  | .core .destroy => Decision.ofClause (destroyHandle family) context
  | .protocol (.control control) =>
    if family != .wlr || !control.supported handle.version then badMethod
    else if !control.liveArgument w then badObject
    else if ignoreClosed.test context then Decision.ofClause ignoreClosed context
    else Decision.ofClause (controlClause control) context
  | .protocol (.rectangle rectangle) =>
    if family == .wlr then rectangleDecision context rectangle else badMethod
  | _ => badMethod

def step := Wayland.step rules

def introduceHandle (family : Family) : Clause (ManagerContext × Id) TWorld where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_manager_v1.toplevel.introduce"
    | .ext => "ext_foreign_toplevel_list_v1.toplevel.introduce"
  xml := family.xml false "event/toplevel" "This event is emitted whenever a new toplevel window is created."
  phase := .state
  guard := Guard.ofBool fun (c, id) =>
    liveAs c.world c.id family.manager && c.manager.family == family && c.world.fresh id &&
    (c.manager.phase == .active || (family == .wlr && c.manager.phase == .stopping))
  effect := fun (c, id) =>
    let w := putManager c.world c.id (some {c.manager with announced := true})
    let handle : Handle := {family, manager := c.id, version := c.manager.version}
    putHandle (w.put id (.foreign family.handle)) id (some handle)

def finishManager (family : Family) : Clause ManagerContext TWorld where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_manager_v1.finished.end_notifications"
    | .ext => "ext_foreign_toplevel_list_v1.finished.end_notifications"
  xml := family.xml false "event/finished" (match family with
    | .wlr => "This event indicates that the compositor is done sending events to the zwlr_foreign_toplevel_manager_v1."
    | .ext => "The compositor must not send any more toplevel events after this event.")
  phase := .state
  guard := Guard.ofBool fun c => liveAs c.world c.id family.manager &&
    c.manager.family == family && c.manager.phase != .finished
  effect c :=
    if family == .wlr then putManager (c.world.kill c.id) c.id none
    else putManager c.world c.id (some {c.manager with phase := .finished})

def validIdentifier (id : String) : Bool :=
  !id.isEmpty && id.utf8ByteSize ≤ 32 &&
    id.toList.all fun c => 32 ≤ c.toNat && c.toNat ≤ 126

def identifierFormat : Clause String Unit where
  id := "ext_foreign_toplevel_handle_v1.identifier.printable_ascii"
  xml := Family.ext.xml true "event/identifier"
    "An identifier is a string that contains up to 32 printable ASCII bytes. An identifier must not be an empty string."
  phase := .arguments
  guard := Guard.ofBool validIdentifier
  effect _ := ()

def recordIdentifier : Clause (HandleContext × String) TWorld where
  id := "ext_foreign_toplevel_handle_v1.identifier.initial"
  xml := Family.ext.xml true "event/identifier"
    "The compositor must only send this event when the handle is created."
  phase := .state
  guard := Guard.ofBool fun (c, _) =>
    !c.handle.closed && c.handle.published.isNone && c.handle.pending.identifier.isNone
  effect := fun (c, value) =>
    putHandle c.world c.id (some {c.handle with pending.identifier := some value})

def recordTitle (family : Family) : Clause (HandleContext × String) TWorld where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_handle_v1.title.stage"
    | .ext => "ext_foreign_toplevel_handle_v1.title.stage"
  xml := family.xml true "event/title" (match family with
    | .wlr => "This event is emitted whenever the title of the toplevel changes."
    | .ext => "The configured state must not be applied immediately.")
  phase := .state
  guard := Guard.ofBool fun (c, _) => !c.handle.closed
  effect := fun (c, title) =>
    putHandle c.world c.id (some {c.handle with pending.title := some title})

def recordAppId (family : Family) : Clause (HandleContext × String) TWorld where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_handle_v1.app_id.stage"
    | .ext => "ext_foreign_toplevel_handle_v1.app_id.stage"
  xml := family.xml true "event/app_id" (match family with
    | .wlr => "This event is emitted whenever the app-id of the toplevel changes."
    | .ext => "The configured state must not be applied immediately.")
  phase := .state
  guard := Guard.ofBool fun (c, _) => !c.handle.closed
  effect := fun (c, appId) =>
    putHandle c.world c.id (some {c.handle with pending.appId := some appId})

def recordState : Clause (HandleContext × Nat) TWorld where
  id := "zwlr_foreign_toplevel_handle_v1.state.stage"
  xml := Family.wlr.xml true "event/state"
    "This event is emitted immediately after the zlw_foreign_toplevel_handle_v1 is created and each time the toplevel state changes, either because of a compositor action or because of a request in this protocol."
  phase := .state
  guard := Guard.ofBool fun (c, _) => !c.handle.closed
  effect := fun (c, bytes) =>
    putHandle c.world c.id (some {c.handle with pending.stateBytes := some bytes})

def addOutput : Clause (HandleContext × Id) TWorld where
  id := "zwlr_foreign_toplevel_handle_v1.output_enter.add"
  xml := Family.wlr.xml true "event/output_enter"
    "This event is emitted whenever the toplevel becomes visible on the given output."
  phase := .state
  guard := Guard.ofBool fun (c, output) => !c.handle.closed && liveAs c.world output "wl_output"
  effect := fun (c, output) => putHandle c.world c.id (some {c.handle with
    entered := output :: c.handle.entered,
    pending.outputs := output :: c.handle.pending.outputs.filter (· != output)})

def removeOutput : Clause (HandleContext × Id) TWorld where
  id := "zwlr_foreign_toplevel_handle_v1.output_leave.remove"
  xml := Family.wlr.xml true "event/output_leave"
    "It is guaranteed that an entered-output event with the same output has been emitted before this event."
  phase := .state
  guard := Guard.ofBool fun (c, output) => !c.handle.closed && c.handle.entered.contains output
  effect := fun (c, output) => putHandle c.world c.id
    (some {c.handle with pending.outputs := c.handle.pending.outputs.filter (· != output)})

def recordParent : Clause (HandleContext × Option Id) TWorld where
  id := "zwlr_foreign_toplevel_handle_v1.parent.stage"
  xml := Family.wlr.xml true "event/parent"
    "This event is emitted whenever the parent of the toplevel changes."
  phase := .state
  guard := Guard.ofBool fun (c, parent) =>
    !c.handle.closed && c.handle.version ≥ 3 && parent.all (liveAs c.world · Family.wlr.handle)
  effect := fun (c, parent) =>
    putHandle c.world c.id (some {c.handle with pending.parent := parent})

def publish (family : Family) : Clause HandleContext TWorld where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_handle_v1.done.publish"
    | .ext => "ext_foreign_toplevel_handle_v1.done.publish"
  xml := family.xml true "event/done"
    "This event is sent after all changes in the toplevel state have been sent."
  phase := .state
  guard := Guard.ofBool fun c => !c.handle.closed &&
    (if family == .ext then c.handle.pending.identifier.isSome else c.handle.pending.stateBytes.isSome)
  effect c := putHandle c.world c.id (some {c.handle with published := some c.handle.pending})

def closeHandle (family : Family) : Clause HandleContext TWorld where
  id := match family with
    | .wlr => "zwlr_foreign_toplevel_handle_v1.closed.make_inert"
    | .ext => "ext_foreign_toplevel_handle_v1.closed.make_inert"
  xml := family.xml true "event/closed" (match family with
    | .wlr => "The toplevel itself becomes inert so any requests will be ignored except the destroy request."
    | .ext => "Any requests received aside from the destroy request must be ignored.")
  phase := .state
  guard := Guard.ofBool fun c => !c.handle.closed
  effect c := putHandle c.world c.id (some {c.handle with closed := true})

inductive ServerEvent where
  | toplevel (id : Id) | finished
  | identifier (id : String) | title (value : String) | appId (value : String)
  | stateBytes (size : Nat) | outputEnter (output : Id) | outputLeave (output : Id)
  | parent (parent : Option Id) | done | closed

def observeClause (clause : Clause Context TWorld) (context : Context) :
    Except String (TWorld × List String) :=
  if clause.test context then .ok (clause.effect context, [clause.id]) else .error clause.id

def observe (w : TWorld) (id : Id) (iface : String) (event : ServerEvent) :
    Except String (TWorld × List String) := do
  if let some family := managerFamily iface then
    let some manager := w.data.managers id | throw "foreignToplevel.unresolvedManager"
    let c : ManagerContext := ⟨w, id, manager⟩
    return ← match event with
    | .toplevel child =>
      if family == .ext && manager.phase == .stopping then
        .error "foreignToplevel.stopDeliveryTiming"
      else observeClause (introduceHandle family) (c, child)
    | .finished =>
      if family == .ext && manager.phase == .finished then
        .error "foreignToplevel.repeatFinished"
      else if family == .ext && manager.phase == .active && manager.announced then
        .error "foreignToplevel.unsolicitedFinish"
      else observeClause (finishManager family) c
    | _ => .error "foreignToplevel.unknownManagerEvent"
  let some family := handleFamily iface | return (w, [])
  let some handle := w.data.handles id | throw "foreignToplevel.unresolvedHandle"
  if !liveAs w id family.handle || handle.family != family then
    throw "foreignToplevel.unresolvedHandle"
  let c : HandleContext := ⟨w, id, handle⟩
  match event, family with
  | .identifier value, .ext => do
    if !identifierFormat.test value then throw identifierFormat.id
    let (next, tags) ← observeClause recordIdentifier (c, value)
    return (next, identifierFormat.id :: tags)
  | .title value, _ => observeClause (recordTitle family) (c, value)
  | .appId value, _ => observeClause (recordAppId family) (c, value)
  | .stateBytes size, .wlr => observeClause recordState (c, size)
  | .outputEnter output, .wlr => observeClause addOutput (c, output)
  | .outputLeave output, .wlr => observeClause removeOutput (c, output)
  | .parent parent, .wlr => observeClause recordParent (c, parent)
  | .done, _ => observeClause (publish family) c
  | .closed, _ => observeClause (closeHandle family) c
  | _, _ => .error "foreignToplevel.unknownHandleEvent"

def refutes (w : TWorld) (id : Id) (iface : String) (event : ServerEvent) : Bool :=
  if iface == Family.ext.manager then
    match event with
    | .toplevel _ => (w.data.managers id).any fun m => m.phase == .finished
    | _ => false
  else if let some family := handleFamily iface then
    (w.data.handles id).any fun h => h.closed || match event, family with
      | .identifier value, .ext =>
        let context : HandleContext := ⟨w, id, h⟩
        !identifierFormat.test value || !recordIdentifier.test (context, value)
      | .done, _ => !(publish family).test ⟨w, id, h⟩
      | .outputLeave output, .wlr => !h.entered.contains output
      | .parent _, .wlr => h.version < 3
      | _, _ => false
  else false

end Wayland.ForeignToplevel
