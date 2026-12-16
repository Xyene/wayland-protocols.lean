import Wayland.Replay
import Wayland.ReplaySchedule
import Wayland.Proto.ShmBuffer

open Lean Wayland Replay

namespace Wayland.ConformanceReplay

open Conformance

-- Client send operations add requests to this FIFO. The server processes
-- them separately from the client-side delivery of their effects.
structure Session (Data : Type) where
  state : State Data
  queued : List Message := []
  pending : List Owed := []
  terminal : Option (Option Fault) := none
  terminalInterfaces : List String := []
  errored : Bool := false

inductive ProcessResult where
  | accepted | rejected (fault : Fault) | gap (name : String)
  deriving Repr

inductive Move where
  | enqueue (operation : Nat)
  | process (operation alternative : Nat) (superseded : List Nat)
      (result : ProcessResult) (clauses : List String)
  | observe (operation : Nat) (response : Option Nat) (clauses : List String)
  | fence (operation : Nat)
  | error (operation : Nat) (fullyAttributed : Bool)
  | environment (operation : Nat)
  | inert (operation : Nat)
  deriving Repr

-- Format delivery is positive evidence at *processing* time, not at
-- enqueue time. It depends only on the observed prefix, not on which
-- requests have been processed. Never read this index from the input.
structure Observation extends Message where
  formats : List Nat := []
  hold : Bool := false

local instance : Coe Observation Message := ⟨Observation.toMessage⟩

private def formatValue (p : Protocol σ α) (m : Message) : Option Nat := do
  guard (m.tag == "event" && m.interface == ShmBuffer.managerInterface &&
    m.name == "format" && p.tracked m.interface)
  nullable (m.arg 0)

def recordFormat (p : Protocol σ α) (seen : List Nat) (m : Message) : List Nat :=
  (formatValue p m).elim seen (· :: seen)

def indexTrace (p : Protocol σ α) : List Message → List Nat → List Observation
  | [], _ => []
  | m :: ms, seen => ⟨m, seen, false⟩ :: indexTrace p ms (recordFormat p seen m)

structure Segment where
  record : Observation
  moves : List Move

private def known (m : Message) (name : String) (byDefault : Bool) : Bool :=
  (field (field m.raw "known") name).getBool?.toOption.getD byDefault

private def label (m : Message) : String :=
  s!"{m.interface}.{m.name} object={m.object}"

private def partialAt (m : Message) (reason : String) : String :=
  s!"op={m.op}: {reason}"

private def optFault (m : Message) (fault : Fault) : Bool :=
  let retired := (field m.raw "destroyed").getBool?.toOption.getD false
  (!known m "id" (!retired && m.object != 0) || m.object == fault.object) &&
    (!known m "iface" (m.interface != "?") || m.interface == fault.interface) &&
    (!known m "code" true || num (field m.raw "code") == fault.code)

private def fullyAttributed (m : Message) : Bool :=
  let retired := (field m.raw "destroyed").getBool?.toOption.getD false
  known m "id" (!retired && m.object != 0) && known m "iface" (m.interface != "?") &&
    known m "code" true

private def isDestructor (m : Message) : Bool :=
  (field m.raw "destructor").getBool?.toOption.getD
    (m.name == "destroy" || m.name == "release")

private def inertRequest (m : Message) : Bool :=
  match m.interface, m.name with
  | "wl_surface", "damage" | "wl_surface", "damage_buffer"
  | "wl_surface", "frame"
  | "wl_shm", "create_pool" | "wl_shm_pool", "create_buffer"
  | "wl_shm_pool", "destroy" | "wl_shm_pool", "resize" | "wl_buffer", "destroy"
  | "xdg_wm_base", "pong" | "xdg_toplevel", "set_title" | "xdg_toplevel", "set_app_id" => true
  | _, _ => false

private def actions (p : Protocol σ α) (s : State σ) (m : Message) : List (Action α) :=
  if m.tag == "bind" || (m.tag == "unprojected" && str (field m.raw "command") == "bind") then
    [.core (.bind (globalObject m) (m.version.getD 0))]
  else
    let choices := p.decodeChoices s m
    if !choices.isEmpty then choices.map Action.protocol
    else
      let destructor : Option (Action α) :=
        if isDestructor m && p.tracked m.interface then some (.core .destroy) else none
      let core := match toCoreOp m with
        | some (.foreignRole ..) => none
        | other => other.map Action.core
      ((p.decode s m []).map Action.protocol |>.or (core.or destructor)).toList

private def merge (a b : Expansion α σ) : Expansion α σ :=
  let edges := a.edges ++ b.edges
  if edges.length > 128 then
    ⟨edges.take 128, some "local search cap"⟩
  else ⟨edges, a.problem.or b.problem⟩

private def appendResults (xs : List α) (f : α → Expansion β σ) : Expansion β σ :=
  xs.foldl (fun acc x => merge acc (f x)) {edges := []}

-- A response that has begun sending cannot be superseded. An unstarted
-- response may be kept, or superseded by a later request with the same key.
private def successors (source : Source) (earlier : List Owed) (e : Event) :
    List (List Nat × List Owed) :=
  if e.messages.isEmpty then [([], earlier)]
  else
    let keep := ([], earlier ++ [⟨e, source, 0⟩])
    let supersedable (d : Owed) := e.coalesce.isSome && d.event.coalesce == e.coalesce && d.stage == 0
    let (old, retained) := earlier.partition supersedable
    if old.isEmpty then [keep]
    else [keep, (old.map (·.source.op), retained ++ [⟨e, source, 0⟩])]

