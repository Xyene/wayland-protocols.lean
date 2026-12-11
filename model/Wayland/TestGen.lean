import Std

namespace Wayland.TestGen

structure Edge (State Command : Type) where
  command : Command
  next : Option State
  targets : List String

inductive Result (Command : Type) where
  | found (commands : List Command) (visited : Nat)
  | unreachable (visited : Nat)
  | depthExhausted (visited : Nat)
  | nodeBound (visited : Nat)
  deriving Repr, DecidableEq

private structure Candidate (State Command : Type) where
  state : State
  reversed : List Command

private inductive Layer (State Command : Type) where
  | matched (commands : List Command) (remaining : Nat)
  | drained (frontier : List (Candidate State Command)) (remaining : Nat)
  | nodeBound

private def searchLayer (expand : State → List (Edge State Command)) (target : String) :
    List (Candidate State Command) → Nat → List (Candidate State Command) →
      Layer State Command
  | [], remaining, queued => .drained queued.reverse remaining
  | _ :: _, 0, _ => .nodeBound
  | candidate :: rest, remaining + 1, queued =>
    let edges := expand candidate.state
    if let some edge := edges.find? (·.targets.contains target) then
      .matched (edge.command :: candidate.reversed).reverse remaining
    else
      let queued := edges.foldl (fun queued edge =>
        match edge.next with
        | none => queued
        | some state => ⟨state, edge.command :: candidate.reversed⟩ :: queued) queued
      searchLayer expand target rest remaining queued

private def search (expand : State → List (Edge State Command)) (target : String) (maxNodes : Nat) :
    Nat → Nat → List (Candidate State Command) → Result Command
  | _, remaining, [] => .unreachable (maxNodes - remaining)
  | 0, remaining, _ :: _ => .depthExhausted (maxNodes - remaining)
  | depth + 1, remaining, frontier@(_ :: _) =>
    match searchLayer expand target frontier remaining [] with
    | .matched commands left => .found commands (maxNodes - left)
    | .drained next left => search expand target maxNodes depth left next
    | .nodeBound => .nodeBound maxNodes

-- Minimum number of commands in the finite transition abstraction supplied
-- by expand. List order breaks ties. A terminal edge can achieve a target
-- and is never enqueued. Distinct prefixes are retained, so no state
-- equivalence is assumed.
--
-- Depth counts commands, including the target edge. Node budget and visited
-- count states whose outgoing edges were examined. An unexpanded frontier at
-- the depth limit leaves the target unresolved.
def shortest (initial : State) (expand : State → List (Edge State Command))
    (target : String) (depth maxNodes : Nat) : Result Command :=
  search expand target maxNodes depth maxNodes [⟨initial, []⟩]

section Controls

private def choices : Nat → List (Edge Nat Nat)
  | 0 => [⟨1, some 1, []⟩, ⟨2, some 2, []⟩]
  | 1 => [⟨3, some 3, []⟩]
  | 2 => [⟨4, none, ["error"]⟩]
  | 3 => [⟨5, none, ["error"]⟩]
  | _ => []

-- The first branch has a longer witness. The shortest path terminates with
-- an error edge, which contributes a command but has no next state.
example : shortest 0 choices "error" 2 3 = .found [2, 4] 3 := by decide

example : shortest 0 (fun s => if s == 1 then [⟨3, none, ["error"]⟩] else choices s)
    "error" 2 3 = .found [1, 3] 2 := by decide

example : shortest 0 choices "error" 1 10 = .depthExhausted 1 := by decide

example : shortest 0 choices "error" 4 2 = .nodeBound 2 := by decide

example : shortest 0 choices "missing" 4 10 = .unreachable 4 := by decide

end Controls

end Wayland.TestGen
