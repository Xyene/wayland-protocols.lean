import Wayland.Core
import Wayland.Wire.IdleNotify

namespace Wayland.IdleNotify

def managerIface := "ext_idle_notifier_v1"
def notificationIface := "ext_idle_notification_v1"
def interfaces := [managerIface, notificationIface]

inductive Mode where
  | ordinary | inputOnly
  deriving Repr, DecidableEq

def Mode.since : Mode → Nat
  | .ordinary => 1
  | .inputOnly => 2

structure Notification where
  mode : Mode
  seat : Id
  timeoutMs : Nat
  idle : Bool := false
  deriving Repr, DecidableEq

structure Data where
  managers : Id → Option Nat := fun _ => none
  notifications : Id → Option Notification := fun _ => none

abbrev IdleWorld := World Data

def setManager (w : IdleWorld) (id : Id) (version : Option Nat) : IdleWorld :=
  w.withData {w.data with managers := fun other => if other = id then version else w.data.managers other}

def setNotification (w : IdleWorld) (id : Id) (entry : Option Notification) : IdleWorld :=
  w.withData {w.data with notifications := fun other =>
    if other = id then entry else w.data.notifications other}

inductive Op where
  | create (mode : Mode) (notification : Id) (timeout : UInt32) (seatObject : Id)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/ext-idle-notify/ext-idle-notify-v1.xml", iface, element, quote⟩

structure Binding where
  world : IdleWorld
  manager : Id
  version : Nat

def Binding.valid (c : Binding) : Prop :=
  1 ≤ c.version ∧ c.version ≤ Wire.ext_idle_notifier_v1.version

instance (c : Binding) : Decidable c.valid :=
  inferInstanceAs (Decidable (1 ≤ c.version ∧ c.version ≤ Wire.ext_idle_notifier_v1.version))

def bindManager : Clause Binding (Decision Data) where
  id := "ext_idle_notifier_v1.bind.manager"
  xml := anchor managerIface "description"
    "After binding to this global, clients can create ext_idle_notification_v1 objects to get notified when the user is idle for a given amount of time."
  phase := .receiver
  guard := Guard.ofDecidable Binding.valid
  effect c := .accept
    (setManager (c.world.put c.manager (.foreign managerIface)) c.manager (some c.version))

def invalidBindVersion : Clause Binding (Decision Data) where
  id := "ext_idle_notifier_v1.bind.unsupported_version"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "event/global",
    "The event notifies the client that a global object with the given name is now available, and it implements the given version of the given interface."⟩
  phase := .receiver
  guard := Guard.ofDecidable fun c => ¬ c.valid
  effect c :=
    if c.version = 0 then .gap {name := "idleNotify.zeroBindVersion"}
    else .gap {name := "idleNotify.unsupportedBindVersion", requiresError := true}

structure Construction where
  world : IdleWorld
  managerVersion : Nat
  mode : Mode
  notification : Id
  timeoutMs : Nat
  seatObject : Id

def Construction.validArguments (c : Construction) : Bool :=
  c.world.fresh c.notification && (c.world.seatKey c.seatObject).isSome

def Construction.allocate (c : Construction) : Decision Data :=
  match c.world.seatKey c.seatObject with
  | some seat => .accept (setNotification (c.world.put c.notification (.foreign notificationIface))
      c.notification (some ⟨c.mode, seat, c.timeoutMs, false⟩))
  | none => badObject

def createOrdinary : Clause Construction (Decision Data) where
  id := "ext_idle_notifier_v1.get_idle_notification.create"
  xml := anchor managerIface "request/get_idle_notification"
    "The notification object has a minimum timeout duration and is tied to a seat."
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.mode = .ordinary ∧ c.validArguments = true
  effect := Construction.allocate

