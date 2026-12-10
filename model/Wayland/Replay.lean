import Wayland.Core

open Lean Wayland

namespace Replay

def field (j : Json) (k : String) : Json := (j.getObjVal? k).toOption.getD .null
def str (j : Json) : String := j.getStr?.toOption.getD ""
def num (j : Json) : Nat := j.getNat?.toOption.getD 0
def integer (j : Json) : Int := j.getInt?.toOption.getD 0
def nullable (j : Json) : Option Nat := j.getNat?.toOption

structure Message where
  tag : String
  op : Nat
  object : Id
  interface : String
  name : String
  args : Array Json
  seat : Option Id
  version : Option Nat
  raw : Json
  globalKey : Option Nat := none

def Message.ofJson (j : Json) : Message :=
  let f := field j
  ⟨str (f "kind"), num (f "op"), num (f "id"), str (f "iface"),
   str (f "name"), (f "args").getArr?.toOption.getD #[],
   nullable (f "seat"), nullable (f "version"), j, nullable (f "global")⟩

def Message.arg (m : Message) (i : Nat) : Json := m.args[i]?.getD .null

structure Protocol (σ α : Type) where
  initial : σ
  interfaces : List String
  traceInterfaces : List String := []
  rules : Rules σ α
  decode : State σ → Message → List Message → Option α := fun _ _ _ => none
  lookAhead : Message → Bool := fun _ => false
  beforeRequest : State σ → Message → Option (Decision σ) := fun _ _ => none
  afterRequest : State σ → Message → State σ → State σ := fun _ _ after => after
  observeRequest : World σ → Message → World σ := fun w _ => w
  observe : World σ → Message → World σ := fun w _ => w
  validateEvent : State σ → Message → Option String := fun _ _ => none
  coverage : Message → Option String := fun _ => none
  cancelOn : Message → Event → Bool := fun _ _ => false

-- Integrators register independently typed protocol modules here. Core rules
-- fall through when a module does not handle the action.
def Protocol.product (a : Protocol σ α) (b : Protocol τ β) :
    Protocol (σ × τ) (Sum α β) where
  initial := (a.initial, b.initial)
  interfaces := a.interfaces ++ b.interfaces
  traceInterfaces := a.traceInterfaces ++ b.traceInterfaces
  rules s id obj action :=
    let left op := (a.rules (s.withData s.world.data.1) id obj op).map
      (·.withData fun data => (data, s.world.data.2))
    let right op := (b.rules (s.withData s.world.data.2) id obj op).map
      (·.withData fun data => (s.world.data.1, data))
    match action with
    | .core op => (left (.core op)).or (right (.core op))
    | .protocol (.inl op) => left (.protocol op)
    | .protocol (.inr op) => right (.protocol op)
  decode s msg look :=
    ((a.decode (s.withData s.world.data.1) msg look).map Sum.inl).or
      ((b.decode (s.withData s.world.data.2) msg look).map Sum.inr)
  lookAhead msg := a.lookAhead msg || b.lookAhead msg
  beforeRequest s msg :=
    ((a.beforeRequest (s.withData s.world.data.1) msg).map
      (·.withData fun data => (data, s.world.data.2))).or
    ((b.beforeRequest (s.withData s.world.data.2) msg).map
      (·.withData fun data => (s.world.data.1, data)))
  afterRequest before msg after :=
    let aNext := a.afterRequest (before.withData before.world.data.1) msg
      (after.withData after.world.data.1)
    let bNext := b.afterRequest (before.withData before.world.data.2) msg
      (aNext.withData after.world.data.2)
    bNext.withData (aNext.world.data, bNext.world.data)
  observeRequest w msg :=
    let w₁ := a.observeRequest (w.withData w.data.1) msg
    let w₂ := b.observeRequest (w₁.withData w.data.2) msg
    w₂.withData (w₁.data, w₂.data)
  observe w msg :=
    let w₁ := a.observe (w.withData w.data.1) msg
    let w₂ := b.observe (w₁.withData w.data.2) msg
    w₂.withData (w₁.data, w₂.data)
  validateEvent s msg :=
    (a.validateEvent (s.withData s.world.data.1) msg).or
      (b.validateEvent (s.withData s.world.data.2) msg)
  coverage msg := (a.coverage msg).or (b.coverage msg)
  cancelOn msg event := a.cancelOn msg event || b.cancelOn msg event

