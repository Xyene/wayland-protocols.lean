import Std

namespace Wayland.Wire

-- The phantom index differentiates object and new_id targets at elaboration time.
structure ObjectRef (_interface : String) where
  id : UInt32
  deriving Repr, BEq
structure NewId (_interface : String) where
  id : UInt32
  deriving Repr, BEq
structure DynamicNewId where
  interface : String
  version : UInt32
  id : UInt32
  deriving Repr, BEq

structure ArgInfo where
  name : String
  wireType : String
  target : Option String
  enumRef : Option String
  allowNull : Bool
  deriving Repr

structure MessageInfo where
  name : String
  opcode : Nat
  since : Nat
  destructor : Bool
  args : List ArgInfo
  deriving Repr

end Wayland.Wire