private def processOne (p : Protocol σ α) (s : Session σ) (m : Message) :
    Expansion Move (Session σ) :=
  let opts := actions p s.state m
  if opts.isEmpty then
    if inertRequest m then
      let world := p.observeRequest s.state.world m
      let clauses := p.observeRequestClauses s.state.world m
      {edges := [(.process m.op 0 [] .accepted clauses, {s with state := {s.state with world}})]}
    else ⟨[], some (partialAt m ((p.coverage m).getD s!"unsupported request {label m}"))⟩
  else appendResults opts.zipIdx fun (action, choice) =>
    let decision := requestDecision p s.state m action
    match resolve s.state decision with
    | .ok next events =>
      let (state, observedClauses) := finishRequestTagged p s.state m action next
      let source := ⟨m.op, label m⟩
      let pending := s.pending.filter fun d =>
        !(isDestructor m && concerns m.object d.event) &&
          !p.cancelAfterRequest s.state m state d.event
      let variants := events.foldl (fun prev event =>
        prev.flatMap (fun (history, past) =>
          (successors source past event).map fun (dropped, added) => (history ++ dropped, added)))
        [([], pending)]
      {edges := variants.map fun (dropped, pending) =>
        (.process m.op choice dropped .accepted (decision.clauses ++ observedClauses),
          {s with state, pending})}
    | .protocolError error =>
      {edges := [(.process m.op choice [] (.rejected error) decision.clauses,
        {s with terminal := some (some error)})]}
    | .unspecified reason =>
      if reason.requiresError then
        {edges := [(.process m.op choice [] (.gap reason.name) decision.clauses,
          {s with terminal := some none, terminalInterfaces := p.gapErrorInterfaces reason})]}
      else ⟨[], some (partialAt m reason.name)⟩

-- Core evidence: wayland/wayland.xml, wl_shm_pool,
-- request/create_buffer: “The format is the pixel format of the buffer and
-- must be one of those advertised through the wl_shm.format event.”
-- Only the negative assumption is contradicted by a delivery. Test the
-- selected clause even in a legacy or multiple-fault error. Absence of
-- delivery never rules out the advertised alternative.
private def excludedFormat (req : Message) (move : Move) : Option Nat := do
  guard (req.interface == ShmBuffer.poolInterface && req.name == "create_buffer")
  let .process _ _ _ _ ids := move | none
  guard (ids.contains ShmBuffer.invalidBufferFormat.id)
  nullable (req.arg 5)

private def nextRequest (p : Protocol σ α) (m : Observation) (s : Session σ) :
    Expansion Move (Session σ) :=
  if m.hold then {edges := []} else
  match s.queued, s.terminal with
  | req :: tail, none =>
    let choices := processOne p {s with queued := tail} req
    {choices with edges := choices.edges.filter fun e =>
      !(excludedFormat req e.1).any m.formats.contains}
  | _, _ => {edges := []}

private def canDeliver (m : Message) (s : Session σ) : Bool :=
  m.tag != "sync" || s.queued.isEmpty

private def pay (m : Message) : List Owed → List (Nat × List Owed)
  | [] => []
  | owed :: rest =>
    let later := (pay m rest).map fun (i, pending) => (i + 1, owed :: pending)
    match eventStep owed m with
    | some after => (0, after.toList ++ rest) :: later
    | none => later

private def receive (p : Protocol σ α) (s : Session σ) (m : Message) :
    Expansion Move (Session σ) :=
  if s.errored then {edges := []}
  else if s.state.world.dead.contains m.object then
    ⟨[], some (partialAt m "delivery timing after object retirement")⟩
  else if p.tracked m.interface &&
      !s.state.world.liveRecipient ⟨m.object, m.interface, m.name, []⟩ then
    {edges := []}
  else if p.refuteEvent s.state m then {edges := []}
  else if let some reason := p.validateEvent s.state m then
    ⟨[], some (partialAt m reason)⟩
  else
    let before := observeCoreEvent s.state.world m
    let world := p.observe before m
    let clauses := p.observeClauses before m
    let state := {s.state with world, input := (inputEvent s.state.input m).retainFocus world}
    let assignments := (pay m s.pending).map fun (i, remaining) => (some i, remaining)
    -- A non-reactive popup can configure at setup or after a repositioned
    -- reply. Reactive positioner changes end coverage before this point.
    let required := m.interface == "xdg_popup" && ["repositioned", "configure"].contains m.name
    let alternatives := if required then assignments else (none, s.pending) :: assignments
    {edges := alternatives.map fun (used, remaining) =>
      let pending := remaining.filter (!p.cancelOn m ·.event)
      (.observe m.op used clauses, {s with state, pending})}

private theorem receiveRequiresLiveRecipient (p : Protocol σ α) (s : Session σ) (m : Message)
    (tracked : p.tracked m.interface = true)
    (covered : (move, next) ∈ (receive p s m).edges) :
    s.state.world.liveRecipient ⟨m.object, m.interface, m.name, []⟩ = true := by
  cases live : s.state.world.liveRecipient ⟨m.object, m.interface, m.name, []⟩
  · by_cases errored : s.errored = true
    · simp [receive, errored] at covered
    · by_cases retired : m.object ∈ s.state.world.dead <;>
        simp [receive, errored, retired, tracked, live] at covered
  · rfl