def globalObject (m : Message) : Object :=
  match m.interface with
  | "wl_compositor" => .compositor (m.version.getD 0)
  | "wl_seat" => .seat (m.seat.getD m.object)
  | iface => .foreign iface

def Protocol.tracked (p : Protocol σ α) (iface : String) : Bool :=
  ["wl_compositor", "wl_surface", "wl_seat"].contains iface || p.interfaces.contains iface

def roleProducer (iface name : String) (args : Array Json) : Option CoreOp := do
  let role ← match iface, name with
    | "wl_subcompositor", "get_subsurface" => some "wl_subsurface"
    | "zwlr_layer_shell_v1", "get_layer_surface" => some "zwlr_layer_surface_v1"
    | "ext_session_lock_v1", "get_lock_surface" => some "ext_session_lock_surface_v1"
    | "wl_shell", "get_shell_surface" => some "wl_shell_surface"
    | "zwp_input_method_v2", "get_input_popup_surface" => some "zwp_input_popup_surface_v2"
    | "xwayland_shell_v1", "get_xwayland_surface" => some "xwayland_surface_v1"
    | _, _ => none
  let resource ← args[0]?.bind nullable
  let surface ← args[1]?.bind nullable
  return .foreignRole surface (some resource) role

def toCoreOp (m : Message) : Option CoreOp :=
  let a := fun i => num (m.arg i)
  let i := fun j => integer (m.arg j)
  let o := fun j => nullable (m.arg j)
  match m.interface, m.name with
  | "wl_compositor", "create_surface" => some (.createSurface (a 0))
  | "wl_surface", "attach" => some (.attach (o 0).isSome (i 1) (i 2))
  | "wl_surface", "commit" => some .commit
  | "wl_surface", "offset" => some (.offset (i 0) (i 1))
  | "wl_surface", "set_buffer_scale" => some (.scale (i 0))
  | "wl_surface", "set_buffer_transform" => some (.transform (i 0))
  | "wl_seat", "release" => some .destroy
  | iface, name => roleProducer iface name m.args

private def serialKind (m : Message) : Option SerialKind :=
  match m.interface, m.name with
  | "wl_pointer", "enter" => some .pointerEnter
  | "wl_pointer", "leave" => some .pointerLeave
  | "wl_pointer", "button" => match num (m.arg 3) with
    | 0 => some .pointerRelease
    | 1 => some .pointerPress
    | _ => none
  | "wl_keyboard", "enter" => some .keyboardEnter
  | "wl_keyboard", "leave" => some .keyboardLeave
  | "wl_keyboard", "key" => match num (m.arg 3) with
    | 0 => some .keyRelease
    | 1 => some .keyPress
    | _ => none
  | "wl_keyboard", "modifiers" => some .modifiers
  | "wl_touch", "down" => some .touchDown
  | "wl_touch", "up" => some .touchUp
  | _, _ => none

-- The transport supplies observed focus and serial evidence. Policies for
-- freshness, consumption and eligible serial kinds belong to protocol rules.
def inputEvent (s : InputState) (m : Message) : InputState := Id.run do
  let some seat := m.seat | return s
  let serial := num (m.arg 0)
  let s := (serialKind m).elim s fun kind => {s with serials := ⟨seat, serial, kind⟩ :: s.serials}
  if m.interface == "wl_touch" then
    match m.name with
    | "down" =>
      let contact := integer (m.arg 3)
      let surface := nullable (m.arg 2)
      let remaining := s.contacts.filter (·.1 != (seat, contact))
      let contacts := surface.elim remaining (fun id => ((seat, contact), id) :: remaining)
      return {s with contacts, presses := ⟨seat, serial, .touch, surface, some contact⟩ :: s.presses}
    | "up" => return {s with contacts := s.contacts.filter (·.1 != (seat, integer (m.arg 2)))}
    | "cancel" => return {s with contacts := s.contacts.filter (·.1.1 != seat)}
    | _ => return s
  let some kind := (match m.interface with
    | "wl_pointer" => some InputKind.pointer
    | "wl_keyboard" => some InputKind.keyboard
    | _ => none) | return s
  let key := (seat, kind)
  if m.name == "enter" then
    let some surface := nullable (m.arg 1) | return s
    return {s with focus := (key, surface) :: s.focus.filter (·.1 != key)}
  if m.name == "leave" then
    let pointerGrabs := if kind == .pointer then s.pointerGrabs.filter (·.1 != seat) else s.pointerGrabs
    return {s with focus := s.focus.filter (·.1 != key), pointerGrabs}
  -- wl_data_device.start_drag refers to an active implicit grab on its
  -- origin, so retain the first visible press until all held buttons end.
  if m.name == "button" || m.name == "key" then
    let state := num (m.arg 3)
    let press : InputSerial := ⟨seat, serial, kind, s.focused seat kind, none⟩
    let next := if state == 1 then {s with presses := press :: s.presses} else s
    if kind == .pointer && state <= 1 then
      return next.pointerButton seat (num (m.arg 2)) (if state == 1 then some press else none)
    return next
  return s

