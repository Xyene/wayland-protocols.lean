import Wayland.ComposedTestGen
import Wayland.Proto.XdgShellOverlap

namespace Wayland.XdgTestGen

open XdgShell TestGen ComposedTestGen

private abbrev Command := Request XdgShell.Op

private def request (id : Id) (iface : String) (op : Op) : Command := ⟨id, iface, .protocol op⟩
private def core (id : Id) (iface : String) (op : CoreOp) : Command := ⟨id, iface, .core op⟩

-- Fixed symbolic names remove fresh-ID permutations. The model IDs describe
-- incarnations. The runner assigns wire IDs independently.
private def compositor := 3
private def manager := 4
private def surface := 5
private def receiver := 6
private def top := 7
private def parentSurface := 8
private def parentBase := 9
private def parentTop := 10
private def positioner := 11
private def clearPositioner := 12
private def popup := 13
private def anotherRole := 14
private def anotherBase := 15
private def seat := 16

private def alias (id : Id) : String := s!"obj{id}"
private def newArg (id : Id) : String := s!"new:{alias id}"
private def objectArg (id : Id) : String := s!"o:{alias id}"
private def nullableArg (id : Option Id) : String := id.elim "o:null" objectArg

private def render (cmd : Command) : Option String :=
  let req := fun method args => some s!"req {alias cmd.object}.{method}{args}"
  match cmd.action with
  | .core (.bind _ version) => some s!"bind c0 {alias cmd.object} {cmd.interface} {version}"
  | .core (.createSurface id) => req "create_surface" s!" {newArg id}"
  | .core (.attach nonNull x y) =>
    req "attach" s!" {if nonNull then "o:test_buffer" else "o:null"} i:{x} i:{y}"
  | .core .commit => req "commit" ""
  | .core .destroy => req "destroy" ""
  | .core (.scale value) => req "set_buffer_scale" s!" i:{value}"
  | .core (.transform value) => req "set_buffer_transform" s!" i:{value}"
  | .protocol (.positioner id) => req "create_positioner" s!" {newArg id}"
  | .protocol (.getXdg id surface) => req "get_xdg_surface" s!" {newArg id} {objectArg surface}"
  | .protocol (.getTop id) => req "get_toplevel" s!" {newArg id}"
  | .protocol (.getPopup id parent pos) =>
    req "get_popup" s!" {newArg id} {nullableArg parent} {objectArg pos}"
  | .protocol (.posSize w h) => req "set_size" s!" i:{w} i:{h}"
  | .protocol (.posAnchor w h) => req "set_anchor_rect" s!" i:0 i:0 i:{w} i:{h}"
  | .protocol (.posAnchorValue value) => req "set_anchor" s!" u:{value}"
  | .protocol (.ack serial) => req "ack_configure" s!" u:{serial}"
  | .protocol (.geometry x y w h) => req "set_window_geometry" s!" i:{x} i:{y} i:{w} i:{h}"
  | .protocol (.limit .minimum w h _) => req "set_min_size" s!" i:{w} i:{h}"
  | .protocol (.limit .maximum w h _) => req "set_max_size" s!" i:{w} i:{h}"
  | .protocol (.grab seat serial false _) => req "grab" s!" {objectArg seat} u:{serial}"
  | .protocol (.reposition pos token) => req "reposition" s!" {objectArg pos} u:{token}"
  | _ => none

private def present (s : XState) (id : Id) : Bool := (s.world.get id).isSome
private def bindCompositor (version : Nat) : Command :=
  core compositor "wl_compositor" (.bind (.compositor version) version)
private def bindManager : Command := core manager "xdg_wm_base" (.bind (.foreign "xdg_wm_base") 5)
private def bindSeat : Command := core seat "wl_seat" (.bind (.seat seat) 8)
private def makeSurface (id : Id) : Command := core compositor "wl_compositor" (.createSurface id)
private def makeBase (id surface : Id) : Command := request manager "xdg_wm_base" (.getXdg id surface)
private def makeTop (id base : Id) : Command := request base "xdg_surface" (.getTop id)
private def makePositioner (id : Id) : Command := request manager "xdg_wm_base" (.positioner id)
private def destroy (id : Id) (iface : String) : Command := core id iface .destroy

