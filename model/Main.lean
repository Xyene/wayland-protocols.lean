import Lean.Data.Json
import Wayland.Model

open Lean Wayland

namespace Replay

def field (j : Json) (k : String) : Json := (j.getObjVal? k).toOption.getD .null
def str (j : Json) : String := j.getStr?.toOption.getD ""
def num (j : Json) : Nat := j.getNat?.toOption.getD 0
def integer (j : Json) : Int := j.getInt?.toOption.getD 0
def nullable (j : Json) : Option Nat := j.getNat?.toOption

def globalObject (iface : String) (version key : Nat) : Object :=
  match iface with
  | "wl_compositor" => .compositor version
  | "wl_seat" => .seat key
  | "xdg_wm_base" => .wm version
  | _ => .foreign iface

def tracked (iface : String) : Bool :=
  ["wl_compositor", "wl_surface", "wl_seat", "xdg_wm_base", "xdg_positioner",
   "xdg_surface", "xdg_toplevel", "xdg_popup"].contains iface

def roleProducer (iface name : String) (args : Array Json) : Option Op := do
  let (surface, role, resource) ← match iface, name with
    | "wl_subcompositor", "get_subsurface" => some (1, "wl_subsurface", some 0)
    | "zwlr_layer_shell_v1", "get_layer_surface" => some (1, "zwlr_layer_surface_v1", some 0)
    | "ext_session_lock_v1", "get_lock_surface" => some (1, "ext_session_lock_surface_v1", some 0)
    | "wl_shell", "get_shell_surface" => some (1, "wl_shell_surface", some 0)
    | "zwp_input_method_v2", "get_input_popup_surface" => some (1, "zwp_input_popup_surface_v2", some 0)
    | "xwayland_shell_v1", "get_xwayland_surface" => some (1, "xwayland_surface_v1", some 0)
    | _, _ => none
  let obj ← nullable args[surface]!
  return .foreignRole obj (resource.map fun i => num args[i]!) role

def toOp (iface name : String) (args : Array Json) (world : World)
    (serials : List (Id × Nat)) (admit : Bool) : Option Op :=
  let a := fun i => num args[i]!
  let i := fun j => integer args[j]!
  let o := fun j => nullable args[j]!
  match iface, name with
  | "wl_compositor", "create_surface" => some (.createSurface (a 0))
  | "xdg_wm_base", "create_positioner" => some (.positioner (a 0))
  | "xdg_wm_base", "get_xdg_surface" => some (.getXdg (a 0) (a 1))
  | "xdg_surface", "get_toplevel" => some (.getTop (a 0))
  | "xdg_surface", "get_popup" => some (.getPopup (a 0) (o 1) (a 2))
  | "xdg_positioner", "set_size" => some (.posSize (i 0) (i 1))
  | "xdg_positioner", "set_anchor_rect" => some (.posAnchor (i 2) (i 3))
  | "xdg_positioner", "set_anchor" | "xdg_positioner", "set_gravity" => some (.posEnum (a 0) 8)
  | "xdg_surface", "ack_configure" => some (.ack (a 0))
  | "xdg_surface", "set_window_geometry" => some (.geometry (i 2) (i 3))
  | "wl_surface", "attach" => some (.attach (o 0).isSome (i 1) (i 2))
  | "wl_surface", "commit" => some .commit
  | "wl_surface", "set_buffer_scale" => some (.scale (i 0))
  | "wl_surface", "set_buffer_transform" => some (.transform (i 0))
  | "xdg_popup", "grab" =>
    let valid := match world.get (a 0) with
      | some (.seat key) => serials.contains (key, a 1)
      | _ => false
    some (.grab (a 0) (a 1) valid admit)
  | "xdg_popup", "reposition" => some (.reposition (a 0) (a 1))
  | "wl_seat", "release" => some .destroy
  | _, "destroy" => if tracked iface then some .destroy else none
  | _, _ => roleProducer iface name args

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

structure Client where
  state : State := initial
  stopped : Bool := false
  owes : List Owed := []
  prediction : Option Prediction := none
  last : Option Source := none
  skipped : List String := [] -- unchecked requests since the last fence
  serials : List (Id × Nat) := []
  syncOps : List Nat := []
  applied : Nat := 0
  matched : Nat := 0
  errorsMatched : Nat := 0
  name : String := ""

def log (c : Client) (kind text : String) : IO Unit :=
  IO.println s!"{kind}\t{c.name}\t{text}"

def subject : Event → Id
  | .configure role _ _ => role
  | .popupDone role => role
  | .repositioned role _ _ => role

def concerns (id : Id) (e : Event) : Bool :=
  subject e == id || match e with
    | .configure _ xdg _ | .repositioned _ xdg _ => xdg == id
    | .popupDone _ => false

