import Wayland.Core
import Wayland.Wire.Seat
import Wayland.Wire.VirtualPointer

namespace Wayland.VirtualPointer

def managerIface := "zwlr_virtual_pointer_manager_v1"
def pointerIface := "zwlr_virtual_pointer_v1"
def interfaces := [managerIface, pointerIface]

abbrev PointerRequest := Wire.zwlr_virtual_pointer_v1.Request
open Wire.wl_pointer (Enum_button_state Enum_axis Enum_axis_source)
open Wire.zwlr_virtual_pointer_v1 (Enum_error)

structure Pointer where
  version : Nat
  requestedSeat : Option Id
  requestedOutput : Option Id
  pendingRev : List PointerRequest := []
  completedFrames : Nat := 0
  deriving Repr

structure Data where
  managers : Id → Option Nat := fun _ => none
  pointers : Id → Option Pointer := fun _ => none

abbrev VPWorld := World Data
abbrev VPState := State Data

inductive Binding where
  | omitted
  | object (id : Id)
  | opaque
  deriving DecidableEq, Repr

inductive Op where
  | create (seat : Binding) (newId : Id)
  | createWithOutput (seat output : Binding) (newId : Id)
  | pointer (request : PointerRequest)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/wlr-virtual-pointer-unstable-v1.xml", iface, element, quote⟩

def setManager (w : VPWorld) (id : Id) (version : Option Nat) : VPWorld :=
  w.withData {w.data with managers := fun key => if key = id then version else w.data.managers key}

def setPointer (w : VPWorld) (id : Id) (pointer : Option Pointer) : VPWorld :=
  w.withData {w.data with pointers := fun key => if key = id then pointer else w.data.pointers key}

structure BindContext where
  world : VPWorld
  manager : Id
  version : Nat

def bindClause : Clause BindContext (Decision Data) where
  id := "zwlr_virtual_pointer_manager_v1.bind.version"
  xml := anchor managerIface "description" "This object allows clients to create individual virtual pointer objects."
  phase := .receiver
  guard := Guard.ofDecidable fun c =>
    1 ≤ c.version ∧ c.version ≤ Wire.zwlr_virtual_pointer_manager_v1.version
  effect c := .accept (setManager (c.world.put c.manager (.foreign managerIface)) c.manager (some c.version))

def Binding.resolveSeat (w : VPWorld) : Binding → Option (Option Id)
  | .omitted => some none
  | .object id => (w.seatKey id).map some
  | .opaque => none

def Binding.resolveOutput (w : VPWorld) : Binding → Option (Option Id)
  | .omitted => some none
  | .object id =>
    if w.liveRecipient ⟨id, "wl_output", "create_virtual_pointer_with_output", []⟩ then
      some (some id)
    else none
  | .opaque => none

structure Construction where
  world : VPWorld
  version : Nat
  seat : Binding
  output : Binding
  newId : Id

def Construction.valid (c : Construction) : Bool :=
  c.world.fresh c.newId && (c.seat.resolveSeat c.world).isSome && (c.output.resolveOutput c.world).isSome

def Construction.create (c : Construction) : Decision Data :=
  .accept (setPointer (c.world.put c.newId (.foreign pointerIface)) c.newId
    (some ⟨c.version, (c.seat.resolveSeat c.world).join, (c.output.resolveOutput c.world).join, [], 0⟩))

def createClause : Clause Construction (Decision Data) where
  id := "zwlr_virtual_pointer_manager_v1.create_virtual_pointer.suggest_seat"
  xml := anchor managerIface "request/create_virtual_pointer"
    "The optional seat is a suggestion to the compositor."
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.valid = true ∧ c.output = .omitted
  effect := Construction.create

def createWithOutputClause : Clause Construction (Decision Data) where
  id := "zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.suggest_mapping"
  xml := anchor managerIface "request/create_virtual_pointer_with_output"
    "If the output argument is set, the compositor should map the input device to the requested output."
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.valid = true ∧ 2 ≤ c.version
  effect := Construction.create

def outputVersionClause : Clause Construction (Decision Data) where
  id := "zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.since_version_2"
  xml := ⟨"wayland/wayland.xml", "wl_display", "enum/error/entry/invalid_method",
    "method doesn't exist on the specified interface or malformed request"⟩
  phase := .receiver
  guard := Guard.ofDecidable fun c => c.version < 2
  effect _ := badMethod

structure Retirement where
  world : VPWorld
  target : Id

def destroyManagerClause : Clause Retirement (Decision Data) where
  id := "zwlr_virtual_pointer_manager_v1.destroy.retire_manager"
  xml := anchor managerIface "request/destroy" "destroy the virtual pointer manager"
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect c := .accept (setManager (c.world.kill c.target) c.target none)

def destroyPointerClause : Clause Retirement (Decision Data) where
  id := "zwlr_virtual_pointer_v1.destroy.retire_pointer"
  xml := anchor pointerIface "request/destroy" "destroy the virtual pointer object"
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect c := .accept (setPointer (c.world.kill c.target) c.target none)

