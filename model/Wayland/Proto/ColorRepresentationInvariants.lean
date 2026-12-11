import Wayland.Proto.ColorRepresentationReplay

namespace Wayland.ColorRepresentation

def initial : ColorState := Wayland.initial {}

inductive Reachable : ColorState → Prop where
  | initial : Reachable initial
  | request : Reachable s → Wayland.step rules s req = .ok next events → Reachable next
  | notice : Reachable s → observe s.world manager notice = some (world, clause) →
      Reachable {s with world}

theorem uniqueAssociations (_reachable : Reachable s) :
    (s.world.data.associations.map Prod.fst).Nodup ∧
    (s.world.data.associations.map (·.2.surface)).Nodup :=
  ⟨s.world.data.distinctObjects, s.world.data.distinctSurfaces⟩

theorem constructorPartition (c : Construction) : create.test c = !duplicate.test c := rfl

theorem sealExcludesAllNotices (c : NoticeContext) (complete : c.caps.complete = true) :
    selectNotice c = none := by
  cases h : c.notice <;>
    simp [selectNotice, Clause.active, Clause.test, Guard.ofBool,
      advertisedAlpha, advertisedCoefficients, done, complete, h]

theorem noticeGuardsDisjoint (c : NoticeContext) :
    (advertisedAlpha.test c = true → advertisedCoefficients.test c = false ∧ done.test c = false) ∧
    (advertisedCoefficients.test c = true → done.test c = false) := by
  cases h : c.notice <;>
    simp [Clause.test, Guard.ofBool, advertisedAlpha, advertisedCoefficients, done, h]

theorem completedAdvertisementRejectsUnlistedAlpha (caps : Capabilities)
    (complete : caps.complete = true) (unlisted : caps.alphaModes.contains mode = false) :
    (Setting.alpha mode).supported caps = some false := by
  simp only [Setting.supported, complete, unlisted, Bool.false_eq_true, ite_false, ite_true]
  split <;> rfl

theorem completedAdvertisementRejectsUnlistedCoefficients (caps : Capabilities)
    (complete : caps.complete = true)
    (unlisted : caps.coefficientsAndRanges.contains (matrix, range) = false) :
    (Setting.coefficients matrix range).supported caps = some false := by
  simp only [Setting.supported, complete, unlisted, Bool.false_eq_true, ite_false, ite_true]
  split <;> rfl

theorem settingFaultGuardsDisjoint (c : SetContext) :
    (alphaFault.test c = true → coefficientsFault.test c = false ∧ chromaFault.test c = false) ∧
    (coefficientsFault.test c = true → chromaFault.test c = false) := by
  cases h : c.setting <;> simp [Clause.test, Guard.ofBool, alphaFault, coefficientsFault, chromaFault, h]

theorem settersDoNotCompete (c : SetContext) :
    (pendingAlpha.test c = true → pendingCoefficients.test c = false ∧ pendingChroma.test c = false) ∧
    (pendingCoefficients.test c = true → pendingChroma.test c = false) := by
  cases h : c.setting <;> simp [Clause.test, Guard.ofBool, pendingAlpha, pendingCoefficients, pendingChroma, h]

theorem resetDoesNotChangeCurrent (wl : Surface) :
    (unset wl).properties = wl.properties := rfl

theorem resetAppliesAtCommit (wl : Surface) :
    (unset wl).commit.property .colorAlpha = some (.colorAlpha none) ∧
    (unset wl).commit.property .colorCoefficients = some (.colorCoefficients none) ∧
    (unset wl).commit.property .chromaLocation = some (.chromaLocation none) := ⟨rfl, rfl, rfl⟩

theorem unsetAlphaDefaultsToElectrical (wl : Surface) :
    effectiveAlphaMode (unset wl).commit = Wire.wp_color_representation_surface_v1.Enum_alpha_mode.premultiplied_electrical.value.toNat :=
  rfl

theorem pixelFaultsAgree (context : CommitContext) :
    matrixPixelFault.effect context = chromaPixelFault.effect context := rfl

theorem twoPixelFaultsRetainBothClauses (object : Id) :
    pixelFaults ⟨object, some false, some false⟩ =
      some (.reject ⟨object, surfaceInterface, 3⟩ [matrixPixelFault.id, chromaPixelFault.id]) := by
  let fault : Fault := ⟨object, surfaceInterface, 3⟩
  have self : (fault == fault) = true := by
    change (object == object && (surfaceInterface == surfaceInterface && (3 : Nat) == 3)) = true
    simp
  change (resolveFaults "colorRepresentation.commitOverlap" [fault, fault]).map
    (·.withClauses [matrixPixelFault.id, chromaPixelFault.id]) = _
  simp only [resolveFaults, List.all_cons, List.all_nil, self, Bool.and_self, ite_true, Option.map_some]
  rfl

theorem scopedRulesFrame (outside : protocol.owns (fun _ _ _ => false) s object obj = false) :
    protocol.scoped.rules s object obj action = none :=
  Replay.Protocol.scopedRules_frame _ outside

private def request (object : Id) (iface : String) (action : Action Op) : Request Op :=
  ⟨object, iface, action⟩

private def runPrefix (s : ColorState) : List (Request Op) → Option ColorState
  | [] => some s
  | req :: remaining =>
    match Wayland.step rules s req with
    | .ok next _ => runPrefix next remaining
    | _ => none

