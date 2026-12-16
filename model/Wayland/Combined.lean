import Wayland.Proto.XdgShellReplay
import Wayland.Proto.DataDeviceReplay
import Wayland.Proto.TabletV2Replay
import Wayland.Proto.SubsurfaceReplay
import Wayland.Proto.SeatReplay
import Wayland.Proto.LayerShellReplay
import Wayland.Proto.TextInputReplay
import Wayland.Proto.SessionLockReplay
import Wayland.Proto.DecorationReplay
import Wayland.Proto.XdgShellInvariants
import Wayland.Proto.SubsurfaceInvariants
import Wayland.Proto.RegionInvariants
import Wayland.Composition
import Wayland.Proto.OutputPowerReplay
import Wayland.Proto.GammaControlReplay
import Wayland.Proto.ExportDmabufReplay
import Wayland.Proto.AlphaModifierReplay
import Wayland.Proto.ColorRepresentationReplay
import Wayland.Proto.ContentTypeReplay
import Wayland.Proto.TearingControlReplay
import Wayland.Proto.SecurityContextReplay
import Wayland.Proto.FixesReplay
import Wayland.Proto.OutputManagementReplay
import Wayland.Proto.ToplevelTagReplay
import Wayland.Proto.VirtualKeyboardReplay
import Wayland.Proto.VirtualPointerReplay
import Wayland.Proto.KeyboardShortcutsInhibitReplay
import Wayland.Proto.IdleInhibitReplay
import Wayland.Proto.IdleNotifyReplay
import Wayland.Proto.TransientSeatReplay
import Wayland.Proto.ForeignToplevelReplay
import Wayland.Proto.WorkspaceReplay
import Wayland.Proto.ImageCopyCaptureReplay
import Wayland.Proto.ScreencopyReplay
import Wayland.Proto.ShmBufferReplay
import Wayland.Proto.OutputReplay
import Wayland.Proto.SinglePixelBufferReplay
import Wayland.Proto.CursorShapeReplay
import Wayland.Proto.PrimarySelectionReplay
import Wayland.Proto.DataControlReplay
import Wayland.Proto.PresentationReplay
import Wayland.Proto.ViewporterReplay
import Wayland.Proto.FractionalScaleReplay
import Wayland.Proto.PointerConstraintsReplay
import Wayland.Proto.RelativePointerReplay
import Wayland.Proto.PointerGesturesReplay
import Wayland.Proto.XdgActivationReplay
import Wayland.Proto.XdgForeignReplay

open Replay

namespace Wayland.Combined

def hasRoleObject (iface : String) (s : State Unit) (_ : Id) (wl : Surface) : Bool :=
  wl.roleObject.any fun id => (s.world.get id).any (fun obj => obj.iface == iface)

def xdgSurface (_ : State Unit) (_ : Id) (wl : Surface) : Bool :=
  wl.roleReservation.any (·.allowed.contains "xdg_toplevel")

def tabletCursor (s : State Unit) (id : Id) (_ : Surface) : Bool :=
  (s.roles id).any (·.startsWith "zwp_tablet_tool_v2.cursor/")

def coreOnly (_ : State Unit) (_ : Id) (_ : Surface) : Bool := false

def outputPower := OutputPower.protocol.scoped coreOnly
def gammaControl := GammaControl.protocol.scoped coreOnly
def exportDmabuf := ExportDmabuf.protocol.scoped coreOnly
def alphaModifier := AlphaModifier.protocol.scoped coreOnly
def colorRepresentation := ColorRepresentation.protocol.scoped coreOnly
def contentType := ContentType.protocol.scoped coreOnly
def tearingControl := TearingControl.protocol.scoped coreOnly
def securityContext := SecurityContext.protocol.scoped coreOnly
def fixes := Fixes.protocol.scoped coreOnly
def outputManagement := OutputManagement.protocol.scoped coreOnly
def toplevelTag := ToplevelTag.protocol.scoped coreOnly

