import Wayland.Proto.XdgShell
import Wayland.ComposedTestGen

namespace Wayland.CoreTestGen

open TestGen ComposedTestGen

structure Command where
  request : Request XdgShell.Op
  wire : String

structure Purpose where
  name : String
  version : Nat
  op : CoreOp
  requestText : String
  expectedCode : Option Nat
  role : Bool := false
  clause : Option String := none

def purposes : List Purpose :=
  [{name := "attach-invalid-offset", version := 5, op := .attach false 1 0,
    requestText := "req surf.attach o:null i:1 i:0", expectedCode := some 3,
    clause := some "wl_surface.attach.invalid_offset"},
   {name := "attach-legacy-offset", version := 4, op := .attach false 1 0,
    requestText := "req surf.attach o:null i:1 i:0", expectedCode := none},
   {name := "scale-invalid", version := 3, op := .scale 0,
    requestText := "req surf.set_buffer_scale i:0", expectedCode := some 0,
    clause := some "wl_surface.set_buffer_scale.invalid_scale"},
   {name := "scale-one", version := 3, op := .scale 1,
    requestText := "req surf.set_buffer_scale i:1", expectedCode := none,
    clause := some "wl_surface.set_buffer_scale.pending"},
   {name := "transform-invalid", version := 2, op := .transform 8,
    requestText := "req surf.set_buffer_transform i:8", expectedCode := some 1,
    clause := some "wl_surface.set_buffer_transform.invalid_transform"},
   {name := "transform-seven", version := 2, op := .transform 7,
    requestText := "req surf.set_buffer_transform i:7", expectedCode := none},
   {name := "surface-destroy-before-role", version := 6, op := .destroy,
    requestText := "req surf.destroy", expectedCode := some 4, role := true,
    clause := some "wl_surface.destroy.defunct_role_object"},
   {name := "surface-destroy-after-role", version := 6, op := .destroy,
    requestText := "req surf.destroy", expectedCode := none, role := true}]

private def visit (s : ModelState) (p : Purpose) (command : Command)
    (candidate : Bool := false) : Edge ModelState Command :=
  let decision := xdgDecision s command.request
  let atTarget := candidate && p.clause.all decision.clauses.contains
  match resolve s decision with
  | .ok next _ =>
    ⟨command, some next, if atTarget && p.expectedCode.isNone then [p.name] else []⟩
  | .protocolError fault =>
    let hit := atTarget && fault.object == 5 && fault.interface == "wl_surface" &&
      p.expectedCode == some fault.code
    ⟨command, none, if hit then [p.name] else []⟩
  | .unspecified _ => ⟨command, none, []⟩

-- Fix representative incarnations and versions for each purpose. Enumerate
-- all legal orderings of the prerequisite constructors in this small domain.
private def expand (p : Purpose) (s : ModelState) : List (Edge ModelState Command) := Id.run do
  let w := s.world
  let mut actions := []
  if w.fresh 3 then
    actions := actions ++ [visit s p ⟨⟨3, "wl_compositor", .core (.bind (.compositor p.version) p.version)⟩,
      s!"bind c0 comp wl_compositor {p.version}"⟩]
  if p.role && w.fresh 4 then
    actions := actions ++ [visit s p ⟨⟨4, "xdg_wm_base", .core (.bind (.foreign "xdg_wm_base") 5)⟩,
      "bind c0 wm xdg_wm_base 5"⟩]
  if (w.get 3).isSome && w.fresh 5 then
    actions := actions ++ [visit s p ⟨⟨3, "wl_compositor", .core (.createSurface 5)⟩,
      "req comp.create_surface new:surf"⟩]
  if p.role && (w.get 4).isSome && (w.surface 5).isSome && w.fresh 6 then
    actions := actions ++ [visit s p ⟨⟨4, "xdg_wm_base", .protocol (.getXdg 6 5)⟩,
      "req wm.get_xdg_surface new:base o:surf"⟩]
  if p.role && (w.get 6).isSome && w.fresh 7 then
    actions := actions ++ [visit s p ⟨⟨6, "xdg_surface", .protocol (.getTop 7)⟩,
      "req base.get_toplevel new:role"⟩]
  if p.role && p.expectedCode.isNone && (w.get 7).isSome then
    actions := actions ++ [visit s p ⟨⟨7, "xdg_toplevel", .core .destroy⟩, "req role.destroy"⟩]
  if p.role && p.expectedCode.isNone && w.dead.contains 7 && (w.get 6).isSome then
    actions := actions ++ [visit s p ⟨⟨6, "xdg_surface", .core .destroy⟩, "req base.destroy"⟩]
  let reachedRole := !p.role || p.expectedCode.isSome || w.dead.contains 6
  if reachedRole && (w.surface 5).isSome then
    actions := actions ++ [visit s p ⟨⟨5, "wl_surface", .core p.op⟩, p.requestText⟩ true]
  return actions

abbrev depth := 8
abbrev nodeBound := 512

def search (purpose : Purpose) : Result Command :=
  shortest ComposedTestGen.initial (expand purpose) purpose.name depth nodeBound

def programs : List (String × String) :=
  purposes.filterMap fun p =>
    match search p with
    | .found commands visited =>
      let lines := ["# wlfz v1", s!"# Model search explored {visited} states for {p.name}.", "connect c0"] ++
        commands.map (·.wire) ++
        (if p.expectedCode.isSome then [] else if p.role then ["req wm.destroy"] else ["req surf.destroy"]) ++
        ["roundtrip c0", "roundtrip c0", s!"# Target operation: {commands.length}"]
      some (p.name ++ ".wlfz", String.intercalate "\n" lines ++ "\n")
    | _ => none

end Wayland.CoreTestGen
