import Wayland.Proto.XdgShellReplay

def main (args : List String) : IO UInt32 :=
  Replay.run Wayland.XdgShell.protocol args