#print axioms receiveRequiresLiveRecipient

-- These deliveries have no state or response-obligation effect in the
-- current projection. Their presence does not order a modeled transition.
private def projectedOutput (p : Protocol σ α) (m : Message) : Bool :=
  match m.interface, m.name with
  | "wl_shm", "format" => !p.tracked m.interface
  | "wl_registry", "global" => !p.registryGlobals.contains (str (m.arg 1))
  | "xdg_wm_base", "ping"
  | "wl_surface", "preferred_buffer_scale" | "wl_surface", "preferred_buffer_transform"
  | "xdg_toplevel", "configure_bounds" | "xdg_toplevel", "wm_capabilities" => true
  | _, _ => false

private def confirmed (m : Message) : Bool :=
  (field m.raw "processing_confirmed").getBool?.toOption != some false

private def scheduled (p : Protocol σ α) (m : Message) : Bool :=
  (m.tag == "sync" && confirmed m) || m.tag == "error" || (m.tag == "event" && !projectedOutput p m)

-- A format neither discharges a response nor changes another protocol's
-- state. Keep the same lifetime checks as receive; its only effect is
-- indexed by indexTrace, including after the manager is released.
private def advertise (s : Session σ) (id op : Nat) : Expansion Move (Session σ) :=
  if s.errored then {edges := []}
  else if s.state.world.dead.contains id then
    ⟨[], some s!"op={op}: delivery timing after object retirement"⟩
  else if s.state.world.liveRecipient ⟨id, ShmBuffer.managerInterface, "format", []⟩ then
    {edges := [(.observe op none [ShmBuffer.observeFormat.id], s)]}
  else {edges := []}

private def output (p : Protocol σ α) (s : Session σ) (m : Message) :
    Expansion Move (Session σ) :=
  match m.tag with
  | "event" => if (formatValue p m).isSome then advertise s m.object m.op else receive p s m
  | "sync" =>
    if s.terminal.isNone then {edges := [(.fence m.op, s)]}
    else {edges := []}
  | _ =>
    match s.terminal with
    | some expected =>
      let allowed := s.terminalInterfaces
      let scopeMatches := allowed.isEmpty || !known m "iface" (m.interface != "?") || allowed.contains m.interface
      if !s.errored && expected.all (optFault m) && scopeMatches then
        {edges := [(.error m.op (fullyAttributed m), {s with errored := true})]}
      else {edges := []}
    | none =>
      if known m "iface" (m.interface != "?") && !(p.tracked m.interface) then
        ⟨[], some (partialAt m s!"error outside modeled interfaces: {m.interface}")⟩
      else {edges := []}

private def transport (p : Protocol σ α) (s : Session σ) (m : Message) :
    Expansion (List Move) (Session σ) :=
  match m.tag with
  | "opaque" => ⟨[], some (partialAt m (str (field m.raw "reason")))⟩
  | "bind" | "request" | "unprojected" =>
    if (field m.raw "sent").getBool?.toOption == some false then
      {edges := [([.inert m.op], s)]}
    else {edges := [([.enqueue m.op], {s with queued := s.queued ++ [m]})]}
  | "environment" => {edges := [([.environment m.op], s)]}
  | "connect" =>
    let state := {s.state with world := observeConnect s.state.world m}
    {edges := [([.inert m.op], {s with state})]}
  | "disconnect" | "skipped" => {edges := [([.inert m.op], s)]}
  | "event" =>
    -- Capabilities provide ordered delivery evidence, not an extra cut in
    -- request processing. The normalized event already identifies the role
    -- incarnation. XDG checks it when that incarnation's base configures:
    -- “Compositors must send this event once before the first
    -- xdg_surface.configure event.” No response debt is paid here.
    if m.interface == "xdg_toplevel" && m.name == "wm_capabilities" && p.tracked m.interface then
      let state := {s.state with world := p.observe s.state.world m}
      {edges := [([.inert m.op], {s with state})]}
    else {edges := [([.inert m.op], s)]}
  | "sync" => ⟨[], some (partialAt m "roundtrip processing unconfirmed")⟩
  | kind => ⟨[], some (partialAt m s!"unsupported record kind {kind}")⟩

private def allows (options : Expansion α σ) (move : α) (target : σ) : Prop :=
  (move, target) ∈ options.edges ∨ options.problem.isSome

-- Unsupported observations allow unknown continuations in the projection.
-- A covered output follows a relation of hidden FIFO processing steps.
private def localStep (p : Protocol σ α) (s : Session σ) (m : Observation)
    (moves : List Move) (target : Session σ) : Prop :=
  if scheduled p m then
    ∃ internal mid last,
      Schedule.Run (nextRequest p m) (canDeliver m) s internal mid ∧
      allows (output p mid m) last target ∧ moves = internal ++ [last]
  else allows (transport p s m) moves target