def eventStep (d : Owed) (id : Id) (iface name : String) (arg : Nat) : Option (Option Owed) :=
  let advance := some (some {d with stage := d.stage + 1})
  match d.event with
  | .configure role xdg f =>
    if d.stage == 0 && role == id && iface == f && name == "configure" then advance
    else if d.stage == 1 && xdg == id && iface == "xdg_surface" && name == "configure" then some none
    else none
  | .popupDone role => if role == id && iface == "xdg_popup" && name == "popup_done" then some none else none
  | .repositioned role xdg token =>
    if d.stage == 0 && role == id && iface == "xdg_popup" && name == "repositioned" && token == arg then advance
    else if d.stage == 1 && role == id && iface == "xdg_popup" && name == "configure" then advance
    else if d.stage == 2 && xdg == id && iface == "xdg_surface" && name == "configure" then some none
    else none

def enqueue (ls : List Owed) (source : Source) (e : Event) : List Owed :=
  -- “If multiple reposition requests are sent, the compositor may skip
  -- all but the last one.” Replace only a not-yet-started response.
  let keep (d : Owed) := match d.event, e with
    | .repositioned id _ _, .repositioned id' _ _ => id != id' || d.stage != 0
    | _, _ => true
  ls.filter keep ++ [⟨e, source, 0⟩]

-- One observed message can discharge at most one outstanding response.
def payEvent (id : Id) (iface name : String) (arg : Nat) : List Owed → List Owed × Nat
  | [] => ([], 0)
  | due :: rest =>
    match eventStep due id iface name arg with
    | some (some next) => (next :: rest, 0)
    | some none => (rest, 1)
    | none =>
      let (unmatched, paid) := payEvent id iface name arg rest
      (due :: unmatched, paid)

def checkOwed (c : Client) (op : Nat) (obligations : List Owed) : IO Unit := do
  -- Two completed roundtrips give idle-scheduled events a chance to arrive.
  -- They bound the observation and do not imply an XML delivery deadline.
  for d in obligations do
    let after := (c.syncOps.filter (· > d.source.op)).length
    if after >= 2 then
      log c "MISSING_EVENT" s!"{d.source.render}; through sync op={op}; stage={d.stage} {repr d.event}"

def fence (c : Client) (op : Nat) : IO Client := do
  if c.stopped then return c
  if let some p := c.prediction then
    log c "MISSING_ERROR" s!"{p.source.render}; through sync op={op}; expected {(p.fault.map fo).getD "a protocol error (code unspecified)"}"
    return {c with stopped := true}
  return {c with skipped := [], syncOps := op :: c.syncOps}