def outputAndSurfaceExtensions := outputPower.product (
  gammaControl.product (
  exportDmabuf.product (
  alphaModifier.product (
  colorRepresentation.product (
  contentType.product (
  tearingControl.product (
  securityContext.product (
  fixes.product (
  outputManagement.product (
  (toplevelTag)))))))))))

def virtualKeyboard := VirtualKeyboard.protocol.scoped coreOnly
def virtualPointer := VirtualPointer.protocol.scoped coreOnly
def keyboardShortcutsInhibit := KeyboardShortcutsInhibit.protocol.scoped coreOnly
def idleInhibit := IdleInhibit.protocol.scoped coreOnly
def idleNotify := IdleNotify.protocol.scoped coreOnly
def transientSeat := TransientSeat.protocol.scoped coreOnly
def foreignToplevel := ForeignToplevel.protocol.scoped coreOnly
def workspace := Workspace.protocol.scoped coreOnly

def inputAndDesktop := virtualKeyboard.product (
  virtualPointer.product (
  keyboardShortcutsInhibit.product (
  idleInhibit.product (
  idleNotify.product (
  transientSeat.product (
  foreignToplevel.product (
  (workspace.product outputAndSurfaceExtensions))))))))

def xdg := XdgShell.protocol.scoped xdgSurface
def dataDevice := DataDevice.protocol.scoped coreOnly
def tablet := TabletV2.protocol.scoped tabletCursor
def subsurface := Subsurface.protocol.scoped (hasRoleObject "wl_subsurface")
def seat := Seat.protocol.scoped coreOnly
def layer := LayerShell.protocol.scoped (hasRoleObject LayerShell.surfaceIface)
def textInput := TextInput.protocol.scoped coreOnly
def sessionLock := SessionLock.protocol.scoped (hasRoleObject SessionLock.surfaceInterface)
def decoration := Decoration.protocol.scoped coreOnly

def presentation := Presentation.protocol.scoped coreOnly
def viewporter := Viewporter.protocol.scoped coreOnly
def fractionalScale := FractionalScale.protocol.scoped coreOnly
def pointerConstraints := PointerConstraints.protocol.scoped coreOnly
def relativePointer := RelativePointer.protocol.scoped coreOnly
def pointerGestures := PointerGestures.protocol.scoped coreOnly
def xdgActivation := XdgActivation.protocol.scoped coreOnly
def xdgForeign := XdgForeign.protocol.scoped coreOnly

def imageCopyCapture := ImageCopyCapture.protocol.scoped coreOnly
def screencopy := Screencopy.protocol.scoped coreOnly
def shmBuffer := ShmBuffer.protocol.scoped coreOnly
def output := Output.protocol.scoped coreOnly
def singlePixelBuffer := SinglePixelBuffer.protocol.scoped coreOnly
def cursorShape := CursorShape.protocol.scoped coreOnly
def primarySelection := PrimarySelection.protocol.scoped coreOnly
def dataControl := DataControl.protocol.scoped coreOnly

def captureAndSelection := imageCopyCapture.product (
  screencopy.product (
  shmBuffer.product (
  output.product (
  singlePixelBuffer.product (
  cursorShape.product (
  primarySelection.product (
  (dataControl.product inputAndDesktop))))))))

def desktopExtensions := presentation.product (viewporter.product (fractionalScale.product (pointerConstraints.product (relativePointer.product (pointerGestures.product (xdgActivation.product (xdgForeign.product captureAndSelection)))))))

def protocol := xdg.product (dataDevice.product (tablet.product (subsurface.product
  (seat.product (layer.product (textInput.product (sessionLock.product (decoration.product desktopExtensions))))))))

set_option maxRecDepth 4096 in
set_option maxHeartbeats 1000000 in
theorem uniqueInterfaces : protocol.interfaces.Nodup := by decide

variable {id : Id}

