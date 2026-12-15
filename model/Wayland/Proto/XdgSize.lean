import Wayland.Core
import Wayland.Wire.XdgShell

namespace Wayland.XdgShell.Size
open Wire

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/stable/xdg-shell/xdg-shell.xml", iface, element, quote⟩

inductive Side where
  | minimum | maximum
  deriving Repr, DecidableEq

structure Limits where
  minimum : Int × Int := (0, 0)
  maximum : Int × Int := (0, 0)
  deriving Repr, DecidableEq

-- Each axis can be independently unspecified. Zero is not an upper bound.
-- set_max_size: “If never set, or a value of zero in the request, means that the
-- client has no expected maximum size in the given dimension.”
def crossed (lo hi : Int) : Bool := hi > 0 && lo > hi

def Limits.conflict (l : Limits) : Bool :=
  crossed l.minimum.1 l.maximum.1 || crossed l.minimum.2 l.maximum.2

def negative (v : Int × Int) : Bool := v.1 < 0 || v.2 < 0

def Limits.invalid (l : Limits) : Bool :=
  negative l.minimum || negative l.maximum || l.conflict

structure Hints where
  current : Limits := {}
  pending : Limits := {}
  last : Side := .minimum
  deriving Repr

def Hints.stage (h : Hints) (side : Side) (v : Int × Int) : Hints :=
  let pending := match side with
    | .minimum => {h.pending with minimum := v}
    | .maximum => {h.pending with maximum := v}
  {h with pending, last := side}

def Hints.publish (h : Hints) : Hints := {h with current := h.pending}

-- A setter stages both dimensions, replacing that entire side of the pair.
def stageMinimum : Clause (Hints × Side × (Int × Int)) Hints where
  id := "xdg_toplevel.set_min_size.pending"
  xml := anchor "xdg_toplevel" "request/set_min_size"
    "Values set in this way are double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable fun (_, side, _) => side = .minimum
  effect := fun (h, _, v) => h.stage .minimum v

def stageMaximum : Clause (Hints × Side × (Int × Int)) Hints where
  id := "xdg_toplevel.set_max_size.pending"
  xml := anchor "xdg_toplevel" "request/set_max_size"
    "Values set in this way are double-buffered, see wl_surface.commit."
  phase := .effect
  guard := Guard.ofDecidable fun (_, side, _) => side = .maximum
  effect := fun (h, _, v) => h.stage .maximum v

def resetLimits : Clause Bool Hints where
  id := "xdg_toplevel.unmap.discard_limits"
  xml := anchor "xdg_toplevel" "description"
    "The xdg_toplevel returns to the state it had right after xdg_surface.get_toplevel."
  phase := .effect
  guard := Guard.ofBool id
  effect _ := {}

structure Rectangle where
  x : Int
  y : Int
  width : Int
  height : Int
  deriving Repr

-- Half-open surface coordinates. Do not compute x + width in a wire-sized int.
def Rectangle.emptyClip (r : Rectangle) (size : Nat × Nat) : Bool :=
  min (r.x + r.width) (Int.ofNat size.1) ≤ max r.x 0 ||
  min (r.y + r.height) (Int.ofNat size.2) ≤ max r.y 0

structure Check where
  role : Id
  base : Id
  hints : Hints
  geometry : Option (Rectangle × (Nat × Nat)) := none

def sizeFault (c : Check) : Fault :=
  ⟨c.role, "xdg_toplevel", xdg_toplevel.Enum_error.invalid_size.value.toNat⟩

def negativeMinimum : Clause Check Fault where
  id := "xdg_toplevel.set_min_size.negative"
  xml := anchor "xdg_toplevel" "request/set_min_size"
    "Using strictly negative values for width and height will result in an invalid_size error."
  phase := .state
  guard := Guard.ofBool fun c => c.hints.pending.minimum.1 < 0 && c.hints.pending.minimum.2 < 0
  effect := sizeFault

def negativeMaximum : Clause Check Fault where
  id := "xdg_toplevel.set_max_size.negative"
  xml := anchor "xdg_toplevel" "request/set_max_size"
    "Using strictly negative values for width or height will result in an invalid_size error."
  phase := .state
  guard := Guard.ofBool fun c => negative c.hints.pending.maximum
  effect := sizeFault

def excessiveMinimum : Clause Check Fault where
  id := "xdg_toplevel.set_min_size.above_maximum"
  xml := anchor "xdg_toplevel" "request/set_min_size"
    "Requesting a minimum size to be larger than the maximum size of a surface is illegal and will result in an invalid_size error."
  phase := .state
  guard := Guard.ofBool fun c => decide (c.hints.last = .minimum) && c.hints.pending.conflict
  effect := sizeFault

