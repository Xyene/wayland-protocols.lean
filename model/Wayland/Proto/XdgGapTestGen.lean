import Wayland.Proto.XdgShell
import Wayland.ComposedTestGen

namespace Wayland.XdgGapTestGen

open TestGen XdgShell ComposedTestGen

structure Command where
  request : Request Op
  wire : String

private def core (receiver : Id) (iface : String) (op : CoreOp) (wire : String) : Command :=
  ⟨⟨receiver, iface, .core op⟩, wire⟩

private def req (receiver : Id) (iface : String) (op : Op) (wire : String) : Command :=
  ⟨⟨receiver, iface, .protocol op⟩, wire⟩

private def childBase : Command :=
  req 4 "xdg_wm_base" (.getXdg 6 5) "req wm.get_xdg_surface new:px o:p"

private def popup (withParent : Bool) : Command :=
  let parent := if withParent then some 8 else none
  let handle := if withParent then "tx" else "null"
  req 6 "xdg_surface" (.getPopup 11 parent 10) s!"req px.get_popup new:pr o:{handle} o:pos"

private def grab : Command :=
  req 11 "xdg_popup" (.grab 12 0 false false) "req pr.grab o:seat u:0"

private structure Purpose where
  file : String
  gap : Gap
  target : Command
  childHasBase : Bool := false
  withPositioner : Bool := false
  withParent : Bool := false
  parentHasRole : Bool := false
  childIsPopup : Bool := false
  withSeat : Bool := false
  attach : Bool := false

private def purposes : List Purpose :=
  [{file := "buffered-base", gap := .bufferedBase, target := childBase, attach := true},
   {file := "second-base", gap := .secondBase, childHasBase := true,
    target := req 4 "xdg_wm_base" (.getXdg 13 5) "req wm.get_xdg_surface new:px2 o:p"},
   {file := "base-only-destroy", gap := .baseOnlyDestroy, childHasBase := true,
    target := core 5 "wl_surface" .destroy "req p.destroy"},
   {file := "cyclic-parent", gap := .cyclicParent, childHasBase := true, withPositioner := true,
    target := req 6 "xdg_surface" (.getPopup 11 (some 6) 10) "req px.get_popup new:pr o:px o:pos"},
   {file := "roleless-parent", gap := .rolelessParent, childHasBase := true, withPositioner := true,
    withParent := true, target := popup true},
   {file := "missing-parent", gap := .missingParent, childHasBase := true, withPositioner := true,
    childIsPopup := true, target := core 5 "wl_surface" .commit "req p.commit"},
   {file := "parent-ends", gap := .parentEnds, childHasBase := true, withPositioner := true,
    withParent := true, parentHasRole := true, childIsPopup := true,
    target := core 9 "xdg_toplevel" .destroy "req tr.destroy"},
   {file := "null-parent-grab", gap := .nullParentGrab, childHasBase := true,
    withPositioner := true, childIsPopup := true, withSeat := true, target := grab},
   {file := "invalid-grab-serial", gap := .invalidGrabSerial, childHasBase := true,
    withPositioner := true, withParent := true, parentHasRole := true, childIsPopup := true,
    withSeat := true, target := grab}]

private def visit (s : ModelState) (command : Command) : Edge ModelState Command :=
  match xdgStep s command.request with
  | .ok next _ => ⟨command, some next, []⟩
  | .unspecified gap => ⟨command, none, [gap.name]⟩
  | .protocolError _ => ⟨command, none, []⟩

private def tryTarget (s : ModelState) (command : Command) : Edge ModelState Command :=
  -- The purpose is the final request. A successful attempt at it is not a
  -- prerequisite for another attempt at a different state.
  {visit s command with next := none}

