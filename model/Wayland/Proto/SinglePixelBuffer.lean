import Wayland.Core
import Wayland.Wire.SinglePixelBuffer

namespace Wayland.SinglePixelBuffer

def managerInterface := "wp_single_pixel_buffer_manager_v1"
def bufferInterface := "wl_buffer"

structure Pixel where
  red : UInt32
  green : UInt32
  blue : UInt32
  alpha : UInt32
  deriving Repr, BEq

structure Data where
  -- Exact encoded components, keyed by buffer incarnation. Like the shared
  -- extent, the pixel description can outlive the client-side proxy.
  pixels : Id → Option Pixel := fun _ => none

abbrev BufferWorld := World Data
abbrev BufferState := State Data

inductive Op where
  | create (buffer : Id) (pixel : Pixel)
  deriving Repr, BEq

private def anchor (element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/single-pixel-buffer/single-pixel-buffer-v1.xml",
    managerInterface, element, quote⟩

structure Binding where
  world : BufferWorld
  manager : Id
  version : Nat

def bindManager : Clause Binding (Decision Data) where
  id := "wp_single_pixel_buffer_manager_v1.bind.manager"
  xml := anchor "description"
    "The wp_single_pixel_buffer_manager_v1 interface is a factory for single-pixel buffers."
  phase := .receiver
  guard := Guard.ofDecidable (fun c => c.version = Wire.wp_single_pixel_buffer_manager_v1.version)
  effect c := .accept (c.world.put c.manager (.foreign managerInterface))

structure Construction where
  world : BufferWorld
  buffer : Id
  pixel : Pixel

def createBuffer : Clause Construction (Decision Data) where
  id := "wp_single_pixel_buffer_manager_v1.create_u32_rgba_buffer.create"
  xml := anchor "request/create_u32_rgba_buffer"
    "The width and height of the buffer are 1."
  phase := .arguments
  guard := Guard.ofBool (fun c => c.world.fresh c.buffer)
  effect c :=
    let world := (c.world.put c.buffer (.foreign bufferInterface)).setBufferExtent c.buffer (1, 1)
    let world := world.setBufferFormat c.buffer .singlePixelRgba
    .accept (world.withData {pixels := fun id =>
      if id = c.buffer then some c.pixel else c.world.data.pixels id})

def destroyManager : Clause (BufferWorld × Id) (Decision Data) where
  id := "wp_single_pixel_buffer_manager_v1.destroy.keep_buffers"
  xml := anchor "request/destroy" "The child objects created via this interface are unaffected."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

-- Shared wl_buffer lifetime dispatch owns the child interface. This factory
-- only handles requests on its own manager and contributes extent metadata.
def rules : Rules Data Op := fun s id obj action => do
  if obj.iface != managerInterface then none
  else
    match action with
    | .core (.bind _ version) =>
      let context : Binding := ⟨s.world, id, version⟩
      return if bindManager.test context then Decision.ofClause bindManager context
        else .gap {name := "singlePixelBuffer.unsupportedBindVersion"}
    | .protocol (.create buffer pixel) =>
      let context : Construction := ⟨s.world, buffer, pixel⟩
      return if createBuffer.test context then Decision.ofClause createBuffer context else badObject
    | .core .destroy => return Decision.ofClause destroyManager (s.world, id)
    | _ => return badMethod

def step := Wayland.step rules

end Wayland.SinglePixelBuffer