private inductive Parent where
  | toplevel | roleless | self | absent
  deriving BEq

private def Parent.argument : Parent → Option Id
  | .toplevel | .roleless => some parentBase
  | .self => some receiver
  | .absent => none

private def popupSetup (parent : Parent) (s : XState) : Option Command :=
  if !present s compositor then some (bindCompositor 6)
  else if !present s manager then some bindManager
  else if !present s surface then some (makeSurface surface)
  else if !present s receiver then some (makeBase receiver surface)
  else if parent == .toplevel || parent == .roleless then
    if !present s parentSurface then some (makeSurface parentSurface)
    else if !present s parentBase then some (makeBase parentBase parentSurface)
    else if parent == .toplevel && s.world.fresh parentTop then some (makeTop parentTop parentBase)
    else none
  else none

private def popupDomain (parent : Parent) (needsSeat : Bool) (s : XState) : List Command := Id.run do
  if let some setup := popupSetup parent s then return [setup]
  if needsSeat && !present s seat then return [bindSeat]
  let some (.pos p) := resource s.world positioner | return [makePositioner positioner]
  let size := if p.size then [] else [request positioner "xdg_positioner" (.posSize 1 1)]
  let anchor := if p.anchor == .nonzero then [] else
    [request positioner "xdg_positioner" (.posAnchor 1 1)]
  let degenerate := if p.anchor == .zero then [request positioner "xdg_positioner" (.posAnchor 0 1)] else []
  let roleChanges :=
    (if s.world.fresh top && (s.world.roleOf surface).isNone then [makeTop top receiver] else []) ++
    (if present s top then [destroy top "xdg_toplevel"] else [])
  let extra := if present s popup && s.world.fresh clearPositioner then
    [makePositioner clearPositioner] else []
  let positions := if present s clearPositioner then [positioner, clearPositioner] else [positioner]
  let newId := if s.world.fresh popup then popup else anotherRole
  let create := if s.world.fresh newId then positions.map
    (fun pos => request receiver "xdg_surface" (.getPopup newId parent.argument pos)) else []
  let livePopup := if present s popup then
    (if !(base s.world receiver).any (·.initialCommit) then [core surface "wl_surface" .commit] else []) ++
    [request popup "xdg_popup" (.reposition positioner 1)] ++
    (if needsSeat then [request popup "xdg_popup" (.grab seat 0 false false)] else []) ++
    (if parent == .toplevel && present s parentTop then [destroy parentTop "xdg_toplevel"] else [])
    else []
  return size ++ anchor ++ degenerate ++ roleChanges ++ extra ++ create ++ livePopup

private def positionerDomain (s : XState) : List Command :=
  if !present s manager then [bindManager]
  else if !present s positioner then [makePositioner positioner]
  else
    [request positioner "xdg_positioner" (.posSize 0 1),
     request positioner "xdg_positioner" (.posSize 1 0),
     request positioner "xdg_positioner" (.posSize 1 1),
     request positioner "xdg_positioner" (.posAnchor (-1) 1),
     request positioner "xdg_positioner" (.posAnchor 1 (-1)),
     request positioner "xdg_positioner" (.posAnchor 1 1),
     request positioner "xdg_positioner" (.posAnchorValue 9)]

private def surfaceDomain (s : XState) : List Command :=
  if !present s compositor then [bindCompositor 5, bindCompositor 4]
  else if !present s surface then [makeSurface surface]
  else
    [core surface "wl_surface" (.attach false 1 0),
     core surface "wl_surface" (.scale 0),
     core surface "wl_surface" (.transform 8)]

