import Wayland.Core
import Wayland.Wire.SurfaceTiming

namespace Wayland.Presentation

def manager := "wp_presentation"
def feedback := "wp_presentation_feedback"

inductive Association where
  | pending
  | submitted (number : Nat)
  | pendingSurfaceDestroyed
  deriving BEq, DecidableEq, Repr

structure Feedback where
  surface : Id
  version : Nat
  association : Association := .pending
  outputs : List Id := []
  outputKey : Option Id := none
  deriving Repr

structure Sample where
  secHi : Nat
  secLo : Nat
  nsec : Nat
  refresh : Nat
  seqHi : Nat
  seqLo : Nat
  flags : Nat
  deriving BEq, DecidableEq, Repr

structure Presented where
  version : Nat
  outputKey : Option Id
  sample : Sample
  deriving Repr

def Presented.compatible (a b : Presented) : Bool :=
  -- Rate and flags have version-dependent meanings. Compare the common
  -- outcome fields and require identical payloads within one version.
  a.outputKey.all (fun key => b.outputKey.all (· == key)) &&
  a.sample.secHi == b.sample.secHi && a.sample.secLo == b.sample.secLo &&
  a.sample.nsec == b.sample.nsec && a.sample.seqHi == b.sample.seqHi &&
  a.sample.seqLo == b.sample.seqLo && a.sample.flags % 16 == b.sample.flags % 16 &&
  (a.version != b.version || a.sample == b.sample)

inductive Completion where
  | presented (report : Presented)
  | discarded
  deriving Repr

def Completion.compatible : Completion → Completion → Bool
  | .discarded, .discarded => true
  | .presented a, .presented b => a.compatible b
  | _, _ => false

structure Data where
  managers : List (Id × Nat) := []
  feedbacks : List (Id × Feedback) := []
  nextSubmission : Nat := 0
  completions : List (Nat × Completion) := []
  clock : Option Nat := none
  announcedClocks : List Id := []
  outputKeys : List (Id × Id) := []
  deriving Repr

abbrev PWorld := World Data
abbrev PDecision := Decision Data

def put [BEq α] (xs : List (α × β)) (key : α) (val : β) : List (α × β) :=
  (key, val) :: xs.filter (·.1 != key)

def erase [BEq α] (xs : List (α × β)) (key : α) : List (α × β) :=
  xs.filter (·.1 != key)

private def xml (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/stable/presentation-time/presentation-time.xml", iface, element, quote⟩

inductive Op where
  | createFeedback (surface newId : Id)
  | destroyManager
  deriving Repr

structure Bind where
  world : PWorld
  id : Id
  version : Nat

def bindClock : Clause Bind PDecision where
  id := "wp_presentation.bind.clock"
  xml := xml manager "event/clock_id/description"
    "The compositor sends this event when the client binds to the presentation interface."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect b :=
    let w := b.world.put b.id (.foreign manager)
    .accept (w.withData {w.data with managers := put w.data.managers b.id b.version})
      [{ messages := [⟨b.id, manager, "clock_id", []⟩] }]

structure Creation where
  world : PWorld
  surface : Id
  id : Id
  version : Nat

def createFeedback : Clause Creation PDecision where
  id := "wp_presentation.feedback.create"
  xml := xml manager "request/feedback/description"
    "This creates a new presentation_feedback object, which will deliver the feedback information once."
  phase := .effect
  guard := Guard.ofBool (fun c => (c.world.surface c.surface).isSome && c.world.fresh c.id)
  effect c :=
    let w := c.world.put c.id (.foreign feedback)
    let pending : Feedback := { surface := c.surface, version := c.version }
    .accept (w.withData {w.data with feedbacks := put w.data.feedbacks c.id pending})

def retireManager : Clause (PWorld × Id) PDecision where
  id := "wp_presentation.destroy.preserve_feedback"
  xml := xml manager "request/destroy/description" "Existing objects created by this object are not affected."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let w := c.1.kill c.2
    .accept (w.withData {w.data with
      managers := erase w.data.managers c.2
      announcedClocks := w.data.announcedClocks.filter (· != c.2)})

def rules : Rules Data Op := fun s id obj action => do
  if obj.iface != manager then none else
  match action with
  | .core (.bind _ version) =>
    some (Decision.ofClause bindClock ⟨s.world, id, version⟩)
  | .protocol (.createFeedback surface newId) =>
    let version ← s.world.data.managers.lookup id
    let context := ⟨s.world, surface, newId, version⟩
    some (if createFeedback.test context then Decision.ofClause createFeedback context else badObject)
  | .protocol .destroyManager | .core .destroy =>
    some (Decision.ofClause retireManager (s.world, id))
  | _ => none

def Feedback.pendingFor (r : Feedback) (surface : Id) : Bool :=
  r.surface == surface && r.association == .pending

def Data.associate (data : Data) (surface : Id) (association : Association) : Data :=
  {data with feedbacks := data.feedbacks.map fun (id, resource) =>
    (id, if resource.pendingFor surface then {resource with association} else resource)}

def onCommit : Clause (Data × Id) Data where
  id := "wp_presentation_feedback.commit.associate"
  xml := xml feedback "description" "One object corresponds to one content update submission (wl_surface.commit)."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.feedbacks.any (fun entry => entry.2.pendingFor c.2))
  effect c :=
    let data := c.1.associate c.2 (.submitted c.1.nextSubmission)
    {data with nextSubmission := c.1.nextSubmission + 1}