theorem xdgFrame (h : XdgShell.protocol.owns xdgSurface s id obj = false) :
    xdg.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem dataDeviceFrame (h : DataDevice.protocol.owns coreOnly s id obj = false) :
    dataDevice.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem tabletFrame (h : TabletV2.protocol.owns tabletCursor s id obj = false) :
    tablet.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem subsurfaceFrame (h : Subsurface.protocol.owns (hasRoleObject "wl_subsurface") s id obj = false) :
    subsurface.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem seatFrame (h : Seat.protocol.owns coreOnly s id obj = false) :
    seat.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem layerFrame (h : LayerShell.protocol.owns (hasRoleObject LayerShell.surfaceIface) s id obj = false) :
    layer.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem textInputFrame (h : TextInput.protocol.owns coreOnly s id obj = false) :
    textInput.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem sessionLockFrame
    (h : SessionLock.protocol.owns (hasRoleObject SessionLock.surfaceInterface) s id obj = false) :
    sessionLock.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem decorationFrame (h : Decoration.protocol.owns coreOnly s id obj = false) :
    decoration.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem presentationFrame (h : Presentation.protocol.owns coreOnly s id obj = false) :
    presentation.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem viewporterFrame (h : Viewporter.protocol.owns coreOnly s id obj = false) :
    viewporter.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem fractionalScaleFrame (h : FractionalScale.protocol.owns coreOnly s id obj = false) :
    fractionalScale.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem pointerConstraintsFrame (h : PointerConstraints.protocol.owns coreOnly s id obj = false) :
    pointerConstraints.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem relativePointerFrame (h : RelativePointer.protocol.owns coreOnly s id obj = false) :
    relativePointer.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem pointerGesturesFrame (h : PointerGestures.protocol.owns coreOnly s id obj = false) :
    pointerGestures.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem xdgActivationFrame (h : XdgActivation.protocol.owns coreOnly s id obj = false) :
    xdgActivation.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem xdgForeignFrame (h : XdgForeign.protocol.owns coreOnly s id obj = false) :
    xdgForeign.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem imageCopyCaptureFrame (h : ImageCopyCapture.protocol.owns coreOnly s id obj = false) :
    imageCopyCapture.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem screencopyFrame (h : Screencopy.protocol.owns coreOnly s id obj = false) :
    screencopy.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem shmBufferFrame (h : ShmBuffer.protocol.owns coreOnly s id obj = false) :
    shmBuffer.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem outputFrame (h : Output.protocol.owns coreOnly s id obj = false) :
    output.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem singlePixelBufferFrame (h : SinglePixelBuffer.protocol.owns coreOnly s id obj = false) :
    singlePixelBuffer.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem cursorShapeFrame (h : CursorShape.protocol.owns coreOnly s id obj = false) :
    cursorShape.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem primarySelectionFrame (h : PrimarySelection.protocol.owns coreOnly s id obj = false) :
    primarySelection.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem dataControlFrame (h : DataControl.protocol.owns coreOnly s id obj = false) :
    dataControl.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem virtualKeyboardFrame (h : VirtualKeyboard.protocol.owns coreOnly s id obj = false) :
    virtualKeyboard.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem virtualPointerFrame (h : VirtualPointer.protocol.owns coreOnly s id obj = false) :
    virtualPointer.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem keyboardShortcutsInhibitFrame (h : KeyboardShortcutsInhibit.protocol.owns coreOnly s id obj = false) :
    keyboardShortcutsInhibit.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem idleInhibitFrame (h : IdleInhibit.protocol.owns coreOnly s id obj = false) :
    idleInhibit.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem idleNotifyFrame (h : IdleNotify.protocol.owns coreOnly s id obj = false) :
    idleNotify.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem transientSeatFrame (h : TransientSeat.protocol.owns coreOnly s id obj = false) :
    transientSeat.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem foreignToplevelFrame (h : ForeignToplevel.protocol.owns coreOnly s id obj = false) :
    foreignToplevel.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem workspaceFrame (h : Workspace.protocol.owns coreOnly s id obj = false) :
    workspace.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem outputPowerFrame (h : OutputPower.protocol.owns coreOnly s id obj = false) :
    outputPower.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem gammaControlFrame (h : GammaControl.protocol.owns coreOnly s id obj = false) :
    gammaControl.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem exportDmabufFrame (h : ExportDmabuf.protocol.owns coreOnly s id obj = false) :
    exportDmabuf.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem alphaModifierFrame (h : AlphaModifier.protocol.owns coreOnly s id obj = false) :
    alphaModifier.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem colorRepresentationFrame (h : ColorRepresentation.protocol.owns coreOnly s id obj = false) :
    colorRepresentation.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem contentTypeFrame (h : ContentType.protocol.owns coreOnly s id obj = false) :
    contentType.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem tearingControlFrame (h : TearingControl.protocol.owns coreOnly s id obj = false) :
    tearingControl.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem securityContextFrame (h : SecurityContext.protocol.owns coreOnly s id obj = false) :
    securityContext.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem fixesFrame (h : Fixes.protocol.owns coreOnly s id obj = false) :
    fixes.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem outputManagementFrame (h : OutputManagement.protocol.owns coreOnly s id obj = false) :
    outputManagement.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem toplevelTagFrame (h : ToplevelTag.protocol.owns coreOnly s id obj = false) :
    toplevelTag.rules s id obj action = none := Protocol.scopedRules_frame _ h