structure Source where
  op : Nat
  label : String

def Source.render (s : Source) : String := s!"op={s.op} {s.label}"

structure Owed where
  event : Event
  source : Source
  stage : Nat := 0

structure Prediction where
  source : Source
  fault : Option Fault
  skippedBefore : List String := []
  isDestructor : Bool := false

def fo (f : Fault) : String := s!"{f.interface}:{f.code} object={f.object}"

structure Client (σ : Type) where
  state : State σ
  stopped : Bool := false
  owes : List Owed := []
  prediction : Option Prediction := none
  last : Option Source := none
  skipped : List String := [] -- unchecked requests since the last fence
  syncOps : List Nat := []
  applied : Nat := 0
  matched : Nat := 0
  errorsMatched : Nat := 0
  name : String := ""

def log (c : Client σ) (kind text : String) : IO Unit :=
  IO.println s!"{kind}\t{c.name}\t{text}"

def subject (e : Event) : Option Id := e.messages.head?.map (·.object)

def concerns (id : Id) (e : Event) : Bool :=
  e.messages.any (·.object == id)

def eventStep (d : Owed) (msg : Message) : Option (Option Owed) := do
  let pattern ← d.event.messages[d.stage]?
  if pattern.object == msg.object && pattern.interface == msg.interface &&
      pattern.name == msg.name && pattern.arguments.all (fun (i, value) => msg.args[i]? == some value) then
    return if d.stage + 1 == d.event.messages.length then none else some {d with stage := d.stage + 1}
  none

def enqueue (ls : List Owed) (source : Source) (e : Event) : List Owed :=
  -- A protocol may allow a later request to replace an unstarted response.
  let keep (d : Owed) := e.coalesce.isNone || d.event.coalesce != e.coalesce || d.stage != 0
  if e.messages.isEmpty then ls else ls.filter keep ++ [⟨e, source, 0⟩]

-- One observed message can discharge at most one outstanding response.
def payEvent (msg : Message) : List Owed → List Owed × Nat
  | [] => ([], 0)
  | due :: rest =>
    match eventStep due msg with
    | some (some next) => (next :: rest, 0)
    | some none => (rest, 1)
    | none =>
      let (unmatched, paid) := payEvent msg rest
      (due :: unmatched, paid)

def checkOwed (c : Client σ) (op : Nat) (obligations : List Owed) : IO Unit := do
  -- Two completed roundtrips give idle-scheduled events a chance to arrive.
  -- They bound the observation and do not imply an XML delivery deadline.
  for d in obligations do
    let after := (c.syncOps.filter (· > d.source.op)).length
    if after >= 2 then
      let description := if d.event.description.isEmpty then
        String.intercalate " then " (d.event.messages.map fun m => s!"{m.interface}.{m.name} object={m.object}")
        else d.event.description
      log c "MISSING_EVENT" s!"{d.source.render}; through sync op={op}; stage={d.stage} {description}"

def fence (c : Client σ) (op : Nat) : IO (Client σ) := do
  if c.stopped then return c
  if let some p := c.prediction then
    log c "MISSING_ERROR" s!"{p.source.render}; through sync op={op}; expected {(p.fault.map fo).getD "a protocol error (code unspecified)"}"
    return {c with stopped := true}
  return {c with skipped := [], syncOps := op :: c.syncOps}