private def cover (p : Protocol σ α) (s : Session σ) (m : Observation) :
    Expansion (List Move) (Session σ) :=
  if scheduled p m then
    let schedule := Schedule.scan (nextRequest p m) (canDeliver m) 64 s
    {edges := schedule.edges.flatMap fun (internal, server) =>
       (output p server m).edges.map fun (last, target) => (internal ++ [last], target)
     problem := schedule.problem.or (schedule.edges.findSome? (fun item => (output p item.2 m).problem))}
  else transport p s m

-- Positive certificates cannot appeal to either of the open-world cases
-- in localStep (Run.unknown or allows via a problem). The depth bound is
-- per observation, not a bound on the length of the recorded connection.
def SupportedStep (p : Protocol σ α) (s : Session σ) (m : Observation)
    (moves : List Move) (target : Session σ) : Prop :=
  if scheduled p m then
    ∃ internal mid last,
      Schedule.Known (nextRequest p m) (canDeliver m) s internal mid ∧
      internal.length ≤ 64 ∧ (last, target) ∈ (output p mid m).edges ∧ moves = internal ++ [last]
  else (moves, target) ∈ (transport p s m).edges

inductive SupportedRun (p : Protocol σ α) :
    Session σ → List Segment → List Observation → Session σ → Prop where
  | empty : SupportedRun p s [] [] s
  | step : SupportedStep p s m moves t → SupportedRun p t rest trace u →
    SupportedRun p s (⟨m, moves⟩ :: rest) (m :: trace) u

private theorem cover_supported (h : (moves, target) ∈ (cover p s m).edges) :
    SupportedStep p s m moves target := by
  by_cases obs : scheduled p m = true
  · simp only [cover, SupportedStep, obs, ite_true, List.mem_flatMap, List.mem_map] at h ⊢
    obtain ⟨⟨prefixMoves, mid⟩, sched, ⟨last, finish⟩, actual, eq⟩ := h
    cases eq
    obtain ⟨steps, bound⟩ := Schedule.scan_known sched
    exact ⟨prefixMoves, mid, last, steps, bound, actual, rfl⟩
  · simpa [cover, SupportedStep, obs] using h

private theorem cover_sound (h : (moves, target) ∈ (cover p s m).edges) :
    localStep p s m moves target := by
  have positive := cover_supported h
  unfold SupportedStep at positive
  unfold localStep
  split at positive <;> rename_i obs
  · rw [ite_eq_left obs]
    obtain ⟨internal, mid, last, steps, _, actual, eq⟩ := positive
    exact ⟨internal, mid, last, steps.run, .inl actual, eq⟩
  · rw [ite_eq_right obs]
    exact .inl positive

private theorem cover_complete (complete : (cover p s m).problem = none)
    (legal : localStep p s m moves target) : (moves, target) ∈ (cover p s m).edges := by
  by_cases obs : scheduled p m = true
  · simp only [cover, localStep, obs, ite_true, List.mem_flatMap, List.mem_map,
      Option.or_eq_none_iff, List.findSome?_eq_none_iff] at complete legal ⊢
    obtain ⟨prefixMoves, mid, last, run, final, rfl⟩ := legal
    have item := Schedule.scan_complete complete.1 run
    rcases final with actual | unknown
    · exact ⟨(prefixMoves, mid), item, (last, target), actual, rfl⟩
    · have eq := complete.2 (prefixMoves, mid) item
      simp [eq] at unknown
  · simp only [cover, localStep, obs, allows] at complete legal ⊢
    rcases legal with actual | unknown
    · exact actual
    · have isMissing := Option.isSome_iff_ne_none.mp unknown
      exact (isMissing complete).elim

private def expansions (p : Protocol σ α) (s : Session σ) (m : Observation) :
    Expansion Segment (Session σ) :=
  let result := cover p s m
  {result with edges := result.edges.map fun (moves, target) => (⟨m, moves⟩, target)}

def machine (p : Protocol σ α) : Machine (Session σ) Segment Observation where
  initial := {state := Wayland.initial p.initial}
  step s a t := localStep p s a.record a.moves t
  observes a m := a.record = m
  expand := expansions p
  sound := by
    intro s m a t edge
    obtain ⟨⟨moves, reached⟩, member, eq⟩ := List.mem_map.mp edge
    cases eq
    exact ⟨cover_sound member, rfl⟩
  complete := by
    intro s m a t complete step observed
    rcases a with ⟨record, moves⟩
    dsimp at observed
    subst record
    exact List.mem_map.mpr ⟨(moves, t), cover_complete complete step, rfl⟩

#print axioms cover_sound
#print axioms cover_complete

private theorem edges_supported (h : EdgeRun (machine p) s witness trace t) :
    SupportedRun p s witness trace t := by
  induction h with
  | empty => exact .empty
  | step edge _ ih =>
    obtain ⟨⟨moves, reached⟩, member, eq⟩ := List.mem_map.mp edge
    cases eq
    exact .step (cover_supported member) ih

theorem witness_supported (h : check (machine p) width trace = .consistent witness) :
    ∃ t, SupportedRun p (machine p).initial witness trace t := by
  obtain ⟨t, path⟩ := witness_edges h
  exact ⟨t, edges_supported path⟩

theorem coverage_supported (h : w ∈ (lastExplained (machine p) width trace).2) :
    ∃ t, SupportedRun p (machine p).initial w (trace.take w.length) t := by
  obtain ⟨t, path⟩ := lastExplained_edges h
  exact ⟨t, edges_supported path⟩