structure Update where
  world : VPWorld
  target : Id
  pointer : Pointer

def Update.record (c : Update) (req : PointerRequest) : Decision Data :=
  .accept (setPointer c.world c.target (some {c.pointer with pendingRev := req :: c.pointer.pendingRev}))

def completeFrame (c : Update) : Decision Data :=
  .accept (setPointer c.world c.target (some
    {c.pointer with pendingRev := [], completedFrames := c.pointer.completedFrames + 1}))

def frameClause : Clause Update (Decision Data) where
  id := "zwlr_virtual_pointer_v1.frame.close_group"
  xml := anchor pointerIface "request/frame" "Indicates the set of events that logically belong together."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect := completeFrame

structure Motion where
  update : Update
  time : UInt32
  dx : Int32
  dy : Int32

def motionClause : Clause Motion (Decision Data) where
  id := "zwlr_virtual_pointer_v1.motion.relative"
  xml := anchor pointerIface "request/motion" "Values are in the global compositor space."
  phase := .effect
  guard := Guard.ofDecidable fun _ => True
  effect c := c.update.record (.motion c.time c.dx c.dy)

structure AbsoluteMotion where
  update : Update
  time : UInt32
  x : UInt32
  y : UInt32
  xExtent : UInt32
  yExtent : UInt32

def absoluteMotionClause : Clause AbsoluteMotion (Decision Data) where
  id := "zwlr_virtual_pointer_v1.motion_absolute.in_range"
  xml := anchor pointerIface "request/motion_absolute"
    "Value of x can range from 0 to x_extent, value of y can range from 0 to y_extent."
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.x ≤ c.xExtent ∧ c.y ≤ c.yExtent
  effect c := c.update.record (.motion_absolute c.time c.x c.y c.xExtent c.yExtent)

def absoluteMotionRangeGap : Clause AbsoluteMotion (Decision Data) where
  id := "zwlr_virtual_pointer_v1.motion_absolute.out_of_range"
  xml := absoluteMotionClause.xml
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.xExtent < c.x ∨ c.yExtent < c.y
  effect _ := .gap {name := "virtualPointer.absoluteOutOfRange"}

def buttonStateValid (n : UInt32) : Bool :=
  [Enum_button_state.value .released, Enum_button_state.value .pressed].contains (Int.ofNat n.toNat)

structure Button where
  update : Update
  time : UInt32
  button : UInt32
  state : UInt32

def buttonClause : Clause Button (Decision Data) where
  id := "zwlr_virtual_pointer_v1.button.press_or_release"
  xml := anchor pointerIface "request/button" "A button was pressed or released."
  phase := .arguments
  guard := Guard.ofBool fun c => buttonStateValid c.state
  effect c := c.update.record (.button c.time c.button c.state)

def axisValid (n : UInt32) : Bool :=
  [Enum_axis.value .vertical_scroll, Enum_axis.value .horizontal_scroll].contains (Int.ofNat n.toNat)

def axisSourceValid (n : UInt32) : Bool :=
  [Enum_axis_source.value .wheel, Enum_axis_source.value .finger, Enum_axis_source.value .continuous,
    Enum_axis_source.value .wheel_tilt].contains (Int.ofNat n.toNat)

inductive AxisRequest where
  | scroll (time : UInt32) (value : Int32)
  | stop (time : UInt32)
  | discrete (time : UInt32) (value step : Int32)
  deriving DecidableEq, Repr

structure Axis where
  update : Update
  axis : UInt32
  kind : AxisRequest

def axisValueClause : Clause Axis (Decision Data) where
  id := "zwlr_virtual_pointer_v1.axis.scroll"
  xml := anchor pointerIface "request/axis" "Scroll and other axis requests."
  phase := .arguments
  guard := Guard.ofBool fun c =>
    axisValid c.axis && match c.kind with | .scroll .. => true | _ => false
  effect c :=
    match c.kind with
    | .scroll time value => c.update.record (.axis time c.axis value)
    | _ => badMethod

def axisStopClause : Clause Axis (Decision Data) where
  id := "zwlr_virtual_pointer_v1.axis_stop.record"
  xml := anchor pointerIface "request/axis_stop" "Stop notification for scroll and other axes."
  phase := .arguments
  guard := Guard.ofBool fun c =>
    axisValid c.axis && match c.kind with | .stop .. => true | _ => false
  effect c :=
    match c.kind with
    | .stop time => c.update.record (.axis_stop time c.axis)
    | _ => badMethod

def axisDiscreteClause : Clause Axis (Decision Data) where
  id := "zwlr_virtual_pointer_v1.axis_discrete.record"
  xml := anchor pointerIface "request/axis_discrete"
    "This event allows the client to extend data normally sent using the axis event with discrete value."
  phase := .arguments
  guard := Guard.ofBool fun c =>
    axisValid c.axis && match c.kind with | .discrete .. => true | _ => false
  effect c :=
    match c.kind with
    | .discrete time value step => c.update.record (.axis_discrete time c.axis value step)
    | _ => badMethod