private def xdgSurfaceDomain (s : XState) : List Command := Id.run do
  if !present s compositor then return [bindCompositor 6]
  if !present s manager then return [bindManager]
  let some wl := s.world.surface surface | return [makeSurface surface]
  if !(present s receiver) then
    let buf := if wl.pendingBuffer.isNone && !wl.buffer then
        [core surface "wl_surface" (.attach true 0 0)]
      else if wl.pendingBuffer == some true && !wl.buffer then [core surface "wl_surface" .commit]
      else []
    return makeBase receiver surface :: buf
  let baseRequests := [makeBase anotherBase surface, core surface "wl_surface" (.attach true 0 0),
    destroy surface "wl_surface", destroy receiver "xdg_surface", destroy manager "xdg_wm_base",
    request receiver "xdg_surface" (.ack 0), request receiver "xdg_surface" (.geometry 0 0 0 1)]
  if present s top then return baseRequests ++ [makeTop anotherRole receiver, destroy top "xdg_toplevel"]
  if s.world.fresh top then return baseRequests ++ [makeTop top receiver]
  return baseRequests

private def gapLabel (reason : Gap) : String := s!"gap/{repr reason}"

private def popupTargets (s : XState) (baseId : Id) (newId : Id) (parent : Option Id) (pos : Id)
    (outcome : Outcome σ) : List String := Id.run do
  let some x := base s.world baseId | return []
  let some (.pos p) := resource s.world pos | return []
  let ctx : PopupConstruction := ⟨s, baseId, x, newId, p, parent⟩
  let enabled := Clause.active [popupIncomplete, popupLiveRole, popupRoleMismatch] .state [] ctx
  match outcome with
  | .protocolError fault =>
    let [clause] := enabled | return []
    return if fault == clause.effect ctx then [clause.id] else []
  | .unspecified reason =>
    if reason.name != toString (repr Gap.constructorPrecedence) || !reason.requiresError then return []
    return match enabled.map (·.id) with
      | [a, b] =>
        if a == popupIncomplete.id && b == popupLiveRole.id then ["overlap/incomplete-live"]
        else if a == popupLiveRole.id && b == popupRoleMismatch.id then ["overlap/live-mismatch"]
        else if a == popupIncomplete.id && b == popupRoleMismatch.id then ["overlap/incomplete-mismatch"]
        else []
      | _ => []
  | .ok _ _ => return ["accept/get_popup"]

private def positionerTargets (clause : Clause (Id × Int × Int) XDecision) (id : Id) (w h : Int)
    (outcome : Outcome σ) : List String :=
  let ctx := (id, w, h)
  match outcome with
  | .protocolError got =>
    if clause.test ctx then
      match clause.effect ctx with
      | .reject expected =>
        if got == expected then [clause.id ++ if w == 1 then "/height" else "/width"] else []
      | _ => []
    else []
  | .ok _ _ => if !clause.test ctx then ["accept/" ++ clause.id] else []
  | _ => []

private def labels (s : XState) (cmd : Command) (outcome : Outcome σ) : List String :=
  let common := match outcome with
    | .protocolError fault => [s!"error/{fault.interface}:{fault.code}"]
    | .unspecified reason => [s!"gap/{reason.name}"]
    | .ok _ _ => []
  let specific := match cmd.action with
    | .protocol (.getPopup newId parent pos) => popupTargets s cmd.object newId parent pos outcome
    | .protocol (.posSize w h) => positionerTargets positionerSizeClause cmd.object w h outcome
    | .protocol (.posAnchor w h) => positionerTargets positionerRectClause cmd.object w h outcome
      | .core (.attach _ x y) => Id.run do
      let some wl := s.world.surface cmd.object | return []
      let ctx : SurfaceAttach := ⟨cmd.object, wl.version, x, y⟩
      match outcome with
      | .protocolError fault =>
        return if attachOffsetClause.test ctx && fault == attachOffsetClause.effect ctx then
          [attachOffsetClause.id] else []
      | .ok _ _ => return if x != 0 || y != 0 then ["accept/legacy-attach-offset"] else []
      | _ => return []
    | _ => []
  common ++ specific