theorem popupForest {s : State (XdgShell.Data × β)}
    (live : XdgShell.resource (Composition.left s).world id = some (.popup p)) :
    XdgShell.parentOf (Composition.left s) id = p.node.parent ∧
      ¬ XdgShell.LiveAncestor (Composition.left s) id id ∧ ¬ XdgShell.Ancestor p.node p.node ∧
      ∃ root, (p.node = root ∨ XdgShell.Ancestor root p.node) ∧
        (∃ i, root = .top i ∨ root = .root i) :=
  XdgShell.popupForest live

theorem seatGrabChain (s : State (XdgShell.Data × β)) (seat : Id) :
    let stack := (s.world.data.1.stacks seat).nodes
    XdgShell.Chain stack ∧ stack.Nodup ∧
      ∀ head, stack.head? = some head → ∀ n ∈ stack, ¬ XdgShell.Edge head n :=
  XdgShell.seatGrabChain (Composition.left s) seat

theorem subsurfaceForest (s : State (α × (β × (γ × (Subsurface.Data × δ))))) (surface : Id) :
    ¬ Subsurface.ParentPath s.world.data.2.2.2.1.topology.links surface surface :=
  Subsurface.parentForest (s.withData s.world.data.2.2.2.1) surface

#print axioms uniqueInterfaces
#print axioms xdgFrame
#print axioms dataDeviceFrame
#print axioms tabletFrame
#print axioms subsurfaceFrame
#print axioms seatFrame
#print axioms layerFrame
#print axioms textInputFrame
#print axioms sessionLockFrame
#print axioms decorationFrame
#print axioms presentationFrame
#print axioms viewporterFrame
#print axioms fractionalScaleFrame
#print axioms pointerConstraintsFrame
#print axioms relativePointerFrame
#print axioms pointerGesturesFrame
#print axioms xdgActivationFrame
#print axioms xdgForeignFrame
#print axioms imageCopyCaptureFrame
#print axioms screencopyFrame
#print axioms shmBufferFrame
#print axioms outputFrame
#print axioms singlePixelBufferFrame
#print axioms cursorShapeFrame
#print axioms primarySelectionFrame
#print axioms dataControlFrame
#print axioms virtualKeyboardFrame
#print axioms virtualPointerFrame
#print axioms keyboardShortcutsInhibitFrame
#print axioms idleInhibitFrame
#print axioms idleNotifyFrame
#print axioms transientSeatFrame
#print axioms foreignToplevelFrame
#print axioms workspaceFrame
#print axioms outputPowerFrame
#print axioms gammaControlFrame
#print axioms exportDmabufFrame
#print axioms alphaModifierFrame
#print axioms colorRepresentationFrame
#print axioms contentTypeFrame
#print axioms tearingControlFrame
#print axioms securityContextFrame
#print axioms fixesFrame
#print axioms outputManagementFrame
#print axioms toplevelTagFrame
#print axioms popupForest
#print axioms seatGrabChain
#print axioms subsurfaceForest

end Wayland.Combined