def invalidAxisClause : Clause Axis (Decision Data) where
  id := "zwlr_virtual_pointer_v1.axis.invalid_enum"
  xml := anchor pointerIface "enum/error/entry/invalid_axis" "client sent invalid axis enumeration value"
  phase := .arguments
  guard := Guard.ofBool fun c => !axisValid c.axis
  effect c := err c.update.target pointerIface (Enum_error.value .invalid_axis)

def axisClauses := [axisValueClause, axisStopClause, axisDiscreteClause, invalidAxisClause]

def applyAxis (c : Axis) : Decision Data :=
  match Clause.active axisClauses .arguments [] c with
  | [clause] => Decision.ofClause clause c
  | _ => .gap {name := "virtualPointer.axisClauseOverlap"}

structure AxisSource where
  update : Update
  source : UInt32

def axisSourceClause : Clause AxisSource (Decision Data) where
  id := "zwlr_virtual_pointer_v1.axis_source.record"
  xml := anchor pointerIface "request/axis_source" "Source information for scroll and other axis."
  phase := .arguments
  guard := Guard.ofBool fun c => axisSourceValid c.source
  effect c := c.update.record (.axis_source c.source)

def invalidAxisSourceClause : Clause AxisSource (Decision Data) where
  id := "zwlr_virtual_pointer_v1.axis_source.invalid_enum"
  xml := anchor pointerIface "enum/error/entry/invalid_axis_source"
    "client sent invalid axis source enumeration value"
  phase := .arguments
  guard := Guard.ofBool fun c => !axisSourceValid c.source
  effect c := err c.update.target pointerIface (Enum_error.value .invalid_axis_source)

def pointerRequest (c : Update) : PointerRequest → Decision Data
  | .motion time dx dy => Decision.ofClause motionClause ⟨c, time, dx, dy⟩
  | .motion_absolute time x y xExtent yExtent =>
    let a : AbsoluteMotion := ⟨c, time, x, y, xExtent, yExtent⟩
    if absoluteMotionClause.test a then Decision.ofClause absoluteMotionClause a
    else Decision.ofClause absoluteMotionRangeGap a
  | .button time button state =>
    let b : Button := ⟨c, time, button, state⟩
    if buttonClause.test b then Decision.ofClause buttonClause b
    else .gap {name := "virtualPointer.invalidButtonState"}
  | .axis time axis value => applyAxis ⟨c, axis, .scroll time value⟩
  | .frame => Decision.ofClause frameClause c
  | .axis_source source =>
    let a : AxisSource := ⟨c, source⟩
    if axisSourceClause.test a then Decision.ofClause axisSourceClause a
    else Decision.ofClause invalidAxisSourceClause a
  | .axis_stop time axis => applyAxis ⟨c, axis, .stop time⟩
  | .axis_discrete time axis value step => applyAxis ⟨c, axis, .discrete time value step⟩
  | .destroy => Decision.ofClause destroyPointerClause ⟨c.world, c.target⟩

private def construct (w : VPWorld) (id : Id) (seat output : Binding) (newId : Id)
    (withOutput : Bool) : Decision Data :=
  match w.data.managers id with
  | none => .gap {name := "virtualPointer.unknownManagerVersion"}
  | some version =>
    let c : Construction := ⟨w, version, seat, output, newId⟩
    let create := if withOutput then createWithOutputClause else createClause
    -- A malformed argument and unavailable opcode may both be reported at the transport boundary.
    if withOutput && outputVersionClause.test c then
      if c.valid then Decision.ofClause outputVersionClause c
      else .gap {name := "virtualPointer.constructorErrorOverlap", requiresError := true} [outputVersionClause.id]
    else if create.test c then Decision.ofClause create c
    else if seat == .opaque || output == .opaque then .gap {name := "virtualPointer.opaqueBinding"}
    else .gap {name := "virtualPointer.invalidConstructorArguments", requiresError := true}

def rules : Rules Data Op := fun s id receiver action => do
  let .foreign iface := receiver | none
  let w := s.world
  if iface == managerIface then
    match action with
    | .core (.bind _ version) =>
      let c : BindContext := ⟨w, id, version⟩
      return if bindClause.test c then Decision.ofClause bindClause c
        else .gap {name := "virtualPointer.unsupportedManagerVersion", requiresError := true}
    | .protocol (.create seat newId) => return construct w id seat .omitted newId false
    | .protocol (.createWithOutput seat output newId) => return construct w id seat output newId true
    | .core .destroy => return Decision.ofClause destroyManagerClause ⟨w, id⟩
    | _ => return badMethod
  else if iface == pointerIface then
    match action with
    | .core .destroy => return Decision.ofClause destroyPointerClause ⟨w, id⟩
    | .protocol (.pointer req) =>
      let some pointer := w.data.pointers id | return .gap {name := "virtualPointer.unknownPointer"}
      return pointerRequest ⟨w, id, pointer⟩ req
    | _ => return badMethod
  else none

def step := Wayland.step rules

end Wayland.VirtualPointer
