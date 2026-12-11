import Wayland.Core
import Wayland.Wire.PointerGestures

namespace Wayland.PointerGestures

def managerInterface := "zwp_pointer_gestures_v1"

inductive Kind where
  | swipe | pinch | hold
  deriving Repr, BEq, DecidableEq

def Kind.iface : Kind → String
  | .swipe => "zwp_pointer_gesture_swipe_v1"
  | .pinch => "zwp_pointer_gesture_pinch_v1"
  | .hold => "zwp_pointer_gesture_hold_v1"

def Kind.constructorSince : Kind → Nat
  | .hold => 3
  | _ => 1

def interfaces := [managerInterface, Kind.swipe.iface, Kind.pinch.iface, Kind.hold.iface]

structure Begin where
  surface : Id
  fingers : Nat
  serial : Serial
  deriving Repr, DecidableEq

structure Gesture where
  kind : Kind
  pointer : Id
  seat : Option Id
  version : Nat
  active : Option Begin := none
  deriving Repr, DecidableEq

-- Several pointer resources can represent one seat. Compare their observed
-- seat keys when available, with pointer incarnation as a positive fallback.
def Gesture.sameDomain (a b : Gesture) : Bool :=
  a.pointer == b.pointer || (a.seat.isSome && a.seat == b.seat)

structure Data where
  managers : Id → Option Nat := fun _ => none
  pointerSeats : Id → Option Id := fun _ => none
  gestures : List (Id × Gesture) := []

abbrev GWorld := World Data
abbrev GState := State Data
abbrev GDecision := Decision Data

def Data.gesture (d : Data) (id : Id) : Option Gesture := d.gestures.lookup id

def Data.putGesture (d : Data) (id : Id) (g : Gesture) : Data :=
  {d with gestures := (id, g) :: d.gestures.filter (·.1 != id)}

def Data.dropGesture (d : Data) (id : Id) : Data :=
  {d with gestures := d.gestures.filter (·.1 != id)}

def learnPointer (w : GWorld) (seatObject pointer : Id) : GWorld :=
  let key := w.seatKey seatObject
  w.withData {w.data with pointerSeats := fun i =>
    if i == pointer then key else w.data.pointerSeats i}

def bindManager (w : GWorld) (id version : Nat) : GWorld :=
  (w.put id (.foreign managerInterface)).withData
    {w.data with managers := fun i => if i == id then some version else w.data.managers i}

def releaseManager (w : GWorld) (id : Id) : GWorld :=
  (w.kill id).withData
    {w.data with managers := fun i => if i == id then none else w.data.managers i}

def newGesture (w : GWorld) (id pointer : Id) (version : Nat) (kind : Kind) : GWorld :=
  let g : Gesture := ⟨kind, pointer, w.data.pointerSeats pointer, version, none⟩
  (w.put id (.foreign kind.iface)).withData (w.data.putGesture id g)

def retireGesture (w : GWorld) (id : Id) : GWorld :=
  (w.kill id).withData (w.data.dropGesture id)

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/unstable/pointer-gestures/pointer-gestures-unstable-v1.xml", iface, element, quote⟩

structure ManagerRequest where
  world : GWorld
  manager : Id
  version : Nat

structure Constructor where
  world : GWorld
  resource : Id
  pointer : Id
  version : Nat

structure Destruction where
  world : GWorld
  resource : Id
  gesture : Gesture

def bindClause : Clause ManagerRequest GDecision where
  id := "zwp_pointer_gestures_v1.bind.manager"
  xml := ⟨"wayland/wayland.xml", "wl_registry", "request/bind/description",
    "Binds a new, client-created object to the server using the specified name as the identifier."⟩
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (bindManager c.world c.manager c.version)

def releaseClause : Clause ManagerRequest GDecision where
  id := "zwp_pointer_gestures_v1.release.retain_children"
  xml := anchor managerInterface "request/release/description"
    "Destroy the pointer gesture object. Swipe, pinch and hold objects created via this gesture object remain valid."
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.version ≥ 2)
  effect c := .accept (releaseManager c.world c.manager)

def pointerArgument (c : Constructor) : Bool :=
  c.world.fresh c.resource && (c.world.get c.pointer).any (·.iface == "wl_pointer")

def constructorAllowed (kind : Kind) (c : Constructor) : Bool :=
  c.version >= kind.constructorSince && pointerArgument c

def swipeConstructor : Clause Constructor GDecision where
  id := "zwp_pointer_gestures_v1.get_swipe_gesture.create"
  xml := anchor managerInterface "request/get_swipe_gesture/description"
    "Create a swipe gesture object."
  phase := .effect
  guard := Guard.ofBool (constructorAllowed .swipe)
  effect c := .accept (newGesture c.world c.resource c.pointer c.version .swipe)

