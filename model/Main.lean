import Wayland.Combined
import Wayland.ConformanceReplay

private def runWithWidth (args : List String) (width : Nat) : IO UInt32 :=
  let protocol := Wayland.Combined.protocol
  match args with
  | "--coverage" :: rest =>
    Replay.runWith protocol
      (fun trace => Wayland.ConformanceReplay.replay protocol trace width (reportCoverage := true)) rest
  | "--reference" :: rest =>
    Replay.runWith protocol (fun trace => Wayland.ConformanceReplay.replay protocol trace width true) rest
  | _ => Replay.runWith protocol (fun trace => Wayland.ConformanceReplay.replay protocol trace width) args

def main (args : List String) : IO UInt32 := do
  match args with
  | "--width" :: raw :: rest =>
    if let some width := raw.toNat? then
      if width > 0 then return ← runWithWidth rest width
    IO.eprintln "expected a positive frontier width"
    return 2
  | _ => runWithWidth args 128