-- The search uses one bare child, at most one prospective parent, one
-- positioner, one seat, and permanent handle names. It explores legal
-- orderings of independently enabled setup commands. Positioner and attach
-- state prevent duplicate writes. No compositor output or input is assumed.
private def expand (p : Purpose) (s : ModelState) : List (Edge ModelState Command) := Id.run do
  let w := (xdgView s).world
  let mut actions := []
  if w.fresh 3 then
    actions := core 3 "wl_compositor" (.bind (.compositor 6) 6) "bind c0 comp wl_compositor 6" :: actions
  if w.fresh 4 then
    actions := core 4 "xdg_wm_base" (.bind (.foreign "xdg_wm_base") 5) "bind c0 wm xdg_wm_base 5" :: actions
  if p.withSeat && w.fresh 12 then
    actions := core 12 "wl_seat" (.bind (.seat 12) 8) "bind c0 seat wl_seat 8" :: actions
  if (w.get 3).isSome then
    if w.fresh 5 then
      actions := core 3 "wl_compositor" (.createSurface 5) "req comp.create_surface new:p" :: actions
    if p.withParent && w.fresh 7 then
      actions := core 3 "wl_compositor" (.createSurface 7) "req comp.create_surface new:t" :: actions
  if p.childHasBase && (w.get 4).isSome && (w.surface 5).isSome && w.fresh 6 then
    actions := childBase :: actions
  if p.withParent && (w.get 4).isSome && (w.surface 7).isSome && w.fresh 8 then
    actions := req 4 "xdg_wm_base" (.getXdg 8 7) "req wm.get_xdg_surface new:tx o:t" :: actions
  if p.parentHasRole && (base w 8).isSome && w.fresh 9 then
    actions := req 8 "xdg_surface" (.getTop 9) "req tx.get_toplevel new:tr" :: actions
  if p.withPositioner && (w.get 4).isSome && w.fresh 10 then
    actions := req 4 "xdg_wm_base" (.positioner 10) "req wm.create_positioner new:pos" :: actions
  if let some (.pos pos) := resource w 10 then
    if !pos.size then
      actions := req 10 "xdg_positioner" (.posSize 16 16) "req pos.set_size i:16 i:16" :: actions
    if pos.anchor == .zero then
      actions := req 10 "xdg_positioner" (.posAnchor 1 1) "req pos.set_anchor_rect i:0 i:0 i:1 i:1" :: actions
    if p.childIsPopup && pos.size && pos.anchor == .nonzero &&
        (base w 6).isSome && w.fresh 11 &&
        (!p.withParent || (w.get 9).isSome) then
      actions := popup p.withParent :: actions
  -- XDG projects buffer contents and handles to a non-null attachment bit.
  if p.attach && (w.surface 5).any (·.pendingBuffer.isNone) then
    actions := core 5 "wl_surface" (.attach true 0 0) "req p.attach o:buf i:0 i:0" :: actions
  return tryTarget s p.target :: actions.reverse.map (visit s)

abbrev depth := 14
abbrev nodeBound := 100000

private def search (p : Purpose) : Result Command :=
  shortest ComposedTestGen.initial (expand p) (toString (repr p.gap)) depth nodeBound

-- A concrete, opaque one-pixel buffer supplies the non-null attach witness
-- for bufferedBase. These two execution operations are outside the model
-- request bound because the XDG state never reads a buffer payload.
private def bufferSetup (p : Purpose) : List String :=
  if p.attach then
    ["bind c0 pixels wp_single_pixel_buffer_manager_v1 1",
     "req pixels.create_u32_rgba_buffer new:buf u:0 u:0 u:0 u:4294967295"]
  else []

def programs : List (String × String) :=
  purposes.filterMap fun p =>
    match search p with
    | .found commands visited =>
      let setup := bufferSetup p ++ (commands.dropLast.map (·.wire))
      let target := (commands.getLast?).map (·.wire) |>.toList
      let targetOp := setup.length + 2
      let lines := ["# wlfz v1",
        s!"# Model search explored {visited} states for {toString (repr p.gap)}.",
        s!"# Target operation: {targetOp}", "connect c0"] ++
        setup ++ ["roundtrip c0"] ++ target ++ ["roundtrip c0", "roundtrip c0"]
      some ("gap-" ++ p.file ++ ".wlfz", String.intercalate "\n" lines ++ "\n")
    | _ => none

end Wayland.XdgGapTestGen
