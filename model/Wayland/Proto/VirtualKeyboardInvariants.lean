import Wayland.Proto.VirtualKeyboard

namespace Wayland.VirtualKeyboard

variable {id retired : Id}

theorem foreignReceiverFrame (outside : interfaces.contains obj.iface = false) :
    rules s id obj action = none := by
  cases obj with
  | foreign iface =>
    simp only [interfaces, Object.iface, List.contains_cons, List.contains_nil,
      Bool.or_false, Bool.or_eq_false_iff] at outside
    simp [rules, outside.1, outside.2]
  | compositor _ | seat _ | surface _ => rfl

theorem constructorDisjoint (allowed : createKeyboard.Enabled c) :
    ¬ rejectUnauthorized.Enabled c := by
  change constructorArguments c ∧ c.admission = .allowed at allowed
  intro denied
  change constructorArguments c ∧ c.admission = .unauthorized at denied
  rw [allowed.2] at denied
  exact Admission.noConfusion denied.2

theorem invalidArgumentsExcludeCreation (invalid : ¬ constructorArguments c) :
    ¬ (createKeyboard.Enabled c ∨ rejectUnauthorized.Enabled c) := by
  intro enabled
  rcases enabled with create | reject
  · exact invalid create.1
  · exact invalid reject.1

theorem constructorAttachesToLiveSeat (enabled : createKeyboard.Enabled c)
    (created : createKeyboard.effect c = .accept w events role tags) :
    c.world.seatKey c.seatObject = some c.seat ∧
      w.get c.newId = some (.foreign keyboard) ∧
      w.data.keyboards c.newId = some ⟨c.seat, false, none⟩ := by
  change constructorArguments c ∧ c.admission = .allowed at enabled
  cases created
  exact ⟨enabled.1.2, by simp [setKeyboard, World.withData, World.put, World.get], by
    simp [setKeyboard, World.withData]⟩

theorem updateFramesSiblings (other : id ≠ target) :
    (setKeyboard w target entry).data.keyboards id = w.data.keyboards id := by
  simp [setKeyboard, World.withData, other]

theorem createFramesSiblings (created : createKeyboard.effect c = .accept w events role tags)
    (other : id ≠ c.newId) : w.data.keyboards id = c.world.data.keyboards id := by
  cases created
  exact updateFramesSiblings other

theorem typeGuardExclusions (c : KeymapContext) :
    (installMap.Enabled c → ¬ rejectFormat.Enabled c ∧ ¬ rawMap.Enabled c ∧ ¬ unverifiedMap.Enabled c) ∧
    (rejectFormat.Enabled c → ¬ rawMap.Enabled c ∧ ¬ unverifiedMap.Enabled c) ∧
    (rawMap.Enabled c → ¬ unverifiedMap.Enabled c) := by
  change
    ((c.format.toNat = xkb ∧ c.mapping = .loaded) →
      ¬ (c.format.toNat ≠ noMap ∧ c.format.toNat ≠ xkb) ∧
      ¬ (c.format.toNat = noMap) ∧
      ¬ (c.format.toNat = xkb ∧ c.mapping = .fileUnverified)) ∧
    ((c.format.toNat ≠ noMap ∧ c.format.toNat ≠ xkb) →
      ¬ (c.format.toNat = noMap) ∧
      ¬ (c.format.toNat = xkb ∧ c.mapping = .fileUnverified)) ∧
    ((c.format.toNat = noMap) → ¬ (c.format.toNat = xkb ∧ c.mapping = .fileUnverified))
  have formats : xkb ≠ noMap := by decide
  constructor
  · rintro ⟨format, loaded⟩
    simp [format, loaded, formats]
  constructor
  · rintro ⟨notRaw, notXkb⟩
    simp [notRaw, notXkb]
  · intro raw
    simp [raw, Ne.symm formats]

theorem mapInstallationKeepsSeat (installed : installMap.effect c = .accept w events role tags) :
    w.data.keyboards c.object = some {c.value with hasKeymap := true} := by
  cases installed
  simp [setKeyboard, World.withData]

theorem keyGuardExclusions (allowed : acceptKey.Enabled c) :
    ¬ rejectKeyWithoutMap.Enabled c ∧ ¬ ambiguousKeyState.Enabled c := by
  change c.value.hasKeymap = true ∧ knownState c.state at allowed
  change ¬ c.value.hasKeymap = false ∧ ¬ ¬ knownState c.state
  simp [allowed.1, allowed.2]

theorem acceptedKeyNeedsMap (accepted : applyKey c = .accept w events role tags) :
    c.value.hasKeymap = true ∧ knownState c.state ∧ w = c.world ∧ events = [] ∧ role = none := by
  unfold applyKey at accepted
  split at accepted
  · split at accepted <;> contradiction
  split at accepted
  · contradiction
  split at accepted
  · rename_i enabled
    have guard := (acceptKey.test_reflects c).mp enabled
    change c.value.hasKeymap = true ∧ knownState c.state at guard
    cases accepted
    exact ⟨guard.1, guard.2, rfl, rfl, rfl⟩
  · contradiction

theorem modifierGuardsDisjoint (allowed : acceptModifiers.Enabled c) :
    ¬ rejectModifiersWithoutMap.Enabled c := by
  change c.value.hasKeymap = true at allowed
  change ¬ c.value.hasKeymap = false
  simp [allowed]