theorem SupportedStep.notOpaque (h : SupportedStep p s m moves t) : m.tag ≠ "opaque" := by
  intro tag
  simp [SupportedStep, scheduled, transport, tag] at h

theorem SupportedStep.barrier (h : SupportedStep p s m moves t) (tag : m.tag = "sync") :
    confirmed m = true ∧ t.queued = [] ∧ t.terminal = none ∧
    ∃ internal, moves = internal ++ [.fence m.op] := by
  cases ok : confirmed m with
  | false => simp [SupportedStep, scheduled, transport, tag, ok] at h
  | true =>
    have obs : scheduled p m = true := by simp [scheduled, tag, ok]
    rw [SupportedStep, ite_eq_left obs] at h
    obtain ⟨internal, mid, last, steps, _, actual, eq⟩ := h
    have drained := steps.allowed
    simp [canDeliver, tag] at drained
    cases err : mid.terminal with
    | some => simp [output, tag, err] at actual
    | none =>
      simp [output, tag, err] at actual
      obtain ⟨rfl, rfl⟩ := actual
      exact ⟨rfl, drained, err, internal, eq⟩

-- An open-identity mandatory error remains open. A fully attributed match
-- to a *specific* rejection cannot substitute another resource or code.
theorem SupportedStep.error (h : SupportedStep p s m moves t) (tag : m.tag = "error") :
    t.errored = true ∧ ∃ internal expected,
      moves = internal ++ [.error m.op (fullyAttributed m)] ∧ t.terminal = some expected ∧
      ∀ fault, expected = some fault → fullyAttributed m = true →
        m.object = fault.object ∧ m.interface = fault.interface ∧ num (field m.raw "code") = fault.code := by
  have obs : scheduled p m = true := by simp [scheduled, tag]
  rw [SupportedStep, ite_eq_left obs] at h
  obtain ⟨internal, mid, last, _, _, actual, eq⟩ := h
  cases term : mid.terminal with
  | none => simp [output, tag, term] at actual; split at actual <;> simp at actual
  | some expected =>
    simp [output, tag, term] at actual
    split at actual <;> rename_i matched
    · simp only [List.mem_singleton, Prod.mk.injEq] at actual
      obtain ⟨rfl, rfl⟩ := actual
      refine ⟨rfl, internal, expected, eq, rfl, ?_⟩
      rintro fault rfl full
      simp [fullyAttributed] at full
      simp [optFault, full.1.1, full.1.2, full.2] at matched
      exact ⟨matched.1.2.1.1, matched.1.2.1.2, matched.1.2.2⟩
    · simp at actual

#print axioms witness_supported
#print axioms coverage_supported
#print axioms SupportedStep.notOpaque
#print axioms SupportedStep.barrier
#print axioms SupportedStep.error

-- Compare adjacent records, never just op numbers: a roundtrip can
-- deliver events on several manager incarnations. The first delivery
-- retains every FIFO cut. Each subsequent one checks the same recipient
-- without expanding the queue a second time.
private def consecutive (p : Protocol σ α) (a b : Observation) : Bool :=
  !a.hold && (formatValue p a).isSome && (formatValue p b).isSome &&
    a.object == b.object && a.formats.all b.formats.contains

private def compactTail (p : Protocol σ α) (a : Observation) : List Observation → List Observation
  | [] => []
  | b :: rest => (if consecutive p a b then {b with hold := true} else b) :: compactTail p b rest

def compact (p : Protocol σ α) : List Observation → List Observation
  | [] => []
  | a :: rest => a :: compactTail p a rest

-- A later delivery can only remove a negative format assumption. It
-- cannot add processing alternatives, or hide a previous search loss.
private theorem earlier {a b : Observation} (active : a.hold = false)
    (subset : a.formats.all b.formats.contains = true) (s : Session σ) (p : Protocol σ α) :
    (∀ e ∈ (nextRequest p b s).edges, e ∈ (nextRequest p a s).edges) ∧
    (∀ r, (nextRequest p b s).problem = some r → (nextRequest p a s).problem = some r) := by
  cases hb : b.hold
  · cases hq : s.queued <;> cases ht : s.terminal <;>
      simp [nextRequest, active, hb, hq, ht]
    intro move state member ok
    refine ⟨member, ?_⟩
    cases f : excludedFormat _ move with
    | none => simp
    | some n =>
      simp [f] at ok
      simp
      intro h
      exact ok (List.contains_iff_mem.mp (List.all_eq_true.mp subset n h))
  · simp [nextRequest, hb]

private theorem formatFacts {p : Protocol σ α} (m : Observation) (h : (formatValue p m).isSome = true) :
    scheduled p m = true ∧ (∀ s : Session σ, canDeliver m s = true) ∧
    (∀ s, output p s m = advertise s m.object m.op) := by
  have facts : m.tag = "event" ∧ m.interface = "wl_shm" ∧ m.name = "format" ∧
      p.tracked m.interface = true := by
    by_cases hf : (m.tag == "event" && m.interface == ShmBuffer.managerInterface &&
        m.name == "format" && p.tracked m.interface) = true
    · simpa [ShmBuffer.managerInterface, and_assoc] using hf
    · simp only [formatValue, guard, ite_eq_right hf] at h
      contradiction
  obtain ⟨tag, iface, name, tracked⟩ := facts
  refine ⟨?_, by simp [canDeliver, tag], by simp [output, tag, h]⟩
  rw [iface] at tracked
  simp [scheduled, tag, projectedOutput, iface, name, tracked]