def pinchConstructor : Clause Constructor GDecision where
  id := "zwp_pointer_gestures_v1.get_pinch_gesture.create"
  xml := anchor managerInterface "request/get_pinch_gesture/description"
    "Create a pinch gesture object."
  phase := .effect
  guard := Guard.ofBool (constructorAllowed .pinch)
  effect c := .accept (newGesture c.world c.resource c.pointer c.version .pinch)

def holdConstructor : Clause Constructor GDecision where
  id := "zwp_pointer_gestures_v1.get_hold_gesture.create"
  xml := anchor managerInterface "request/get_hold_gesture/description"
    "Create a hold gesture object."
  phase := .effect
  guard := Guard.ofBool (constructorAllowed .hold)
  effect c := .accept (newGesture c.world c.resource c.pointer c.version .hold)

def Kind.constructor : Kind → Clause Constructor GDecision
  | .swipe => swipeConstructor
  | .pinch => pinchConstructor
  | .hold => holdConstructor

def destroySwipe : Clause Destruction GDecision where
  id := "zwp_pointer_gesture_swipe_v1.destroy.retire"
  xml := anchor Kind.swipe.iface "request/destroy/description" "destroy the pointer swipe gesture object"
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.gesture.version ≥ 1)
  effect c := .accept (retireGesture c.world c.resource)

def destroyPinch : Clause Destruction GDecision where
  id := "zwp_pointer_gesture_pinch_v1.destroy.retire"
  xml := anchor Kind.pinch.iface "request/destroy/description" "destroy the pinch gesture object"
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.gesture.version ≥ 1)
  effect c := .accept (retireGesture c.world c.resource)

def destroyHold : Clause Destruction GDecision where
  id := "zwp_pointer_gesture_hold_v1.destroy.retire"
  xml := anchor Kind.hold.iface "request/destroy/description" "destroy the hold gesture object"
  phase := .effect
  guard := Guard.ofDecidable (fun c => c.gesture.version ≥ 3)
  effect c := .accept (retireGesture c.world c.resource)

def Kind.destructor : Kind → Clause Destruction GDecision
  | .swipe => destroySwipe
  | .pinch => destroyPinch
  | .hold => destroyHold

inductive Op where
  | getGesture (kind : Kind) (resource pointer : Id)
  deriving Repr

def rules : Rules Data Op := fun s id obj action => do
  let w := s.world
  if obj.iface == managerInterface then
    match action with
    | .core (.bind _ version) =>
      return Decision.ofClause bindClause ⟨w, id, version⟩
    | .core .destroy =>
      let version ← w.data.managers id
      let context : ManagerRequest := ⟨w, id, version⟩
      return if releaseClause.test context then Decision.ofClause releaseClause context else badMethod
    | .protocol (.getGesture kind resource pointer) =>
      let version ← w.data.managers id
      if version < kind.constructorSince then return badMethod
      let context : Constructor := ⟨w, resource, pointer, version⟩
      let clause := kind.constructor
      return if clause.test context then Decision.ofClause clause context else badObject
    | _ => none
  else
    let .core .destroy := action | none
    let gesture ← w.data.gesture id
    if obj.iface != gesture.kind.iface then none else
      let clause := gesture.kind.destructor
      let context : Destruction := ⟨w, id, gesture⟩
      return if clause.test context then Decision.ofClause clause context else badMethod

def step := Wayland.step rules

structure BeginContext where
  world : GWorld
  resource : Id
  gesture : Gesture
  begin : Begin

structure EventContext where
  world : GWorld
  resource : Id
  gesture : Gesture

structure EndContext where
  event : EventContext
  cancelled : Int

def conflictingActive (c : BeginContext) : Bool :=
  c.world.data.gestures.any fun (id, g) =>
    id != c.resource && g.active.isSome && g.kind != c.gesture.kind && g.sameDomain c.gesture

def beginAllowed (c : BeginContext) : Bool :=
  c.gesture.active.isNone && (c.world.surface c.begin.surface).isSome && !conflictingActive c

def startGesture (c : BeginContext) : GWorld :=
  c.world.withData (c.world.data.putGesture c.resource {c.gesture with active := some c.begin})

def finishGesture (c : EndContext) : GWorld :=
  let e := c.event
  e.world.withData (e.world.data.putGesture e.resource {e.gesture with active := none})

def endAllowed (c : EndContext) : Bool :=
  c.event.gesture.active.isSome && (c.cancelled == 0 || c.cancelled == 1)

def swipeBegin : Clause BeginContext GWorld where
  id := "zwp_pointer_gesture_swipe_v1.begin.start"
  xml := anchor Kind.swipe.iface "description"
    "A gesture consists of three stages: begin, update (optional) and end."
  phase := .state
  guard := Guard.ofBool beginAllowed
  effect := startGesture