def connection (c : Client) (j : Json) (admit : Bool) : IO Client := do
  let f := field j
  let op := num (f "op")
  let id := num (f "id")
  let wire := (f "wire").getNat?.toOption.map toString |>.getD "?"
  let iface := str (f "iface")
  let name := str (f "name")
  let args := (f "args").getArr?.toOption.getD #[]
  let tag := str (f "kind")
  let source : Source := ⟨op, s!"{iface}.{name} object={id} wire={wire}"⟩
  if tag == "opaque" then
    let reason := str (f "reason")
    if !c.stopped then
      log c "COVERAGE" s!"op={op} {reason}"
    return {c with stopped := true}
  if tag == "error" then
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
        else if iface == "wl_display" || !tracked iface ||
            p.skippedBefore.any fun x => x.startsWith (iface ++ ".") then
          log c "COVERAGE" s!"earlier unmodeled request failed before {p.source.render}; {detail}"
        else
          log c "WRONG_ERROR" s!"{p.source.render}; expected {(p.fault.map fo).getD "an error"}; {detail}"
      | none =>
        let plausible := c.skipped.any fun x => x.startsWith (iface ++ ".")
        if destroyed || iface == "wl_display" || !tracked iface || plausible then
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
    let arg := num (args[0]?.getD .null)
    let next := match iface, name with
      | "xdg_surface", "configure" => observe c.state (.configure id arg)
      | "xdg_popup", "popup_done" => observe c.state (.popupDone id)
      | _, _ => c.state
    let pressed := num (args[3]?.getD .null) == 1
    let input := match iface, name with
      | "wl_pointer", "button" | "wl_keyboard", "key" => pressed
      | "wl_touch", "down" => true
      | _, _ => false
    let (owes, matched) := payEvent id iface name arg c.owes
    let owes ← if iface == "xdg_popup" && name == "popup_done" then do
      -- A compositor dismissal can end configure obligations. Keep any
      -- comparison already supported by two earlier fences.
      let (cancelled, remaining) := owes.partition (fun due => subject due.event == id)
      checkOwed c op cancelled
      pure remaining
    else pure owes
    let serials := if input then
      ((f "seat").getNat?.toOption.map fun seat => (seat, arg) :: c.serials).getD c.serials
      else c.serials
    return {c with state := next, owes, matched := c.matched + matched, serials}
  if tag != "bind" && tag != "request" then return c
  if c.prediction.isSome then return c -- the model's next response is terminal
  let c := {c with last := some source}
  let destructor := (f "destructor").getBool?.toOption.getD (name == "destroy" || name == "release")
  let key := (f "seat").getNat?.toOption.getD id
  let request := if tag == "bind" then some (.bind (globalObject iface (num (f "version")) key))
    else (toOp iface name args c.state.world c.serials admit).or
      (if destructor && (c.state.world.get id).isSome then some .destroy else none)
  if (iface == "zwlr_layer_surface_v1" && name == "get_popup") then
    log c "COVERAGE" s!"{source.render}; parent supplied by layer-shell, outside the XDG parent projection"
    return {c with stopped := true}
  let roleEffect := str (f "effect") == "surface_role"
  let grantsRole := match name with
    | "set_cursor" => (args[1]?.bind nullable).isSome
    | "start_drag" => (args[2]?.bind nullable).isSome
    | _ => true
  if roleEffect && grantsRole && request.isNone then
    log c "COVERAGE" s!"{source.render}; role assignment outside the projection"
    return {c with stopped := true}
  let some action := request |
    return {c with skipped := (iface ++ "." ++ name) :: c.skipped}
  let world := c.state.world
  -- A projected external constructor may be on an object not being checked
  -- (e.g. a lock object constructed by another unmodeled request).
  let state := match action with
    | .foreignRole .. => if world.fresh id then
        match step c.state ⟨id, iface, .bind (.foreign iface)⟩ with
        | .ok s _ => s
        | _ => c.state
      else c.state
    | _ => c.state
  match step state ⟨id, iface, action⟩ with
  | .ok new events =>
    let remaining ← match action with
      | .destroy => do
        let (cancelled, remaining) := c.owes.partition fun due => concerns id due.event
        checkOwed c op cancelled
        pure remaining
      | _ => pure c.owes
    let owes := events.foldl (fun l e => enqueue l source e) remaining
    return {c with state := new, owes, applied := c.applied + 1}
  | .protocolError fault =>
    let isDestr := destructor && fault.object == id
    return {c with prediction := some ⟨source, some fault, c.skipped, isDestr⟩}
  | .unspecified reason =>
    log c "GAP" s!"{repr reason} {source.render}"
    if reason.requiresError then
      let isDestr := match action with | .destroy => true | _ => false
      return {c with prediction := some ⟨source, none, c.skipped, isDestr⟩}
    return {c with stopped := true}

def replay (lines : String) : IO Unit := do
  let records ← (lines.splitOn "\n" |>.filter (· != "")).mapM fun line =>
    match Json.parse line with
    | .ok j => pure j
    | .error err => throw (IO.userError s!"bad decoder JSON: {err}")
  let mut clients : Std.HashMap String Client := {}
  let mut totals : Nat × Nat × Nat := (0, 0, 0)
  for (j, index) in records.zipIdx do
    let name := str (field j "client")
    let kind := str (field j "kind")
    if kind == "connect" then
      clients := clients.insert name {name}
    else
      let c := (clients.get? name).getD {name}
      let id := num (field j "id")
      -- A popup_done in the immediate response can witness a policy denial.
      -- Stop looking at the first intervening request or completed roundtrip.
      let admit := str (field j "name") != "grab" ||
        !(((records.drop (index + 1)).filter (fun e => str (field e "client") == name)).takeWhile
          (fun e => !(["request", "bind", "sync", "opaque", "error", "disconnect"].contains
            (str (field e "kind"))))).any (fun e =>
              str (field e "kind") == "event" && str (field e "name") == "popup_done" &&
                num (field e "id") == id)
      let next ← connection c j admit
      if kind == "disconnect" then
        totals := (totals.1 + next.applied, totals.2.1 + next.matched, totals.2.2 + next.errorsMatched)
        clients := clients.erase name
      else clients := clients.insert name next
  for (_, c) in clients.toList do
    totals := (totals.1 + c.applied, totals.2.1 + c.matched, totals.2.2 + c.errorsMatched)
  IO.println s!"SUMMARY\trequests={totals.1}\tevent_sequences={totals.2.1}\terrors={totals.2.2}"

end Replay

def main (args : List String) : IO UInt32 := do
  match args with
  | ["--normalized", path] => Replay.replay (← IO.FS.readFile path); return 0
  | [program, rundir] =>
    let decoded ← IO.Process.output {cmd := "/usr/bin/python3", args := #["-I", "../replay-work/decode.py", program, rundir]}
    if decoded.exitCode != 0 then
      IO.eprint decoded.stderr
      return decoded.exitCode
    Replay.replay decoded.stdout
    return 0
  | _ =>
    IO.eprintln "usage: lake exe replay PROG.wlfz RUNDIR (from model/)"
    return 2