private theorem joinRuns {p : Protocol σ α} {a b : Observation} (active : a.hold = false)
    (subset : a.formats.all b.formats.contains = true)
    (stop : ∀ s : Session σ, canDeliver a s = true)
    (left : Schedule.Run (nextRequest p a) (canDeliver a) s xs t)
    (right : Schedule.Run (nextRequest p b) (canDeliver b) t ys u) :
    Schedule.Run (nextRequest p a) (canDeliver a) s (xs ++ ys) u := by
  induction left with
  | step edge _ ih => exact .step edge (ih right)
  | unknown problem _ ih => exact .unknown problem (ih right)
  | stop done =>
    clear done
    induction right with
    | stop => exact .stop (stop _)
    | step edge _ ih => exact .step ((earlier active subset _ p).1 _ edge) ih
    | unknown problem _ ih => exact .unknown ((earlier active subset _ p).2 _ problem) ih

private theorem advertiseAgain {id : Nat} (delivered : allows (advertise s id op) m t) :
    ∃ last, allows (advertise s id other) last s := by
  refine ⟨.observe other none [ShmBuffer.observeFormat.id], ?_⟩
  unfold advertise at *
  split at delivered <;> simp_all [allows]
  split at delivered <;> simp_all
  split at delivered <;> simp_all

