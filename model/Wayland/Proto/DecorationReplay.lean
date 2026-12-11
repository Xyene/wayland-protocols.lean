import Wayland.Proto.Decoration
import Wayland.Replay

open Replay

namespace Wayland.Decoration

private def decode (_ : State Data) (m : Message) (_ : List Message) : Option Op :=
  let arg i := num (m.arg i)
  match m.interface, m.name with
  | "zxdg_decoration_manager_v1", "get_toplevel_decoration" =>
    some (.getToplevelDecoration (arg 0) (arg 1))
  | "zxdg_toplevel_decoration_v1", "set_mode" => some (.setMode (arg 0))
  | "zxdg_toplevel_decoration_v1", "unset_mode" => some .unsetMode
  | "org_kde_kwin_server_decoration_manager", "create" => some (.createLegacy (arg 0) (arg 1))
  | "org_kde_kwin_server_decoration", "request_mode" => some (.requestMode (arg 0))
  | _, _ => none

-- This projection covers protocol-visible buffer attachment and commit.
-- XDG shell can independently require a different error on these requests.
private def beforeRequest (s : State Data) (m : Message) : Option (Decision Data) :=
  match m.interface, m.name with
  | "xdg_toplevel", "destroy" => orphanFault s.world.data m.object
  | "wl_surface", "attach" =>
    if (nullable (m.arg 0)).isSome then earlyBufferFault s.world.data m.object else none
  | "wl_surface", "commit" =>
    if (s.world.surface m.object).any (fun wl => wl.pendingBuffer.getD wl.buffer) then
      earlyBufferFault s.world.data m.object
    else none
  | _, _ => none

-- Track XDG associations using accepted requests and the shared surface state.
private def afterRequest (before : State Data) (m : Message) (after : State Data) : State Data :=
  let d := after.world.data
  let data := match m.interface, m.name with
    | "xdg_wm_base", "get_xdg_surface" => trackBase d (num (m.arg 0)) (num (m.arg 1))
    | "xdg_surface", "get_toplevel" => trackTop d (num (m.arg 0)) m.object
    | "xdg_surface", "ack_configure" => ackSurface d m.object (num (m.arg 0))
    | "xdg_surface", "destroy" => untrackBase d m.object
    | "xdg_toplevel", "destroy" => untrackTop d m.object
    | "wl_surface", "commit" =>
      let wasMapped := (before.world.surface m.object).any (·.mapped)
      let isMapped := (after.world.surface m.object).any (·.mapped)
      commitSurface d m.object (wasMapped && !isMapped)
    | _, _ => d
  after.withData data

private def observe (w : World Data) (m : Message) : World Data :=
  let d := w.data
  let value := nullable (m.arg 0)
  match m.interface, m.name with
  | "xdg_surface", "configure" => w.withData (value.elim d (configureSurface d m.object))
  | "zxdg_toplevel_decoration_v1", "configure" =>
    w.withData ((value.bind Mode.ofWire).elim d (configureDecoration d m.object))
  | "org_kde_kwin_server_decoration_manager", "default_mode" =>
    w.withData {d with kdeDefault := value}
  | "org_kde_kwin_server_decoration", "mode" =>
    w.withData (value.elim d (observeLegacyMode d m.object))
  | _, _ => w

private def validateEvent (_ : State Data) (m : Message) : Option String :=
  let value := nullable (m.arg 0)
  match m.interface, m.name with
  | "zxdg_toplevel_decoration_v1", "configure" =>
    if value.any (fun raw => (Mode.ofWire raw).isNone) then some "configure uses an unknown decoration mode"
    else none
  | "org_kde_kwin_server_decoration_manager", "default_mode"
  | "org_kde_kwin_server_decoration", "mode" =>
    if value.any (· > 2) then some "server decoration event uses an unknown mode" else none
  | _, _ => none

def protocol : Protocol Data Op where
  initial := {}
  interfaces := Decoration.interfaces
  traceInterfaces := ["xdg_wm_base", "xdg_surface", "xdg_toplevel"]
  rules
  decode
  beforeRequest
  afterRequest
  observe
  validateEvent

end Wayland.Decoration
