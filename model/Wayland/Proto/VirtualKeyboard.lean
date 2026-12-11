import Wayland.Core
import Wayland.Wire.Seat
import Wayland.Wire.VirtualKeyboard

namespace Wayland.VirtualKeyboard

def manager := "zwp_virtual_keyboard_manager_v1"
def keyboard := "zwp_virtual_keyboard_v1"
def interfaces := [manager, keyboard]

structure Modifiers where
  depressed : UInt32
  latched : UInt32
  locked : UInt32
  group : UInt32
  deriving Repr

structure Keyboard where
  seat : Id
  hasKeymap : Bool := false
  lastModifiers : Option Modifiers := none
  deriving Repr

structure Data where
  keyboards : Id → Option Keyboard := fun _ => none

abbrev KeyboardWorld := World Data
abbrev KeyboardState := State Data

inductive Admission where
  | allowed | unauthorized
  deriving Repr, DecidableEq

inductive Mapping where
  | loaded | fileUnverified
  deriving Repr, DecidableEq

inductive Op where
  | create (seat newId : Id) (admission : Admission)
  | keymap (format : UInt32) (mapping : Mapping)
  | key (time code state : UInt32)
  | modifiers (value : Modifiers)
  deriving Repr

private def anchor (iface element quote : String) : XmlAnchor :=
  ⟨"wlroots/virtual-keyboard-unstable-v1.xml", iface, element, quote⟩

def setKeyboard (w : KeyboardWorld) (id : Id) (entry : Option Keyboard) : KeyboardWorld :=
  w.withData {keyboards := fun i => if i = id then entry else w.data.keyboards i}

def retire (w : KeyboardWorld) (id : Id) : KeyboardWorld :=
  setKeyboard (w.kill id) id none

structure Bind where
  world : KeyboardWorld
  object : Id
  version : Nat

def bindManager : Clause Bind (Decision Data) where
  id := "zwp_virtual_keyboard_manager_v1.bind.manager"
  xml := anchor manager "description"
    "A virtual keyboard manager allows an application to provide keyboard input events as if they came from a physical keyboard."
  phase := .receiver
  guard := Guard.ofDecidable (fun c => c.version = Wire.zwp_virtual_keyboard_manager_v1.version)
  effect c := .accept (c.world.put c.object (.foreign manager))

structure Creation where
  world : KeyboardWorld
  managerId : Id
  seatObject : Id
  seat : Id
  newId : Id
  admission : Admission

def constructorArguments (c : Creation) : Prop :=
  c.world.fresh c.newId = true ∧ c.world.seatKey c.seatObject = some c.seat

instance (c : Creation) : Decidable (constructorArguments c) := by
  unfold constructorArguments
  infer_instance

def createKeyboard : Clause Creation (Decision Data) where
  id := "zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.create"
  xml := anchor manager "request/create_virtual_keyboard"
    "Creates a new virtual keyboard associated to a seat."
  phase := .state
  guard := Guard.ofDecidable fun c => constructorArguments c ∧ c.admission = .allowed
  effect c := .accept
    (setKeyboard (c.world.put c.newId (.foreign keyboard)) c.newId (some ⟨c.seat, false, none⟩))

def rejectUnauthorized : Clause Creation (Decision Data) where
  id := "zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.unauthorized"
  xml := anchor manager "request/create_virtual_keyboard"
    "If the compositor enables a keyboard to perform arbitrary actions, it should present an error when an untrusted client requests a new keyboard."
  phase := .state
  guard := Guard.ofDecidable fun c => constructorArguments c ∧ c.admission = .unauthorized
  effect c := err c.managerId manager Wire.zwp_virtual_keyboard_manager_v1.Enum_error.unauthorized.value

structure Receiver where
  world : KeyboardWorld
  object : Id
  value : Keyboard

structure KeymapContext extends Receiver where
  format : UInt32
  mapping : Mapping

def noMap : Nat := Wire.wl_keyboard.Enum_keymap_format.no_keymap.value.toNat
def xkb : Nat := Wire.wl_keyboard.Enum_keymap_format.xkb_v1.value.toNat

def installMap : Clause KeymapContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.keymap.install"
  xml := anchor keyboard "request/keymap"
    "Provide a file descriptor to the compositor which can be memory-mapped to provide a keyboard mapping description."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.format.toNat = xkb ∧ c.mapping = .loaded
  effect c := .accept (setKeyboard c.world c.object (some {c.value with hasKeymap := true}))

def rejectFormat : Clause KeymapContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.keymap.invalid_keymap_format"
  xml := anchor keyboard "enum/error/entry/invalid_keymap_format" "Invalid keymap format"
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.format.toNat ≠ noMap ∧ c.format.toNat ≠ xkb
  effect c := err c.object keyboard Wire.zwp_virtual_keyboard_v1.Enum_error.invalid_keymap_format.value

def rawMap : Clause KeymapContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.keymap.no_keymap_format"
  xml := ⟨"wayland/wayland.xml", "wl_keyboard", "enum/keymap_format/entry/no_keymap",
    "no keymap; client must understand how to interpret the raw keycode"⟩
  phase := .arguments
  guard := Guard.ofDecidable fun c => c.format.toNat = noMap
  effect _ := .gap {name := "virtualKeyboard.noKeymapFormat"}

def unverifiedMap : Clause KeymapContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.keymap.unverified_file"
  xml := installMap.xml
  phase := .effect
  guard := Guard.ofDecidable fun c => c.format.toNat = xkb ∧ c.mapping = .fileUnverified
  effect _ := .gap {name := "virtualKeyboard.keymapContents"}

