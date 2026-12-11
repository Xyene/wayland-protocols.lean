import Wayland.Proto.Presentation
import Wayland.Replay

open Replay

namespace Wayland.Presentation

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op :=
  match m.interface, m.name with
  | "wp_presentation", "feedback" => some (.createFeedback (num (m.arg 0)) (num (m.arg 1)))
  | "wp_presentation", "destroy" => some .destroyManager
  | _, _ => none

private def sharedRequestClause (m : Message) : Option (Clause (Data × Id) Data) :=
  match m.tag, m.interface, m.name with
  | "request", "wl_surface", "commit" => some onCommit
  | "request", "wl_surface", "destroy" => some onDestroy
  | _, _, _ => none

def observeRequest (w : PWorld) (m : Message) : PWorld :=
  let d := w.data
  let next := match sharedRequestClause m with
    | some clause =>
      if clause.test (d, m.object) then clause.effect (d, m.object) else d
    | none =>
      match m.tag, m.interface, m.name with
      | "bind", "wl_output", _ =>
        m.globalKey.elim d fun key => {d with outputKeys := put d.outputKeys m.object key}
      | "request", "wl_output", "release" =>
        {d with outputKeys := erase d.outputKeys m.object}
      | _, _, _ => d
  w.withData next

private def observeRequestClauses (w : PWorld) (m : Message) : List String :=
  ((sharedRequestClause m).filter (fun c => c.test (w.data, m.object))).map (·.id) |>.toList

def observed (w : PWorld) (m : Message) : Except String (Option Observation) :=
  let n i := num (m.arg i)
  match m.interface, m.name with
  | "wp_presentation", "clock_id" => some <$> observeClock w m.object (n 0)
  | "wp_presentation_feedback", "sync_output" => some <$> observeOutput w m.object (n 0)
  | "wp_presentation_feedback", "presented" =>
    some <$> observePresented w m.object ⟨n 0, n 1, n 2, n 3, n 4, n 5, n 6⟩
  | "wp_presentation_feedback", "discarded" => some <$> observeDiscarded w m.object
  | _, _ => .ok none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := [manager, feedback]
  traceInterfaces := ["wl_output"]
  rules
  decode
  observeRequest
  observeRequestClauses
  observe w m := ((observed w m).toOption.join.map (·.world)).getD w
  observeClauses w m := ((observed w m).toOption.join.map (·.clauses)).getD []
  validateEvent s m :=
    match observed s.world m with
    | .ok _ => none
    | .error reason => some reason

end Wayland.Presentation