def createInput : Clause Construction (Decision Data) where
  id := "ext_idle_notifier_v1.get_input_idle_notification.create"
  xml := anchor managerIface "request/get_input_idle_notification"
    "Because this object is meant to track user input alone, it ignores idle inhibitors."
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.mode = .inputOnly ∧
    Mode.inputOnly.since ≤ c.managerVersion ∧ c.validArguments = true
  effect := Construction.allocate

def invalidInputVersion : Clause Construction (Decision Data) where
  id := "ext_idle_notifier_v1.get_input_idle_notification.unsupported_version"
  xml := anchor managerIface "request/get_input_idle_notification"
    "<request name=\"get_input_idle_notification\" since=\"2\">"
  phase := .receiver
  guard := Guard.ofDecidable fun c => c.mode = .inputOnly ∧ c.managerVersion < Mode.inputOnly.since
  effect _ := badMethod

def invalidConstructor : Clause Construction (Decision Data) where
  id := "ext_idle_notifier_v1.create.invalid_object_arguments"
  xml := ⟨"wayland/wayland.xml", "wl_display", "enum/error/entry/invalid_method",
    "method doesn't exist on the specified interface or malformed request"⟩
  phase := .arguments
  guard := Guard.ofBool fun c => !c.validArguments
  effect _ := .gap {name := "idleNotify.invalidConstructorArguments", requiresError := true}

structure Retirement where
  world : IdleWorld
  object : Id

def destroyManager : Clause Retirement (Decision Data) where
  id := "ext_idle_notifier_v1.destroy.keep_notifications"
  xml := anchor managerIface "request/destroy"
    "All objects created via this interface remain valid."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect c := .accept (setManager (c.world.kill c.object) c.object none)

def destroyNotification : Clause Retirement (Decision Data) where
  id := "ext_idle_notification_v1.destroy.retire"
  xml := anchor notificationIface "request/destroy" "Destroy the notification object."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect c := .accept (setNotification (c.world.kill c.object) c.object none)

def rules : Rules Data Op := fun s id obj action => do
  let .foreign iface := obj | none
  let w := s.world
  if iface == managerIface then
    match action with
    | .core (.bind _ version) =>
      let context : Binding := ⟨w, id, version⟩
      let active := Clause.active [bindManager, invalidBindVersion] .receiver [] context
      active.head?.map (Decision.ofClause · context)
    | .protocol (.create mode notification timeout seatObject) =>
      let some version := w.data.managers id | return .gap {name := "idleNotify.unknownManagerVersion"}
      let context : Construction := ⟨w, version, mode, notification, timeout.toNat, seatObject⟩
      if invalidInputVersion.test context then
        return Decision.ofClause invalidInputVersion context
      let active := Clause.active [createOrdinary, createInput, invalidConstructor] .arguments [] context
      active.head?.map (Decision.ofClause · context)
    | .core .destroy => return Decision.ofClause destroyManager ⟨w, id⟩
    | _ => none
  else if iface == notificationIface then
    match action with
    | .core .destroy => return Decision.ofClause destroyNotification ⟨w, id⟩
    | _ => none
  else none

def step := Wayland.step rules

abbrev Output := Wire.ext_idle_notification_v1.Event

def Output.idleAfter : Output → Bool
  | .idled => true
  | .resumed => false

inductive Activity where
  | input | other
  deriving Repr, DecidableEq

-- Quiet time is since creation or the last qualifying activity, whichever
-- came later. The recorder does not provide a compositor clock.
inductive Environment where
  | quiet (seat : Id) (quietMs : Nat) (inhibited : Bool)
  | activity (seat : Id) (kind : Activity)
  | inhibitionStarted (seat : Id)
  deriving Repr

inductive InhibitionDisposition where
  | keepPhase | resume
  deriving Repr, DecidableEq

structure Stimulus where
  world : IdleWorld
  object : Id
  notification : Notification
  environment : Environment
  inhibitionDisposition : InhibitionDisposition

def Stimulus.live (c : Stimulus) : Bool :=
  c.world.liveRecipient ⟨c.object, notificationIface, "", []⟩ &&
    decide (c.world.data.notifications c.object = some c.notification)