def insufficientMaximum : Clause Check Fault where
  id := "xdg_toplevel.set_max_size.below_minimum"
  xml := anchor "xdg_toplevel" "request/set_max_size"
    "Requesting a maximum size to be smaller than the minimum size of a surface is illegal and will result in an invalid_size error."
  phase := .state
  guard := Guard.ofBool fun c => decide (c.hints.last = .maximum) && c.hints.pending.conflict
  effect := sizeFault

def emptyGeometry : Clause Check Fault where
  id := "xdg_surface.commit.empty_window_geometry"
  xml := anchor "xdg_surface" "request/set_window_geometry"
    "The width and height of the effective window geometry must be greater than zero. Setting an invalid size will raise an invalid_size error."
  phase := .state
  guard := Guard.ofBool fun c => c.geometry.any fun (rect, extent) => rect.emptyClip extent
  effect c := ⟨c.base, "xdg_surface", xdg_surface.Enum_error.invalid_size.value.toNat⟩

def check (c : Check) : Option (Decision σ) :=
  let result := resolveClauseFaults "xdgSize.commitOverlap"
    [negativeMinimum, negativeMaximum, excessiveMinimum, insufficientMaximum, emptyGeometry] .state c
  -- The min-size error sentence says “and”, unlike max-size's “or”.
  -- Never infer the exact response from a lone negative minimum axis.
  if negative c.hints.pending.minimum && !negativeMinimum.test c && !c.hints.pending.conflict &&
      !negative c.hints.pending.maximum then
    some (.gap {name := "xdgSize.oneNegativeMinimum", requiresError := (emptyGeometry.test c)})
  else result

-- This is an enum, not a bitfield. In particular, 0 is legal and 3 isn't.
def validEdge (value : Nat) : Bool :=
  let edges : List xdg_toplevel.Enum_resize_edge :=
    [.none, .top, .bottom, .left, .top_left, .bottom_left, .right, .top_right, .bottom_right]
  edges.any (fun e => e.value == Int.ofNat value)

def invalidEdge : Clause (Id × Nat) Fault where
  id := "xdg_toplevel.resize.invalid_resize_edge"
  xml := anchor "xdg_toplevel" "request/resize"
    "Values not matching a variant of the enum will cause the invalid_resize_edge protocol error."
  phase := .arguments
  guard := Guard.ofBool fun (_, value) => !validEdge value
  effect c := ⟨c.1, "xdg_toplevel", xdg_toplevel.Enum_error.invalid_resize_edge.value.toNat⟩

theorem validEdge_iff (n : Nat) : validEdge n = true ↔
    ∃ edge : xdg_toplevel.Enum_resize_edge, edge.value = Int.ofNat n := by
  constructor
  · intro h
    obtain ⟨edge, _, eq⟩ := List.any_eq_true.mp h
    exact ⟨edge, beq_iff_eq.mp eq⟩
  · rintro ⟨edge, eq⟩
    apply List.any_eq_true.mpr
    exact ⟨edge, by cases edge <;> decide, beq_iff_eq.mpr eq⟩

theorem disjointDirections (c : Check) (h : excessiveMinimum.test c = true) :
    insufficientMaximum.test c = false := by
  cases last : c.hints.last <;>
    simp [Clause.test, excessiveMinimum, insufficientMaximum, Guard.ofBool, last] at h ⊢

theorem compatibleLimits (c : Check) :
    negativeMinimum.effect c = negativeMaximum.effect c ∧
    negativeMaximum.effect c = excessiveMinimum.effect c ∧
    excessiveMinimum.effect c = insufficientMaximum.effect c := ⟨rfl, rfl, rfl⟩

theorem uniqueSetter (h : Hints) (side : Side) (v : Int × Int) :
    stageMinimum.test (h, side, v) = !stageMaximum.test (h, side, v) := by
  cases side <;> rfl

theorem discard_then_lower_maximum :
    ((resetLimits.effect true).stage .maximum (32, 0)).pending.invalid = false := rfl

theorem stage_preserves_current (h : Hints) (side : Side) (v : Int × Int) :
    (h.stage side v).current = h.current := rfl

theorem publish_both (h : Hints) (lo hi : Int × Int) :
    ((h.stage .minimum lo).stage .maximum hi).publish.current = ⟨lo, hi⟩ := rfl

theorem positiveIntersection (r : Rectangle) (w h : Nat) :
    r.emptyClip (w, h) = false ↔
    max r.x 0 < min (r.x + r.width) (Int.ofNat w) ∧
    max r.y 0 < min (r.y + r.height) (Int.ofNat h) := by
  simp [Rectangle.emptyClip, Int.not_le]

#print axioms validEdge_iff
#print axioms disjointDirections
#print axioms compatibleLimits
#print axioms uniqueSetter
#print axioms discard_then_lower_maximum
#print axioms stage_preserves_current
#print axioms publish_both
#print axioms positiveIntersection

end Wayland.XdgShell.Size