private def expand (domain : XState → List Command) (s : ModelState) : List (Edge ModelState Command) :=
  (domain (xdgView s)).filterMap fun cmd => do
    let _ ← render cmd
    let decision := xdgDecision s cmd
    let outcome := resolve s decision
    let next := match outcome with | .ok s _ => some s | _ => none
    return ⟨cmd, next, decision.clauses ++ labels (xdgView s) cmd outcome⟩

private structure Purpose where
  name : String
  target : String
  domain : XState → List Command
  depth : Nat

private def popupPurpose (name target : String) (parent : Parent := .toplevel)
    (needsSeat : Bool := false) : Purpose :=
  ⟨name, target, popupDomain parent needsSeat, 15⟩

private def positionerPurpose (name target : String) : Purpose := ⟨name, target, positionerDomain, 3⟩
private def surfacePurpose (name target : String) : Purpose := ⟨name, target, surfaceDomain, 3⟩
private def xdgSurfacePurpose (name target : String) : Purpose := ⟨name, target, xdgSurfaceDomain, 9⟩

private def purposes : List Purpose :=
  [popupPurpose "popup-complete" "accept/get_popup",
   popupPurpose "popup-incomplete-positioner" popupIncomplete.id,
   popupPurpose "popup-duplicate-role" popupLiveRole.id,
   popupPurpose "popup-incompatible-role" popupRoleMismatch.id,
   popupPurpose "popup-incomplete-and-live" "overlap/incomplete-live",
   popupPurpose "popup-live-and-incompatible" "overlap/live-mismatch",
   popupPurpose "popup-incomplete-and-incompatible" "overlap/incomplete-mismatch",
   popupPurpose "popup-degenerate-anchor" (gapLabel .degenerateAnchor),
   popupPurpose "popup-self-parent" (gapLabel .cyclicParent) .self,
   popupPurpose "popup-roleless-parent" (gapLabel .rolelessParent) .roleless,
   popupPurpose "popup-missing-parent" (gapLabel .missingParent) .absent,
   popupPurpose "popup-reposition-unmapped" (gapLabel .repositionUnmapped),
   popupPurpose "popup-parent-destroyed" (gapLabel .parentEnds),
   popupPurpose "popup-null-parent-grab" (gapLabel .nullParentGrab) .absent true,
   popupPurpose "popup-invalid-grab-serial" (gapLabel .invalidGrabSerial) .toplevel true,
   positionerPurpose "positioner-zero-width" (positionerSizeClause.id ++ "/width"),
   positionerPurpose "positioner-zero-height" (positionerSizeClause.id ++ "/height"),
   positionerPurpose "positioner-valid-size" ("accept/" ++ positionerSizeClause.id),
   positionerPurpose "positioner-negative-anchor-width" (positionerRectClause.id ++ "/width"),
   positionerPurpose "positioner-negative-anchor-height" (positionerRectClause.id ++ "/height"),
   positionerPurpose "positioner-valid-anchor" ("accept/" ++ positionerRectClause.id),
   positionerPurpose "positioner-invalid-anchor-enum" (gapLabel .invalidAnchorValue),
   surfacePurpose "surface-attach-nonzero-offset" attachOffsetClause.id,
   surfacePurpose "surface-attach-legacy-offset" "accept/legacy-attach-offset",
   surfacePurpose "surface-invalid-scale" "error/wl_surface:0",
   surfacePurpose "surface-invalid-transform" "error/wl_surface:1",
   xdgSurfacePurpose "surface-destroy-with-role" "error/wl_surface:4",
   xdgSurfacePurpose "xdg-unconfigured-buffer" "error/xdg_surface:3",
   xdgSurfacePurpose "xdg-ack-unknown-serial" "error/xdg_surface:4",
   xdgSurfacePurpose "xdg-invalid-geometry" "error/xdg_surface:5",
   xdgSurfacePurpose "xdg-base-destroy-with-role" "error/xdg_surface:6",
   xdgSurfacePurpose "xdg-manager-destroy-with-base" "error/xdg_wm_base:1",
   xdgSurfacePurpose "xdg-not-constructed" "error/xdg_surface:1",
   xdgSurfacePurpose "xdg-buffered-base" (gapLabel .bufferedBase),
   xdgSurfacePurpose "xdg-second-base" (gapLabel .secondBase),
   xdgSurfacePurpose "xdg-destroy-base-only-surface" (gapLabel .baseOnlyDestroy)]