def Stimulus.quietEnough (c : Stimulus) (mode : Mode) : Prop :=
  c.live = true ∧ c.notification.mode = mode ∧ c.notification.idle = false ∧
    match c.environment with
    | .quiet seat quietMs inhibited =>
      seat = c.notification.seat ∧ c.notification.timeoutMs ≤ quietMs ∧
        (mode = .inputOnly ∨ inhibited = false)
    | _ => False

instance (c : Stimulus) (mode : Mode) : Decidable (c.quietEnough mode) := by
  unfold Stimulus.quietEnough
  cases c.environment <;> infer_instance

def Stimulus.qualifyingActivity (c : Stimulus) : Prop :=
  c.live = true ∧ c.notification.idle = true ∧
    match c.environment with
    | .activity seat kind =>
      seat = c.notification.seat ∧ (c.notification.mode = .ordinary ∨ kind = .input)
    | _ => False

instance (c : Stimulus) : Decidable c.qualifyingActivity := by
  unfold Stimulus.qualifyingActivity
  cases c.environment <;> infer_instance

def Stimulus.newInhibitor (c : Stimulus) : Prop :=
  c.live = true ∧ c.notification.idle = true ∧ c.notification.mode = .ordinary ∧
    c.inhibitionDisposition = .resume ∧
    match c.environment with
    | .inhibitionStarted seat => seat = c.notification.seat
    | _ => False

instance (c : Stimulus) : Decidable c.newInhibitor := by
  unfold Stimulus.newInhibitor
  cases c.environment <;> infer_instance

structure Emission where
  output : Output
  next : IdleWorld

def Stimulus.becomeIdle (c : Stimulus) : Emission :=
  ⟨.idled, setNotification c.world c.object (some {c.notification with idle := true})⟩

def Stimulus.resume (c : Stimulus) : Emission :=
  ⟨.resumed, setNotification c.world c.object (some {c.notification with idle := false})⟩

def idledOrdinary : Clause Stimulus Emission where
  id := "ext_idle_notification_v1.idled.elapsed_without_inhibition"
  xml := anchor notificationIface "description"
    "If constructed from the get_idle_notification request, then if an idle inhibitor is active (e.g. another client has created a zwp_idle_inhibitor_v1 on a visible surface), the compositor must not make the notification object idle."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.quietEnough .ordinary
  effect := Stimulus.becomeIdle

def idledInput : Clause Stimulus Emission where
  id := "ext_idle_notification_v1.idled.elapsed_input_only"
  xml := anchor notificationIface "description"
    "However, if constructed from the get_input_idle_notification request, then idle inhibitors are ignored, and only input from the user, e.g. from a keyboard or mouse, counts as activity."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.quietEnough .inputOnly
  effect := Stimulus.becomeIdle

def resumedActivity : Clause Stimulus Emission where
  id := "ext_idle_notification_v1.resumed.activity"
  xml := anchor notificationIface "description"
    "When user activity starts again, the notification object stops being idle, a resumed event is sent and the timeout is restarted."
  phase := .effect
  guard := Guard.ofDecidable Stimulus.qualifyingActivity
  effect := Stimulus.resume

-- The XML forbids entering idle under inhibition and is silent about an
-- inhibitor becoming active after idled. Admit a compositor that resumes it.
def resumedInhibition : Clause Stimulus Emission where
  id := "ext_idle_notification_v1.resumed.inhibition_started"
  xml := idledOrdinary.xml
  phase := .effect
  guard := Guard.ofDecidable Stimulus.newInhibitor
  effect := Stimulus.resume

def environmentClauses : List (Clause Stimulus Emission) :=
  [idledOrdinary, idledInput, resumedActivity, resumedInhibition]

def fire (c : Stimulus) : Option (String × Emission) :=
  (Clause.active environmentClauses .effect [] c).head?.map fun rule => (rule.id, rule.effect c)

end Wayland.IdleNotify