def connection (p : Protocol σ α) (c : Client σ) (m : Message)
    (look : List Message) : IO (Client σ) := do
  let f := field m.raw
  let op := m.op
  let id := m.object
  let wire := (nullable (f "wire")).map toString |>.getD "?"
  let iface := m.interface
  let name := m.name
  let tag := m.tag
  let source : Source := ⟨op, s!"{iface}.{name} object={id} wire={wire}"⟩
  if tag == "opaque" then
    let reason := str (f "reason")
    if !c.stopped then
      log c "COVERAGE" s!"op={op} {reason}"
    return {c with stopped := true}
  if tag == "error" then
    let tracked := p.tracked iface
    let actual : Fault := ⟨id, iface, num (f "code")⟩
    let destroyed := (f "destroyed").getBool?.toOption.getD false
    let detail := s!"op={op} saw {fo actual} wire={wire}; last={(c.last.map Source.render).getD "none"}"
    if !c.stopped then
      match c.prediction with
      | some p =>
        if destroyed then
          if p.isDestructor && p.fault.all (·.code == actual.code) then
            log c "WEAK_ERROR" s!"{p.source.render}; error code matched but reporting object unavailable; {detail}"
            return {c with stopped := true, errorsMatched := c.errorsMatched + 1}
          else if p.isDestructor then
            log c "WRONG_ERROR" s!"{p.source.render}; expected {(p.fault.map fo).getD "an error"}; {detail}"
          else
            log c "COVERAGE" s!"error on client-destroyed object not attributable to modeled rule; {detail}"
        else if p.fault.all (· == actual) then
          return {c with stopped := true, errorsMatched := c.errorsMatched + 1}
        else if iface == "wl_display" || !tracked ||
            p.skippedBefore.any fun x => x.startsWith (iface ++ ".") then
          log c "COVERAGE" s!"earlier unmodeled request failed before {p.source.render}; {detail}"
        else
          log c "WRONG_ERROR" s!"{p.source.render}; expected {(p.fault.map fo).getD "an error"}; {detail}"
      | none =>
        let plausible := c.skipped.any fun x => x.startsWith (iface ++ ".")
        if destroyed || iface == "wl_display" || !tracked || plausible then
          log c "COVERAGE" s!"error not attributable to modeled rule; {detail}"
        else
          log c "EXTRA_ERROR" detail
    return {c with stopped := true}
  if c.stopped then return c
  if tag == "sync" then return ← fence c op
  if tag == "disconnect" then
    checkOwed c op c.owes
    return c
  if tag == "event" then
    if c.state.world.dead.contains id then
      log c "RETIRED_EVENT" s!"{source.render}; delivery order, not necessarily send order"
      return c
    if let some problem := p.validateEvent c.state m then
      log c "EVENT_VIOLATION" s!"{source.render}; {problem}"
      return {c with stopped := true}
    let (owes, matched) := payEvent m c.owes
    let (cancelled, remaining) := owes.partition (fun due => p.cancelOn m due.event)
    checkOwed c op cancelled
    let world := p.observe c.state.world m
    let next := {c.state with world, input := (inputEvent c.state.input m).retainFocus world}
    return {c with state := next, owes := remaining, matched := c.matched + matched}
  if tag != "bind" && tag != "request" then return c
  if c.prediction.isSome then return c -- the model's next response is terminal
  let c := {c with last := some source}
  let destructor := (f "destructor").getBool?.toOption.getD (name == "destroy" || name == "release")
  let fallback : Option (Action α) :=
    if destructor && (p.tracked iface || (c.state.world.get id).isSome)
    then some (.core .destroy) else none
  let request : Option (Action α) :=
    if tag == "bind" then some (.core (.bind (globalObject m) (m.version.getD 0)))
    else ((p.decode c.state m look).map Action.protocol).or (((toCoreOp m).map Action.core).or fallback)
  if request.isNone then
    if let some reason := p.coverage m then
      log c "COVERAGE" s!"{source.render}; {reason}"
      return {c with stopped := true}
  let roleEffect := str (f "effect") == "surface_role"
  let grantsRole := match name with
    | "set_cursor" => (nullable (m.arg 1)).isSome
    | "start_drag" => (nullable (m.arg 2)).isSome
    | _ => true
  if roleEffect && grantsRole && request.isNone then
    log c "COVERAGE" s!"{source.render}; role assignment outside the projection"
    return {c with stopped := true}
  let some action := request |
    return {c with
      skipped := (iface ++ "." ++ name) :: c.skipped
      state := {c.state with world := p.observeRequest c.state.world m}}
  let world := c.state.world
  -- A projected external constructor may be on an object not being checked
  -- (e.g. a lock object constructed by another unmodeled request).
  let state := match action with
    | .core (.foreignRole ..) => if world.fresh id then
        match step p.rules c.state ⟨id, iface, .core (.bind (.foreign iface) 0)⟩ with
        | .ok s _ => s
        | _ => c.state
      else c.state
    | _ => c.state
  let guardedRules s id obj action := match p.beforeRequest s m with
    | some (.reject f) => some (.reject f)
    | some (.gap g) => some (.gap g)
    | _ => p.rules s id obj action
  match step guardedRules state ⟨id, iface, action⟩ with
  | .ok new events =>
    let remaining ← if destructor then do
      let (cancelled, remaining) := c.owes.partition fun due => concerns id due.event
      checkOwed c op cancelled
      pure remaining
    else pure c.owes
    let owes := events.foldl (fun l e => enqueue l source e) remaining
    let new := match action, new.world.surface id with
      | .core (.attach ..), some wl =>
        {new with world := new.world.put id (.surface {wl with pendingBufferId := nullable (m.arg 0)})}
      | _, _ => new
    let next := p.afterRequest state m new
    let world := p.observeRequest next.world m
    let next := {next with world, input := next.input.retainFocus world}
    return {c with state := next, owes, applied := c.applied + 1}
  | .protocolError fault =>
    let isDestr := destructor && fault.object == id
    return {c with prediction := some ⟨source, some fault, c.skipped, isDestr⟩}
  | .unspecified reason =>
    log c "GAP" s!"{reason.name} {source.render}"
    if reason.requiresError then
      return {c with prediction := some ⟨source, none, c.skipped, destructor⟩}
    return {c with stopped := true}

