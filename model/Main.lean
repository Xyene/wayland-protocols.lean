import Wayland.Combined
import Wayland.ConformanceReplay

def main (args : List String) : IO UInt32 :=
  let protocol := Wayland.Combined.protocol
  match args with
  | "--coverage" :: rest =>
    Replay.runWith protocol
      (fun trace => Wayland.ConformanceReplay.replay protocol trace (reportCoverage := true)) rest
  | "--reference" :: rest =>
    Replay.runWith protocol (fun trace => Wayland.ConformanceReplay.replay protocol trace 128 true) rest
  | _ => Replay.runWith protocol (fun trace => Wayland.ConformanceReplay.replay protocol trace) args