-- Move processing before the first delivery. If the first delivery was
-- opaque it can already end in the state just before the second output.
-- This matters for impossibility: the open-world relation is not Known.
private theorem slide {a b : Observation} (adj : consecutive p a b = true)
    (left : localStep p s a xs t) (right : localStep p t b ys u) :
    ∃ mid first last, localStep p s a first mid ∧
      localStep p mid {b with hold := true} last u := by
  simp only [consecutive, Bool.and_eq_true, Bool.not_eq_true', beq_iff_eq] at adj
  obtain ⟨⟨⟨⟨active, ha⟩, hb⟩, same⟩, subset⟩ := adj
  obtain ⟨sa, ca, oa⟩ := formatFacts a ha
  obtain ⟨sb, cb, ob⟩ := formatFacts b hb
  rw [localStep, ite_eq_left sa] at left
  rw [localStep, ite_eq_left sb] at right
  obtain ⟨l, before, x, rl, al, _⟩ := left
  obtain ⟨r, after, y, rr, ar, _⟩ := right
  suffices h : ∃ moves, localStep p s a moves after by
    obtain ⟨moves, step⟩ := h
    refine ⟨after, moves, [y], step, ?_⟩
    simp only [localStep, sb, ite_true]
    exact ⟨[], after, y, .stop (cb _), ar, rfl⟩
  · simp only [localStep, sa, ite_true]
    rw [oa, same] at al
    rcases al with real | unknown
    · have eq : t = before := by
        unfold advertise at real
        split at real
        · contradiction
        split at real
        · contradiction
        split at real <;> simp at real
        exact real.2
      subst t
      rw [ob] at ar
      obtain ⟨last, allowed⟩ := advertiseAgain (other := a.op) ar
      exact ⟨_, l ++ r, after, last, joinRuns active subset ca rl rr,
        by rw [oa, same]; exact allowed, rfl⟩
    · exact ⟨_, l, before, x, rl, by rw [oa, same]; exact .inr unknown, rfl⟩

private def Reaches (p : Protocol σ α) (s : Session σ) (trace : List Observation)
    (t : Session σ) : Prop :=
  ∃ w, SpecRun (machine p) s w t ∧ ObservedPrefix (machine p) w trace

private theorem reaches_cons : Reaches p s (m :: ms) t ↔
    ∃ steps u, localStep p s m steps u ∧ Reaches p u ms t := by
  constructor
  · rintro ⟨w, run, obs⟩
    cases obs with
    | @step a _ as _ seen later =>
      cases run with
      | step edge suffix =>
        change a.record = m at seen
        subst m
        exact ⟨a.moves, _, edge, as, suffix, later⟩
  · rintro ⟨steps, u, localRun, w, run, obs⟩
    exact ⟨⟨m, steps⟩ :: w, .step localRun run, .step rfl obs⟩

-- Normalize right to left so a whole burst, not just a pair, can share
-- one scan. The lemma preserves the *final session*, including all
-- undelivered obligations, and places no bound on the semantic run.
private theorem compactCons (h : Reaches p s (m :: ms) t) :
    Reaches p s (m :: compactTail p m ms) t := by
  induction ms generalizing s m with
  | nil => exact h
  | cons b bs ih =>
    obtain ⟨first, u, left, rest⟩ := reaches_cons.mp h
    have suffix := ih rest
    rw [compactTail]
    split
    · rename_i adj
      obtain ⟨last, v, right, tail⟩ := reaches_cons.mp suffix
      obtain ⟨mid, x, y, aStep, bStep⟩ := slide adj left right
      exact reaches_cons.mpr ⟨x, mid, aStep, reaches_cons.mpr ⟨y, v, bStep, tail⟩⟩
    · exact reaches_cons.mpr ⟨first, u, left, suffix⟩

theorem compact_complete (h : ExplainsPrefix (machine p) trace) :
    ExplainsPrefix (machine p) (compact p trace) := by
  obtain ⟨w, t, run, obs⟩ := h
  cases trace with
  | nil => exact ⟨w, t, run, obs⟩
  | cons m ms =>
    obtain ⟨v, steps, seen⟩ := compactCons (p := p) (m := m) (ms := ms) ⟨w, run, obs⟩
    exact ⟨v, t, steps, seen⟩

-- A held output still has to match. Its hidden schedule is necessarily
-- empty, so it also witnesses the unrestricted observation, move for move.
private theorem unhold (step : SupportedStep p s {m with hold := true} moves t) :
    SupportedStep p s m moves t := by
  unfold SupportedStep at *
  split at step <;> rename_i cond
  · obtain ⟨xs, u, last, run, len, member, eq⟩ := step
    rw [ite_eq_left cond]
    cases run with
    | stop stop => exact ⟨[], _, last, .stop stop, len, member, eq⟩
    | step edge _ => simp [nextRequest] at edge
  · rwa [ite_eq_right cond]

private theorem restoreTail {p : Protocol σ α} {a : Observation} {ms : List Observation}
    (run : SupportedRun p s w (compactTail p a ms) t) :
    ∃ v, SupportedRun p s v ms t ∧ v.map Segment.moves = w.map Segment.moves := by
  induction ms generalizing s w a with
  | nil => exact ⟨w, run, rfl⟩
  | cons b bs ih =>
    rw [compactTail] at run
    cases run with
    | step step tail =>
      rename_i moves _ _
      obtain ⟨v, restored, same⟩ := ih tail
      refine ⟨⟨b, moves⟩ :: v, .step ?_ restored, by simp [same]⟩
      split at step
      · exact unhold step
      · exact step

theorem compact_supported (run : SupportedRun p s w (compact p trace) t) :
    ∃ v, SupportedRun p s v trace t ∧ v.map Segment.moves = w.map Segment.moves := by
  cases trace with
  | nil => exact ⟨w, run, rfl⟩
  | cons a ms =>
    rw [compact] at run
    cases run with
    | step step tail =>
      obtain ⟨v, restored, same⟩ := restoreTail tail
      exact ⟨_ :: v, .step step restored, by simp [same]⟩

private theorem compactTake (p : Protocol σ α) (n : Nat) (trace : List Observation) :
    (compact p trace).take n = compact p (trace.take n) := by
  suffices tail : ∀ k a ms, (compactTail p a ms).take k = compactTail p a (ms.take k) by
    cases n <;> cases trace <;> simp [compact, tail]
  intro k
  induction k with
  | zero => simp [compactTail]
  | succ k ih => intro a ms; cases ms <;> simp [compactTail, ih]

theorem compact_divergence (h : check (machine p) width (compact p trace) = .divergence) :
    ¬ ExplainsPrefix (machine p) trace := fun possible => divergence_sound h (compact_complete possible)

theorem compact_boundary (diverged : (lastExplained (machine p) cap (compact p trace)).1 = .divergence)
    (kept : w ∈ (lastExplained (machine p) cap (compact p trace)).2) :
    (∃ v t, SupportedRun p (machine p).initial v (trace.take w.length) t ∧
      v.map Segment.moves = w.map Segment.moves) ∧
    ¬ ExplainsPrefix (machine p) (trace.take (w.length + 1)) := by
  obtain ⟨t, run⟩ := coverage_supported kept
  rw [compactTake] at run
  obtain ⟨v, steps, same⟩ := compact_supported run
  have blocked := (firstUnexplained_sound diverged kept).2.2
  rw [compactTake] at blocked
  exact ⟨⟨v, t, steps, same⟩, fun h => blocked (compact_complete h)⟩

#print axioms compact_complete
#print axioms compact_supported
#print axioms compact_divergence
#print axioms compact_boundary

private def coverageRows (segments : List Segment) : List (String × String × Nat × Nat) := Id.run do
  let mut accepted : List (String × Nat) := []
  let mut terminal : Option (ProcessResult × List String × Nat) := none
  let mut rows := []
  for segment in segments do
    for move in segment.moves do
      match move with
      | .process op _ _ .accepted clauses =>
        accepted := (clauses.map (·, op)) ++ accepted
      | .process op _ _ result clauses =>
        terminal := some (result, clauses, op)
      | .fence op =>
        rows := accepted.map (fun (id, request) => ("effect", id, request, op)) ++ rows
        accepted := []
      | .observe op _ clauses =>
        rows := clauses.map (fun id => ("event", id, op, op)) ++ rows
      | .error op full =>
        if let some (result, clauses, request) := terminal then
          match result with
          | .gap name =>
            rows := clauses.map (fun id => ("clause-gap", id, request, op)) ++
              ("gap", name, request, op) :: rows
          | .rejected fault =>
            let kind := if full then "error" else "partial-error"
            rows := (kind, s!"{fault.interface}:{fault.code}", request, op) :: rows
            let clauseKind := if full then "clause-error" else "clause-partial-error"
            rows := clauses.map (fun id => (clauseKind, id, request, op)) ++ rows
          | .accepted => pure ()
      | _ => pure ()
  return rows

-- Diagnostics only: the scheduler retains stops that could deliver the
-- observation. At a fence, a fatal request can leave an undrained tail,
-- so that path's last move never appears in its scan results.
private def fatalBeforeFence (next : Session σ → Expansion Move (Session σ)) :
    Nat → Session σ → List Move
  | 0, _ => []
  | n + 1, s => (next s).edges.flatMap fun (move, target) =>
    if target.terminal.isSome then [move] else fatalBeforeFence next n target

private def syncCauses (p : Protocol σ α) (width : Nat) (prior : List Observation)
    (fence : Observation) : String := Id.run do
  let frontier := frontierAfter (machine p) width prior
  let mut causes : Std.TreeSet String := {}
  for (path, state) in frontier.edges do
    let moves := if state.terminal.isSome then path.flatMap (·.moves)
                 else fatalBeforeFence (nextRequest p fence) 64 state
    for move in moves do
      let .process op _ _ result clauses := move | continue
      let details := match result with
        | .accepted => []
        | .rejected fault => [("fault", toJson s!"{fault.interface}:{fault.code}")]
        | .gap name => [("gap", toJson name)]
      if details.isEmpty then continue
      let request := prior.find? fun m => m.op == op &&
        ["request", "bind", "unprojected"].contains m.tag
      let name := request.map fun m =>
        if m.tag == "bind" || str (field m.raw "command") == "bind" then "wl_registry.bind"
        else s!"{m.interface}.{m.name}"
      let cause := Json.mkObj ([("op", toJson op), ("request", toJson name),
        ("clauses", toJson clauses)] ++ details)
      causes := causes.insert cause.compress
  return "[" ++ String.intercalate "," causes.toList ++ "]"

private def divergenceBoundary (p : Protocol σ α) (width : Nat) (trace : List Observation)
    (paths : List (List Segment)) : String := (do
  let longest ← paths.head?
  let failed ← trace[longest.length]?
  let output := match failed.tag with
    | "sync" => "wl_callback.done"
    | "error" => "wl_display.error"
    | _ => s!"{failed.interface}.{failed.name}"
  let causes := if failed.tag == "sync" then
    s!"\tfatal-requests={syncCauses p width (trace.take longest.length) failed}"
    else ""
  some s!"\tfirst-unexplained={failed.op}:{failed.tag}\tevent={output}{causes}").getD ""

def replay (p : Protocol σ α) (lines : String) (maxWidth : Nat := 128)
    (useReference : Bool := false) (reportCoverage : Bool := false) : IO Unit := do
  let records ← (lines.splitOn "\n" |>.filter (· != "")).mapM fun line =>
    match Json.parse line with
    | .ok j => pure (Message.ofJson j)
    | .error err => throw (IO.userError s!"bad decoder JSON: {err}")
  let order (left right : String × Nat) :=
    if left.1 == right.1 then compare left.2 right.2 else compare left.1 right.1
  let mut streams : Std.TreeMap (String × Nat) (List Message) order := {}
  let mut incarnations : Std.HashMap String Nat := {}
  for m in records do
    let client := str (field m.raw "client")
    if client.isEmpty && m.tag == "environment" then continue
    -- The harness also skips operations without a resolvable proxy/client.
    -- Keep them in normalized evidence, not as a fictitious connection 0.
    -- Never drop an opaque record (it may be the only trace of loss).
    if m.tag == "skipped" && (client.isEmpty || !incarnations.contains client) then continue
    if m.tag == "connect" then
      incarnations := incarnations.insert client m.op
    let incarnation := (nullable (field m.raw "connection")).getD ((incarnations.get? client).getD 0)
    let key := (client, incarnation)
    streams := streams.insert key (m :: (streams.get? key).getD [])
  for ((client, incarnation), backward) in streams.toList do
    let indexed := indexTrace p backward.reverse []
    let observations := if useReference then indexed else compact p indexed
    let (verdict, paths) := if reportCoverage then lastExplained (machine p) maxWidth observations
      else if useReference then (reference (machine p) observations, [])
      else (check (machine p) maxWidth observations, [])
    match verdict with
    | .consistent witness =>
      let moves := witness.flatMap (·.moves)
      let rendered := (Json.arr (moves.toArray.map (Json.str ∘ reprStr))).compress
      IO.println s!"VERDICT\t{client}\tconsistent\tconnection={incarnation}\twitness={rendered}"
    | .divergence =>
      -- The observation eliminating the last explanation need not be the
      -- offending request: e.g. it may be a sync many operations later.
      let prior := if reportCoverage then paths else
        match lastExplained (machine p) maxWidth observations with
        | (.divergence, paths) => paths
        | _ => []
      let boundary := divergenceBoundary p maxWidth observations prior
      IO.println s!"VERDICT\t{client}\tdivergence\tconnection={incarnation}{boundary}"
    | .inconclusive reason =>
      IO.println s!"VERDICT\t{client}\tinconclusive\tconnection={incarnation}\t{reason}"
    if reportCoverage then
      let rows := paths.foldl (fun (rows : Std.HashSet (String × String × Nat × Nat)) path =>
        (coverageRows path).foldl (·.insert ·) rows) {}
      let rendered := rows.toList.map fun (kind, id, request, evidence) =>
        s!"COVERED\t{client}\t{incarnation}\t{kind}\t{id}\t{request}\t{evidence}"
      for row in rendered.mergeSort (· ≤ ·) do
        IO.println row

end Wayland.ConformanceReplay
