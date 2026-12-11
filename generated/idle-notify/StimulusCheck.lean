import Wayland.Proto.IdleNotify

namespace Wayland.IdleNotify.ConformanceControls

private def afterQuiet (mode : Mode) : Option (World Data) := do
  let .ok seat _ := step (Wayland.initial ({} : Data)) ⟨3, "wl_seat", .core (.bind (.seat 50) 8)⟩
    | none
  let .ok manager _ := step seat ⟨4, managerIface, .core (.bind (.foreign managerIface) 2)⟩
    | none
  let .ok child _ := step manager ⟨4, managerIface, .protocol (.create mode 5 40 3)⟩
    | none
  let notification ← child.world.data.notifications 5
  let (_, idle) ← fire ⟨child.world, 5, notification, .quiet 50 90 false, .keepPhase⟩
  return idle.next

private def inhibitionEvent (mode : Mode) (choice : InhibitionDisposition) :
    Option (String × Output) := do
  let world ← afterQuiet mode
  let notification ← world.data.notifications 5
  let (clause, emission) ← fire ⟨world, 5, notification, .inhibitionStarted 50, choice⟩
  return (clause, emission.output)

theorem ordinaryInhibitionCanResume :
    inhibitionEvent .ordinary .resume =
      some ("ext_idle_notification_v1.resumed.inhibition_started", .resumed) := rfl

theorem inputOnlyStaysIdle :
    inhibitionEvent .inputOnly .resume = none := rfl

theorem keepOrdinaryIdleIsAllowed :
    inhibitionEvent .ordinary .keepPhase = none := rfl

#print axioms ordinaryInhibitionCanResume
#print axioms inputOnlyStaysIdle
#print axioms keepOrdinaryIdleIsAllowed

end Wayland.IdleNotify.ConformanceControls