def onDestroy : Clause (Data × Id) Data where
  id := "wp_presentation_feedback.surface_destroy.discard_pending"
  xml := xml feedback "description"
    "the user did not see the content update because it was superseded or its surface destroyed, and the content update is discarded."
  phase := .effect
  guard := Guard.ofBool (fun c => c.1.feedbacks.any (fun entry => entry.2.pendingFor c.2))
  effect c := c.1.associate c.2 .pendingSurfaceDestroyed

def commit (d : Data) (surface : Id) : Data :=
  if onCommit.test (d, surface) then onCommit.effect (d, surface) else d

def destroySurface (d : Data) (surface : Id) : Data :=
  if onDestroy.test (d, surface) then onDestroy.effect (d, surface) else d

structure Clock where
  world : PWorld
  id : Id
  value : Nat

def clockDomain : Clause Clock PWorld where
  id := "wp_presentation.clock_id.stable"
  xml := xml manager "event/clock_id/description"
    "The presentation clock does not change during the lifetime of the client connection."
  phase := .state
  guard := Guard.ofBool (fun c => c.world.data.clock.all (· == c.value))
  effect c :=
    let d := c.world.data
    c.world.withData {d with clock := some c.value, announcedClocks := c.id :: d.announcedClocks}

structure SyncOutput where
  world : PWorld
  id : Id
  resource : Feedback
  output : Id
  key : Option Id

def syncOutput : Clause SyncOutput PWorld where
  id := "wp_presentation_feedback.sync_output.alias"
  xml := xml feedback "event/sync_output/description"
    "As clients may bind to the same global wl_output multiple times, this event is sent for each bound instance that matches the synchronized output."
  phase := .state
  guard := Guard.ofBool fun c =>
    !c.resource.outputs.contains c.output &&
    c.resource.outputKey.all (fun previous => c.key.all (· == previous))
  effect c :=
    let d := c.world.data
    let resource := {c.resource with
      outputs := c.output :: c.resource.outputs
      outputKey := c.resource.outputKey.or c.key}
    c.world.withData {d with feedbacks := put d.feedbacks c.id resource}

structure Finish where
  world : PWorld
  id : Id
  resource : Feedback
  completion : Completion

def Finish.number (c : Finish) : Option Nat :=
  match c.resource.association with
  | .submitted n => some n
  | _ => none

def sameSubmission : Clause Finish Unit where
  id := "wp_presentation.feedback.same_submission"
  xml := xml manager "request/feedback/description"
    "If multiple presentation_feedback objects are created for the same submission, they will all deliver the same information."
  phase := .state
  guard := Guard.ofBool fun c => c.number.all fun n =>
    c.world.data.completions.all (fun (number, result) => number != n || result.compatible c.completion)
  effect _ := ()

def retireFeedback : Clause Finish PWorld where
  id := "wp_presentation_feedback.done.retire"
  xml := xml feedback "description"
    "Once a presentation_feedback object has delivered a 'presented' or 'discarded' event it is automatically destroyed."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c :=
    let d := c.world.data
    let completions := c.number.elim d.completions (fun n => (n, c.completion) :: d.completions)
    (c.world.kill c.id).withData {d with feedbacks := erase d.feedbacks c.id, completions}