def replay (p : Protocol σ α) (lines : String) : IO Unit := do
  let records ← (lines.splitOn "\n" |>.filter (· != "")).mapM fun line =>
    match Json.parse line with
    | .ok j => pure (Message.ofJson j)
    | .error err => throw (IO.userError s!"bad decoder JSON: {err}")
  let mut clients : Std.HashMap String (Client σ) := {}
  let mut totals : Nat × Nat × Nat := (0, 0, 0)
  for (j, index) in records.zipIdx do
    let name := str (field j.raw "client")
    let kind := j.tag
    let fresh : Client σ := {name, state := initial p.initial}
    if kind == "connect" then
      clients := clients.insert name fresh
    else
      let c := (clients.get? name).getD fresh
      let look := if p.lookAhead j then
        ((records.drop (index + 1)).filter (fun e => str (field e.raw "client") == name)).takeWhile
          (fun e => !(["request", "bind", "sync", "opaque", "error", "disconnect"].contains e.tag))
        else []
      let next ← connection p c j look
      if kind == "disconnect" then
        totals := (totals.1 + next.applied, totals.2.1 + next.matched, totals.2.2 + next.errorsMatched)
        clients := clients.erase name
      else clients := clients.insert name next
  for (_, c) in clients.toList do
    totals := (totals.1 + c.applied, totals.2.1 + c.matched, totals.2.2 + c.errorsMatched)
  IO.println s!"SUMMARY\trequests={totals.1}\tevent_sequences={totals.2.1}\terrors={totals.2.2}"

def run (p : Protocol σ α) (args : List String) : IO UInt32 := do
  let interfaces := p.interfaces ++ p.traceInterfaces
  match args with
  | ["--interfaces"] =>
    for iface in interfaces do IO.println iface
    return 0
  | ["--normalized", "-"] => replay p (← (← IO.getStdin).readToEnd); return 0
  | ["--normalized", path] => replay p (← IO.FS.readFile path); return 0
  | [program, rundir] =>
    let selected := interfaces.flatMap fun iface => ["--interface", iface]
    let decoded ← IO.Process.output {
      cmd := "/usr/bin/python3",
      args := (#["-I", "../replay-work/decode.py", program, rundir] ++ selected.toArray)}
    if decoded.exitCode != 0 then
      IO.eprint decoded.stderr
      return decoded.exitCode
    replay p decoded.stdout
    return 0
  | _ =>
    IO.eprintln "usage: lake exe replay PROG.wlfz RUNDIR (from model/)"
    return 2

end Replay
