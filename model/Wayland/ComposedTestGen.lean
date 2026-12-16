import Wayland.Combined
import Wayland.ConformanceReplay
import Wayland.TestGen

open Lean Replay
open Wayland.Conformance Wayland.ConformanceReplay

namespace Wayland.ComposedTestGen

private abbrev Protocol.Data (_ : Protocol σ α) := σ

abbrev ModelState := State (Protocol.Data Combined.protocol)

def initial : ModelState := Wayland.initial Combined.protocol.initial

def xdgView (state : ModelState) : XdgShell.XState :=
  state.withData state.world.data.1

def xdgDecision (state : ModelState) (request : Request XdgShell.Op) :
    Decision (Protocol.Data Combined.protocol) :=
  let action := match request.action with
    | .core op => .core op
    | .protocol op => .protocol (.inl op)
  decideRequest Combined.protocol.rules state ⟨request.object, request.interface, action⟩

def xdgStep (state : ModelState) (request : Request XdgShell.Op) :=
  resolve state (xdgDecision state request)

def runXdgRequests : ModelState → List (Request XdgShell.Op) → Option ModelState
  | state, [] => some state
  | state, request :: rest =>
    match xdgStep state request with
    | .ok next _ => runXdgRequests next rest
    | _ => none

structure Command where
  wire : String
  uses : List Id
  required : Bool
  observations : List Message