def submitted : Clause Finish Unit where
  id := "wp_presentation_feedback.presented.submitted"
  xml := xml feedback "event/presented/description"
    "The associated content update was displayed to the user at the indicated time (tv_sec_hi/lo, tv_nsec)."
  phase := .state
  guard := Guard.ofBool (fun c => c.number.isSome)
  effect _ := ()

def mayDiscard : Clause Finish Unit where
  id := "wp_presentation_feedback.discarded.unshown"
  xml := xml feedback "event/discarded/description" "The content update was never displayed to the user."
  phase := .state
  guard := Guard.ofBool (fun c => c.resource.association != .pending && c.resource.outputs.isEmpty)
  effect _ := ()

def timestamp : Clause Sample Unit where
  id := "wp_presentation_feedback.presented.timestamp"
  xml := xml manager "event/clock_id/description" "Hence, for valid timestamps tv_nsec must be in [0, 999999999]."
  phase := .arguments
  guard := Guard.ofDecidable (fun s => s.nsec < 1000000000)
  effect _ := ()

private def rateFlag := Wire.wp_presentation_feedback.Enum_kind.fixed_rate.value.toNat

def flagVersion : Clause Presented Unit where
  id := "wp_presentation_feedback.presented.negotiated_flags"
  xml := xml feedback "enum/kind/description" "These flags provide information about how the presentation of the related content update was done."
  phase := .arguments
  guard := Guard.ofDecidable (fun p => p.sample.flags < (if p.version < 3 then rateFlag else rateFlag * 4))
  effect _ := ()

def refreshRate : Clause Sample Unit where
  id := "wp_presentation_feedback.presented.refresh_with_rate_flag"
  xml := xml feedback "enum/kind/entry/fixed_rate/description" "If this is set, the refresh argument must not be 0."
  phase := .arguments
  guard := Guard.ofDecidable (fun s => s.flags < rateFlag ∨ s.refresh ≠ 0)
  effect _ := ()

private def require (clause : Clause α β) (context : α) : Except String Unit :=
  if clause.test context then .ok () else .error clause.id

structure Observation where
  world : PWorld
  clauses : List String

def observeClock (w : PWorld) (id value : Id) : Except String Observation := do
  if (w.data.managers.lookup id).isNone || w.data.announcedClocks.contains id then
    throw "presentation clock notification without a new manager"
  let context := ⟨w, id, value⟩
  require clockDomain context
  return ⟨clockDomain.effect context, [clockDomain.id]⟩

def observeOutput (w : PWorld) (id output : Id) : Except String Observation := do
  let some r := w.data.feedbacks.lookup id | throw "presentation feedback receiver unavailable"
  let some _ := (w.get output).filter (fun obj => obj.iface == "wl_output") |
    throw "presentation output binding unavailable"
  let context := ⟨w, id, r, output, w.data.outputKeys.lookup output⟩
  if r.association != .pendingSurfaceDestroyed && r.association != .pending then
    require syncOutput context
    return ⟨syncOutput.effect context, [syncOutput.id]⟩
  else throw "presentation sync_output without an associated commit"

def complete (c : Finish) : Except String Observation := do
  let checked ← match c.completion with
    | .discarded => do
      require mayDiscard c
      pure [mayDiscard.id]
    | .presented p => do
      require submitted c
      require timestamp p.sample
      require flagVersion p
      require refreshRate p.sample
      pure [submitted.id, timestamp.id, flagVersion.id, refreshRate.id]
  require sameSubmission c
  let prior := c.number.any (fun n => c.world.data.completions.any (·.1 == n))
  let checked := if prior then checked ++ [sameSubmission.id] else checked
  return ⟨retireFeedback.effect c, checked ++ [retireFeedback.id]⟩

def observePresented (w : PWorld) (id : Id) (s : Sample) : Except String Observation := do
  let some r := w.data.feedbacks.lookup id | throw "presentation feedback receiver unavailable"
  complete ⟨w, id, r, .presented ⟨r.version, r.outputKey, s⟩⟩

def observeDiscarded (w : PWorld) (id : Id) : Except String Observation := do
  let some r := w.data.feedbacks.lookup id | throw "presentation feedback receiver unavailable"
  complete ⟨w, id, r, .discarded⟩

end Wayland.Presentation
