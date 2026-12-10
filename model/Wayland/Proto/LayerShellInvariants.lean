import Wayland.Proto.LayerShell

namespace Wayland.LayerShell

inductive Reachable : State Data → Prop
  | initial : Reachable (Wayland.initial {})
  | request : Reachable s → Wayland.step rules s r = .ok next events → Reachable next
  | observe : Reachable s → Reachable {s with world := observeWorld s.world event}

theorem permanentRole (h : Wayland.step rules s r = .ok next events)
    (old : s.roles surface = some role) : next.roles surface = some role :=
  stepKeepsRole h old

theorem retiredRoleRejectsRequests (_ : Reachable s)
    (dead : s.world.dead.contains r.object = true) :
    ∀ next events, Wayland.step rules s r ≠ .ok next events :=
  stepRejectsDead dead

theorem unmapRestoresInitialState (l : LayerSurface) (mapped : l.phase = .mapped) :
    let next := l.commit false
    next.phase = .fresh ∧ next.configures = [] ∧ next.respondingTo = none ∧
      next.current = {layer := l.initialLayer} ∧ next.pending = next.current := by
  simp [LayerSurface.commit, LayerSurface.reset, mapped, BEq.beq]

theorem mapRequiresAcknowledgedConfigure (l : LayerSurface) (mapped : l.phase ≠ .mapped)
    (buffer : Bool) (transition : (l.commit buffer).phase = .mapped) :
    l.phase = .configured ∧ buffer = true := by
  cases phase : l.phase <;> cases buffer <;>
    simp_all [LayerSurface.commit, LayerSurface.reset, BEq.beq]

theorem closedRequestLeavesWorld (w : World Data) (id : Id) (l : LayerSurface) (op : Op)
    (closed : l.phase = .closed) :
    layerRequest w id l op = .accept w := by
  simp [layerRequest, closed, BEq.beq]

#print axioms permanentRole
#print axioms retiredRoleRejectsRequests
#print axioms unmapRestoresInitialState
#print axioms mapRequiresAcknowledgedConfigure
#print axioms closedRequestLeavesWorld

end Wayland.LayerShell