def Command.ofJson (json : Json) : Command :=
  ⟨str (field json "wire"),
    ((field json "uses").getArr?.toOption.getD #[]).toList.map num,
    (field json "required").getBool?.toOption.getD false, ((field json "observations").getArr?.toOption.getD #[]).toList.map
    Message.ofJson⟩

private def Command.steps (p : Protocol σ α) (command : Command) (start : Session σ)
    (formats : List Nat := []) :
    List (List Segment × Session σ) :=
  if !command.uses.all (fun id => (start.state.world.get id).isSome) then []
  else (indexTrace p command.observations formats).foldl (fun paths obs =>
    (paths.flatMap fun (earlier, state) =>
      ((machine p).expand state obs).edges.map fun (segment, next) =>
        (earlier ++ [segment], next)).take 128)
    [([], start)]

private def clauses : Move → List String
  | .process _ _ _ _ ids | .observe _ _ ids => ids
  | _ => []

private def reaches (ident : String) (ops : List Nat) (segments : List Segment) : Bool :=
  segments.any fun segment => segment.moves.any fun move =>
    match move with
    | .process op .. | .observe op .. => ops.contains op && (clauses move).contains ident
    | _ => false

private structure SearchState (σ : Type) where
  session : Session σ
  nextIndex : Nat
  formats : List Nat

private def Command.receiver (command : Command) : Id :=
  command.observations.head?.map (·.object) |>.getD 0

private def retired (candidates : List Command) (state : Session σ) : Bool :=
  candidates.all fun cmd => (state.state.world.get cmd.receiver).isNone

-- Each cleanup step checks and retires a currently live receiver.
private def cleanup (p : Protocol σ α) (candidates : List Command) :
    Nat → Session σ → Option (List Command)
  | 0, state => if retired candidates state then some [] else none
  | budget + 1, state =>
    let live := candidates.filter fun cmd => (state.state.world.get cmd.receiver).isSome
    if live.isEmpty then some []
    else live.findSome? fun cmd => (cmd.steps p state).findSome? fun (_, next) =>
      if (next.state.world.get cmd.receiver).isNone then
        (cleanup p candidates budget next).map (cmd :: ·)
      else none

-- The finite domain consists of subsequences of the declared setup, in wire
-- order, followed by the target. Observations travel with their command.
private def expand (p : Protocol σ α) (setup : Array Command) (target : Command)
    (destructors : List Command) (state : SearchState σ) : List (TestGen.Edge (SearchState σ) Command) :=
  let remaining := setup.toList.drop state.nextIndex
  let firstRequired := remaining.findIdx? (·.required)
  let last := if firstRequired.isSome then [] else
    (target.steps p state.session state.formats).filterMap fun (segments, next) =>
      if next.errored || (cleanup p destructors destructors.length next).isSome then
        some ⟨target, none, segments.flatMap fun segment => segment.moves.flatMap clauses⟩
      else none
  let selectable := firstRequired.elim remaining (fun index => remaining.take (index + 1))
  last ++ (selectable.zipIdx.flatMap fun (command, offset) =>
    (command.steps p state.session state.formats).map fun (_, next) =>
      let seen := command.observations.foldl (recordFormat p) state.formats
      ⟨command, some ⟨next, state.nextIndex + offset + 1, seen⟩, []⟩)

private def observations (p : Protocol σ α) (commands : List Command) : List Observation :=
  indexTrace p (commands.flatMap (·.observations)) []

def verify (p : Protocol σ α) (commands : List Command) : Bool :=
  match check (machine p) 128 (observations p commands) with
  | .consistent _ => true
  | _ => false

theorem verify_sound (accepted : verify p commands = true) :
    ExplainsPrefix (machine p) (observations p commands) := by
  unfold verify at accepted
  split at accepted
  · apply witness_sound
    assumption
  · contradiction

#print axioms verify_sound

private def verifiedTarget (p : Protocol σ α) (commands : List Command)
    (ident : String) (target : Command) (destructors : List Command) : Bool :=
  ((frontierAfter (machine p) 128 (observations p commands)).edges).any fun (segments, state) =>
    reaches ident (target.observations.map (·.op)) segments &&
      (state.errored || retired destructors state)

private theorem verifiedTarget_sound
    (accepted : verifiedTarget p commands ident target destructors = true) :
    ∃ segments state, SpecRun (machine p) (machine p).initial segments state ∧
      ObservedPrefix (machine p) segments (observations p commands) ∧
      reaches ident (target.observations.map (·.op)) segments = true ∧
      (state.errored || retired destructors state) = true := by
  obtain ⟨⟨segments, state⟩, member, checks⟩ := List.any_eq_true.mp accepted
  obtain ⟨run, observed⟩ := frontier_sound (machine p) 128 (observations p commands) member
  obtain ⟨reached, finished⟩ := Bool.and_eq_true_iff.mp checks
  exact ⟨segments, state, run, observed, reached, finished⟩

#print axioms verifiedTarget_sound

private def result (p : Protocol σ α) (request : Json) : Json := Id.run do
  let ident := str (field request "clause")
  let connect := Command.ofJson (field request "connect")
  let target := Command.ofJson (field request "target")
  let commands key := ((field request key).getArr?.toOption.getD #[]).map Command.ofJson
  let base := [("protocol", field request "protocol"), ("clause", toJson ident)]
  let fail reason := Json.mkObj (base ++ [("status", toJson (reason : String))])
  let [(_, initial)] := connect.steps p (machine p).initial | return fail "invalid connection"
  let setup := commands "setup"
  let cleanupCandidates := (commands "cleanup").toList
  let search := TestGen.shortest ⟨initial, 0, connect.observations.foldl (recordFormat p) []⟩ (expand p setup target cleanupCandidates)
    ident (setup.size + 1) 4096
  let .found selected visited := search | return fail (match search with
    | .unreachable _ => "finite candidate domain exhausted"
    | .depthExhausted _ => "depth bound"
    | .nodeBound _ => "node bound"
    | .found .. => "")
  let full := connect :: selected
  let endings := (frontierAfter (machine p) 128 (observations p full)).edges
  let some ending := endings.findSome? fun (segments, state) => do
    if !reaches ident (target.observations.map (·.op)) segments then none
    else
      let ending ← if state.errored then some [] else cleanup p cleanupCandidates cleanupCandidates.length state
      if verifiedTarget p (full ++ ending) ident target cleanupCandidates then some ending else none
    | return fail "no checked teardown"
  return Json.mkObj (base ++ [
    ("status", toJson "verified"), ("visited", toJson visited),
    ("setup", toJson (full.dropLast.map (·.wire))),
    ("target", toJson target.wire), ("cleanup", toJson (ending.map (·.wire)))])

def run : IO Unit := do
  let input ← IO.getStdin
  let mut line ← input.getLine
  while !line.isEmpty do
    match Json.parse line with
    | .ok request => IO.println (result Combined.protocol request).compress
    | .error reason => throw (IO.userError reason)
    line ← input.getLine

end Wayland.ComposedTestGen