private theorem runPrefixReachable (reachable : Reachable s) (run : runPrefix s requests = some next) :
    Reachable next := by
  induction requests generalizing s next with
  | nil =>
    have same : s = next := Option.some.inj run
    exact same ▸ reachable
  | cons req remaining ih =>
    simp only [runPrefix] at run
    split at run
    · rename_i updated obligations accepted
      exact ih (.request reachable accepted) run
    all_goals contradiction

private def construction : List (Request Op) :=
  [request 3 "wl_compositor" (.core (.bind (.compositor 6) 6)),
   request 4 managerInterface (.core (.bind (.foreign managerInterface) 1)),
   request 3 "wl_compositor" (.core (.createSurface 5)),
   request 4 managerInterface (.protocol (.getSurface 6 5))]

private def withChild : ColorState := (runPrefix initial construction).getD initial

private def orphan : ColorState :=
  (runPrefix withChild [request 5 "wl_surface" (.core .destroy)]).getD initial

private theorem childReachable : Reachable withChild :=
  runPrefixReachable .initial (requests := construction) rfl

private theorem orphanReachable : Reachable orphan :=
  runPrefixReachable childReachable (requests := [request 5 "wl_surface" (.core .destroy)]) rfl

private def set (setting : Setting) : Request Op := request 6 surfaceInterface (.protocol (.set setting))

theorem inertAndInvalidOverlap :
    ∃ s, Reachable s ∧
      Wayland.step rules s (set (.alpha 3)) =
        .unspecified ⟨"colorRepresentation.inertAndUnsupported", true⟩ ∧
      Wayland.step rules s (set (.coefficients 0 1)) =
        .unspecified ⟨"colorRepresentation.inertAndUnsupported", true⟩ ∧
      Wayland.step rules s (set (.chroma 0)) =
        .unspecified ⟨"colorRepresentation.inertAndUnsupported", true⟩ :=
  ⟨orphan, orphanReachable, rfl, rfl, rfl⟩

theorem overlapControls :
    Wayland.step rules withChild (set (.alpha 3)) = .protocolError ⟨6, surfaceInterface, 1⟩ ∧
    Wayland.step rules withChild (set (.coefficients 0 1)) = .protocolError ⟨6, surfaceInterface, 2⟩ ∧
    Wayland.step rules withChild (set (.chroma 0)) = .protocolError ⟨6, surfaceInterface, 5⟩ ∧
    Wayland.step rules orphan (set (.chroma 1)) = .protocolError ⟨6, surfaceInterface, 4⟩ :=
  ⟨rfl, rfl, rfl, rfl⟩

theorem constructorDuplicateAcrossBinds :
    ∃ s, Reachable s ∧
      Wayland.step rules s (request 7 managerInterface (.protocol (.getSurface 8 5))) =
        .protocolError ⟨7, managerInterface, 1⟩ := by
  let bind := request 7 managerInterface (.core (.bind (.foreign managerInterface) 1))
  let second := (runPrefix withChild [bind]).getD initial
  exact ⟨second, runPrefixReachable childReachable (requests := [bind]) rfl, rfl⟩

theorem orphanCanBeDestroyed :
    ∃ next events, Wayland.step rules orphan (request 6 surfaceInterface (.core .destroy)) =
      .ok next events ∧ next.world.get 6 = none := ⟨_, _, rfl, rfl⟩

private def described : ColorState :=
  let world := ((observe withChild.world 4 (.alpha 0)).map Prod.fst).getD withChild.world
  {withChild with world}

private def announced : ColorState :=
  let world := ((observe described.world 4 .done).map Prod.fst).getD described.world
  {described with world}

private def managerGone : ColorState :=
  (runPrefix announced [request 4 managerInterface (.core .destroy)]).getD initial

theorem managerDestroyKeepsChildAndAdvertisement :
    Reachable managerGone ∧ managerGone.world.get 4 = none ∧
      (managerGone.world.get 6).map (·.iface) = some surfaceInterface ∧
      ((managerGone.world.data.capabilities 4).map (·.complete)) = some true ∧
      ∃ next events, Wayland.step rules managerGone (set (.alpha 0)) = .ok next events := by
  have first : Reachable described := Reachable.notice childReachable
    (manager := 4) (notice := .alpha 0) (clause := advertisedAlpha.id) rfl
  have sealed : Reachable announced :=
    Reachable.notice first (manager := 4) (notice := .done) (clause := done.id) rfl
  exact ⟨runPrefixReachable sealed (requests := [request 4 managerInterface (.core .destroy)]) rfl,
    rfl, rfl, rfl, ⟨_, _, rfl⟩⟩

#print axioms uniqueAssociations
#print axioms constructorPartition
#print axioms sealExcludesAllNotices
#print axioms noticeGuardsDisjoint
#print axioms completedAdvertisementRejectsUnlistedAlpha
#print axioms completedAdvertisementRejectsUnlistedCoefficients
#print axioms settingFaultGuardsDisjoint
#print axioms settersDoNotCompete
#print axioms resetDoesNotChangeCurrent
#print axioms resetAppliesAtCommit
#print axioms unsetAlphaDefaultsToElectrical
#print axioms pixelFaultsAgree
#print axioms twoPixelFaultsRetainBothClauses
#print axioms scopedRulesFrame
#print axioms inertAndInvalidOverlap
#print axioms overlapControls
#print axioms constructorDuplicateAcrossBinds
#print axioms orphanCanBeDestroyed
#print axioms managerDestroyKeepsChildAndAdvertisement

end Wayland.ColorRepresentation
