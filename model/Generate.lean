import Wayland.ComposedTestGen
import Wayland.Proto.CoreTestGen
import Wayland.Proto.XdgGapTestGen
import Wayland.Proto.XdgTestGen

open Lean Wayland

def emit (protocol : String) (programs : List (String × String)) : IO Unit := do
  for (filename, contents) in programs do
    IO.println (Json.mkObj [("protocol", toJson protocol), ("name", toJson filename),
      ("program", toJson contents)]).compress

private def legacy : IO Unit := do
  emit "core" CoreTestGen.programs
  emit "xdg-shell" XdgGapTestGen.programs
  emit "xdg-shell" XdgTestGen.programs

def main (args : List String) : IO Unit :=
  if args == ["--legacy"] then legacy else ComposedTestGen.run