structure KeyContext extends Receiver where
  state : UInt32

def knownState (state : UInt32) : Prop :=
  state.toNat = Wire.wl_keyboard.Enum_key_state.released.value.toNat ∨
  state.toNat = Wire.wl_keyboard.Enum_key_state.pressed.value.toNat

instance (state : UInt32) : Decidable (knownState state) := by
  unfold knownState
  infer_instance

def acceptKey : Clause KeyContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.key.accept"
  xml := anchor keyboard "request/key" "Keymap must be set before issuing this request."
  phase := .state
  guard := Guard.ofDecidable fun c => c.value.hasKeymap = true ∧ knownState c.state
  effect c := .accept c.world

def rejectKeyWithoutMap : Clause KeyContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.key.no_keymap"
  xml := acceptKey.xml
  phase := .state
  guard := Guard.ofDecidable fun c => c.value.hasKeymap = false
  effect c := err c.object keyboard Wire.zwp_virtual_keyboard_v1.Enum_error.no_keymap.value

def ambiguousKeyState : Clause KeyContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.key.unresolved_state"
  xml := anchor keyboard "request/key" "State carries a value from the key_state enumeration."
  phase := .arguments
  guard := Guard.ofDecidable fun c => ¬ knownState c.state
  effect _ := .gap {name := "virtualKeyboard.keyState"}

structure ModifiersContext extends Receiver where
  modifiers : Modifiers

def acceptModifiers : Clause ModifiersContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.modifiers.update"
  xml := anchor keyboard "request/modifiers"
    "Notifies the compositor that the modifier and/or group state has changed, and it should update state."
  phase := .effect
  guard := Guard.ofDecidable fun c => c.value.hasKeymap = true
  effect c := .accept (setKeyboard c.world c.object (some {c.value with lastModifiers := some c.modifiers}))

def rejectModifiersWithoutMap : Clause ModifiersContext (Decision Data) where
  id := "zwp_virtual_keyboard_v1.modifiers.no_keymap"
  xml := anchor keyboard "request/modifiers" "Keymap must be set before issuing this request."
  phase := .state
  guard := Guard.ofDecidable fun c => c.value.hasKeymap = false
  effect c := err c.object keyboard Wire.zwp_virtual_keyboard_v1.Enum_error.no_keymap.value

def destroyKeyboard : Clause Receiver (Decision Data) where
  id := "zwp_virtual_keyboard_v1.destroy.retire"
  xml := anchor keyboard "request/destroy" "destroy the virtual keyboard keyboard object"
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (retire c.world c.object)

def applyKeymap (c : KeymapContext) : Decision Data :=
  if rejectFormat.test c then Decision.ofClause rejectFormat c
  else if rawMap.test c then Decision.ofClause rawMap c
  else if installMap.test c then Decision.ofClause installMap c
  else if unverifiedMap.test c then Decision.ofClause unverifiedMap c
  else badMethod

def applyKey (c : KeyContext) : Decision Data :=
  if ambiguousKeyState.test c then
    if rejectKeyWithoutMap.test c then
      .gap {name := "virtualKeyboard.keyStateAndMissingMap", requiresError := true}
        [ambiguousKeyState.id, rejectKeyWithoutMap.id]
    else Decision.ofClause ambiguousKeyState c
  else if rejectKeyWithoutMap.test c then Decision.ofClause rejectKeyWithoutMap c
  else if acceptKey.test c then Decision.ofClause acceptKey c
  else badMethod

def applyModifiers (c : ModifiersContext) : Decision Data :=
  if rejectModifiersWithoutMap.test c then Decision.ofClause rejectModifiersWithoutMap c
  else if acceptModifiers.test c then Decision.ofClause acceptModifiers c
  else badMethod

def rules : Rules Data Op := fun s id obj action => do
  let .foreign iface := obj | none
  let w := s.world
  if iface == manager then
    match action with
    | .core (.bind _ version) =>
      let c : Bind := ⟨w, id, version⟩
      return if bindManager.test c then Decision.ofClause bindManager c
        else .gap {name := "virtualKeyboard.unsupportedBindVersion"}
    | .protocol (.create seatObject newId admission) =>
      let some seat := w.seatKey seatObject |
        return .gap {name := "virtualKeyboard.invalidConstructorArguments", requiresError := true}
      let c : Creation := ⟨w, id, seatObject, seat, newId, admission⟩
      return if createKeyboard.test c then Decision.ofClause createKeyboard c
        else if rejectUnauthorized.test c then Decision.ofClause rejectUnauthorized c
        else .gap {name := "virtualKeyboard.invalidConstructorArguments", requiresError := true}
    | _ => return badMethod
  else if iface == keyboard then
    let some value := w.data.keyboards id | return badObject
    let c : Receiver := ⟨w, id, value⟩
    match action with
    | .protocol (.keymap format mapping) => return applyKeymap ⟨c, format, mapping⟩
    | .protocol (.key _ _ state) => return applyKey ⟨c, state⟩
    | .protocol (.modifiers modifiers) => return applyModifiers ⟨c, modifiers⟩
    | .core .destroy => return Decision.ofClause destroyKeyboard c
    | _ => return badMethod
  else none

def step : KeyboardState → Request Op → Outcome Data := Wayland.step rules

end Wayland.VirtualKeyboard