theorem acceptedModifiersNeedMap (accepted : applyModifiers c = .accept w events role tags) :
    c.value.hasKeymap = true ∧
      w.data.keyboards c.object = some {c.value with lastModifiers := some c.modifiers} ∧
      events = [] ∧ role = none := by
  unfold applyModifiers at accepted
  split at accepted
  · contradiction
  split at accepted
  · rename_i enabled
    have guard := (acceptModifiers.test_reflects c).mp enabled
    change c.value.hasKeymap = true at guard
    cases accepted
    exact ⟨guard, by simp [setKeyboard, World.withData], rfl, rfl⟩
  · contradiction

theorem retirementRemovesKeyboard (w : KeyboardWorld) (id : Id) :
    (retire w id).data.keyboards id = none ∧ (retire w id).dead.contains id = true := by
  simp [retire, setKeyboard, World.withData, World.kill]

theorem retirementFramesSiblings (w : KeyboardWorld) (other : id ≠ retired) :
    (retire w retired).data.keyboards id = w.data.keyboards id := by
  exact updateFramesSiblings other

theorem seatProxyReleasePreservesKeyboard (w : KeyboardWorld) (seatObject : Id) :
    (w.kill seatObject).data.keyboards = w.data.keyboards := rfl

theorem retiredReceiverRejects (dead : s.world.dead.contains r.object = true) :
    ∀ next events, step s r ≠ .ok next events := Wayland.stepRejectsDead dead

inductive Reachable : KeyboardState → Prop where
  | initial : Reachable (Wayland.initial ({} : Data))
  | request : Reachable before → step before req = .ok next events → Reachable next

private def initialState : KeyboardState := Wayland.initial {}
private def boundSeat : KeyboardState :=
  {initialState with world := initialState.world.put 2 (.seat 10)}
private def boundManager : KeyboardState :=
  {boundSeat with world := boundSeat.world.put 3 (.foreign manager)}
private def created : KeyboardState :=
  let w := setKeyboard (boundManager.world.put 4 (.foreign keyboard)) 4 (some ⟨10, false, none⟩)
  {boundManager with world := w}

private def mapped : KeyboardState :=
  {created with world := setKeyboard created.world 4 (some ⟨10, true, none⟩)}
private def seatReleased : KeyboardState :=
  {mapped with world := mapped.world.kill 2}

private theorem constructorReachable : Reachable created :=
  .request (req := ⟨3, manager, .protocol (.create 2 4 .allowed)⟩)
    (.request (req := ⟨3, manager, .core (.bind (.foreign manager) 1)⟩)
      (.request (req := ⟨2, "wl_seat", .core (.bind (.seat 10) 8)⟩) .initial rfl) rfl) rfl

theorem missingMapErrorsReachable :
    Reachable created ∧
    step created ⟨4, keyboard, .protocol (.key 0 0 1)⟩ = .protocolError ⟨4, keyboard, 0⟩ ∧
    step created ⟨4, keyboard, .protocol (.modifiers ⟨0, 0, 0, 0⟩)⟩ =
      .protocolError ⟨4, keyboard, 0⟩ :=
  ⟨constructorReachable, rfl, rfl⟩

theorem keyboardOutlivesSeatProxy :
    Reachable seatReleased ∧ seatReleased.world.seatKey 2 = none ∧
      seatReleased.world.data.keyboards 4 = some ⟨10, true, none⟩ ∧
      step seatReleased ⟨4, keyboard, .protocol (.key 0 0 1)⟩ = .ok seatReleased [] := by
  have mappedReachable : Reachable mapped :=
    .request (req := ⟨4, keyboard, .protocol (.keymap 1 .loaded)⟩) constructorReachable rfl
  exact ⟨.request (req := ⟨2, "wl_seat", .core .destroy⟩) mappedReachable rfl, rfl, rfl, rfl⟩

theorem keyStateAndMissingMapOverlap :
    let c : KeyContext := ⟨⟨created.world, 4, ⟨10, false, none⟩⟩, 2⟩
    Reachable created ∧ c.world.data.keyboards 4 = some c.value ∧
      ambiguousKeyState.Enabled c ∧ rejectKeyWithoutMap.Enabled c ∧
      step created ⟨4, keyboard, .protocol (.key 0 0 2)⟩ =
        .unspecified {name := "virtualKeyboard.keyStateAndMissingMap", requiresError := true} := by
  exact ⟨constructorReachable, rfl, by change ¬ knownState (2 : UInt32); decide, rfl, rfl⟩

#print axioms foreignReceiverFrame
#print axioms constructorDisjoint
#print axioms invalidArgumentsExcludeCreation
#print axioms constructorAttachesToLiveSeat
#print axioms updateFramesSiblings
#print axioms createFramesSiblings
#print axioms typeGuardExclusions
#print axioms mapInstallationKeepsSeat
#print axioms keyGuardExclusions
#print axioms acceptedKeyNeedsMap
#print axioms modifierGuardsDisjoint
#print axioms acceptedModifiersNeedMap
#print axioms retirementRemovesKeyboard
#print axioms retirementFramesSiblings
#print axioms seatProxyReleasePreservesKeyboard
#print axioms retiredReceiverRejects
#print axioms missingMapErrorsReachable
#print axioms keyboardOutlivesSeatProxy
#print axioms keyStateAndMissingMapOverlap

end Wayland.VirtualKeyboard