def pinchBegin : Clause BeginContext GWorld where
  id := "zwp_pointer_gesture_pinch_v1.begin.start"
  xml := anchor Kind.pinch.iface "description"
    "A gesture consists of three stages: begin, update (optional) and end."
  phase := .state
  guard := Guard.ofBool beginAllowed
  effect := startGesture

def holdBegin : Clause BeginContext GWorld where
  id := "zwp_pointer_gesture_hold_v1.begin.start"
  xml := anchor Kind.hold.iface "description" "A hold gesture consists of two stages: begin and end."
  phase := .state
  guard := Guard.ofBool beginAllowed
  effect := startGesture

def swipeUpdate : Clause EventContext GWorld where
  id := "zwp_pointer_gesture_swipe_v1.update.active"
  xml := anchor Kind.swipe.iface "event/update/description"
    "This event is sent when a multi-finger swipe gesture changes the position of the logical center."
  phase := .state
  guard := Guard.ofBool (fun c => c.gesture.active.isSome)
  effect := EventContext.world

def pinchUpdate : Clause EventContext GWorld where
  id := "zwp_pointer_gesture_pinch_v1.update.active"
  xml := anchor Kind.pinch.iface "event/update/description"
    "This event is sent when a multi-finger pinch gesture changes the position of the logical center, the rotation or the relative scale."
  phase := .state
  guard := Guard.ofBool (fun c => c.gesture.active.isSome)
  effect := EventContext.world

def swipeEnd : Clause EndContext GWorld where
  id := "zwp_pointer_gesture_swipe_v1.end.finish"
  xml := anchor Kind.swipe.iface "event/end/arg/cancelled"
    "1 if the gesture was cancelled, 0 otherwise"
  phase := .state
  guard := Guard.ofBool endAllowed
  effect := finishGesture

def pinchEnd : Clause EndContext GWorld where
  id := "zwp_pointer_gesture_pinch_v1.end.finish"
  xml := anchor Kind.pinch.iface "event/end/arg/cancelled"
    "1 if the gesture was cancelled, 0 otherwise"
  phase := .state
  guard := Guard.ofBool endAllowed
  effect := finishGesture

def holdEnd : Clause EndContext GWorld where
  id := "zwp_pointer_gesture_hold_v1.end.finish"
  xml := anchor Kind.hold.iface "event/end/arg/cancelled"
    "1 if the gesture was cancelled, 0 otherwise"
  phase := .state
  guard := Guard.ofBool endAllowed
  effect := finishGesture

def Kind.beginClause : Kind → Clause BeginContext GWorld
  | .swipe => swipeBegin
  | .pinch => pinchBegin
  | .hold => holdBegin

def Kind.updateClause : Kind → Option (Clause EventContext GWorld)
  | .swipe => some swipeUpdate
  | .pinch => some pinchUpdate
  | .hold => none

def Kind.endClause : Kind → Clause EndContext GWorld
  | .swipe => swipeEnd
  | .pinch => pinchEnd
  | .hold => holdEnd

inductive Signal where
  | «begin» (payload : Begin)
  | update
  | «end» (cancelled : Int)

def runEventClause (clause : Clause Context GWorld) (context : Context) (reason : String) :
    Except String (GWorld × List String) :=
  if clause.test context then .ok (clause.effect context, [clause.id]) else .error reason

def observeGesture (c : EventContext) : Signal → Except String (GWorld × List String)
  | .begin payload =>
    let begin : BeginContext := ⟨c.world, c.resource, c.gesture, payload⟩
    if conflictingActive begin then .error "pointerGestures.overlappingDelivery"
    else runEventClause c.gesture.kind.beginClause begin "pointerGestures.invalidBegin"
  | .update =>
    match c.gesture.kind.updateClause with
    | some clause => runEventClause clause c "pointerGestures.updateBeforeBegin"
    | none => .error "pointerGestures.holdUpdate"
  | .end cancelled =>
    runEventClause c.gesture.kind.endClause ⟨c, cancelled⟩ "pointerGestures.invalidEnd"

def observe (w : GWorld) (receiver : Id) (iface : String) (signal : Signal) :
    Except String (GWorld × List String) := do
  let some g := w.data.gesture receiver | throw "pointerGestures.unknownGesture"
  if iface != g.kind.iface || !w.liveRecipient ⟨receiver, iface, "", []⟩ then
    throw "pointerGestures.invalidGestureReceiver"
  if g.version < g.kind.constructorSince then throw "pointerGestures.eventVersion"
  if !(w.get g.pointer).any (·.iface == "wl_pointer") then
    throw "pointerGestures.releasedPointerDelivery"
  observeGesture ⟨w, receiver, g⟩ signal

end Wayland.PointerGestures