def maxNodes : Nat := 15000

private def searches : List (Purpose × Result Command) :=
  purposes.map fun p => (p, shortest ComposedTestGen.initial (expand p.domain) p.target p.depth maxNodes)

private def usesBuffer (cmd : Command) : Bool :=
  match cmd.action with | .core (.attach true ..) => true | _ => false

private def renderProgram (name : String) (commands : List Command) : Option String := do
  let rendered ← commands.mapM render
  let last :: setup := rendered.reverse | none
  let init :=
    if commands.any usesBuffer then
      ["bind c0 test_shm wl_shm 1",
       "req test_shm.create_pool new:test_pool h:shm:65536:66 i:65536",
       "req test_pool.create_buffer new:test_buffer i:0 i:1 i:1 i:4 u:1"]
    else []
  let targetOp := init.length + setup.length + 2
  let header := ["# wlfz v1", s!"# Shortest XDG model witness for {name}",
    s!"# Target operation: {targetOp}", "connect c0"]
  -- The first fence confirms processing of the setup before the target is sent.
  let lines := header ++ init ++ setup.reverse ++ ["roundtrip c0", last, "roundtrip c0"]
  return String.intercalate "\n" lines ++ "\n"

private def teardown : List Command :=
  [destroy popup "xdg_popup", destroy receiver "xdg_surface", destroy surface "wl_surface",
   destroy parentTop "xdg_toplevel", destroy parentBase "xdg_surface", destroy parentSurface "wl_surface",
   destroy positioner "xdg_positioner", destroy manager "xdg_wm_base"]

private def renderTeardown (commands : List Command) : List (String × String) := Id.run do
  let some s := runXdgRequests ComposedTestGen.initial commands | return []
  let legal := do
    let finished ← runXdgRequests s teardown
    if !finished.world.live.all (fun (id, _) => id == compositor) then none else
      let text ← renderProgram "popup-teardown-child-first" (commands ++ teardown)
      return ("popup-teardown-child-first.wlfz", text)
  let illegal := do
    let destroyBase := destroy receiver "xdg_surface"
    let .protocolError fault := xdgStep s destroyBase | none
    if fault != (⟨receiver, "xdg_surface", 6⟩ : Fault) then none else
      let text ← renderProgram "popup-teardown-base-first" (commands ++ [destroyBase])
      return ("popup-teardown-base-first.wlfz", text)
  return legal.toList ++ illegal.toList

def programs : List (String × String) :=
  searches.flatMap fun (purpose, result) =>
    match result with
    | .found commands _ =>
      let rendered := (renderProgram purpose.name commands).map (purpose.name ++ ".wlfz", ·)
      rendered.toList ++ if purpose.name == "popup-complete" then renderTeardown commands else []
    | _ => []

def coverageRows : List (String × String) :=
  let rows := searches.map fun (purpose, result) =>
    let bound := s!"depth {purpose.depth}, node budget {maxNodes}"
    let summary := match result with
      | .found commands visited => s!"found in {commands.length} model requests, {visited} states expanded"
      | .unreachable visited => s!"candidate space exhausted after {visited} states"
      | .depthExhausted visited => s!"depth exhausted after {visited} states"
      | .nodeBound visited => s!"node budget exhausted after {visited} states"
    (purpose.name, s!"{purpose.target} | {summary} ({bound})")
  let teardownRows := programs.filterMap fun (file, _) =>
    if file == "popup-teardown-child-first.wlfz" then
      some ("popup-teardown-child-first", "retire all scoped objects | eight checked cleanup requests after the positive witness")
    else if file == "popup-teardown-base-first.wlfz" then
      some ("popup-teardown-base-first", "error/xdg_surface:6 | one checked illegal cleanup request after the positive witness")
    else none
  rows ++ teardownRows

end Wayland.XdgTestGen
