import Wayland.Combined
import Wayland.ConformanceReplay

open Lean Replay Wayland

def main : IO Unit := do
  let machine := ConformanceReplay.machine Combined.protocol
  let input ← (← IO.getStdin).readToEnd
  for line in input.splitOn "\n" do
    if !line.isEmpty then
      let sample ← IO.ofExcept (Json.parse line)
      let records ← IO.ofExcept ((field sample "records").getArr?)
      let name := str (field sample "name")
      let observations := records.toList.map Message.ofJson
      let verdict := match Conformance.reference machine observations with
        | .consistent _ => "consistent"
        | .divergence => "divergence"
        | .inconclusive _ => "inconclusive"
      IO.println s!"REFERENCE\t{name}\t{verdict}"
