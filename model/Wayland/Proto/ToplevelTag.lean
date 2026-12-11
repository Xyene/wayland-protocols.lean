import Wayland.Core
import Wayland.Wire.ToplevelTag

namespace Wayland.ToplevelTag

def managerInterface := "xdg_toplevel_tag_manager_v1"
def toplevelInterface := "xdg_toplevel"

structure Metadata where
  tag : Option String := none
  description : Option String := none
  deriving Repr, BEq

structure Data where
  metadata : Id → Metadata := fun _ => {}

inductive Field where
  | tag | description
  deriving Repr, BEq, DecidableEq

inductive Op where
  | set (field : Field) (toplevel : Id) (text : String)
  deriving Repr, BEq

abbrev TagWorld := World Data
abbrev TagState := State Data

def Data.set (d : Data) (id : Id) (metadata : Metadata) : Data :=
  {metadata := fun target => if target = id then metadata else d.metadata target}

def liveToplevel (w : TagWorld) (id : Id) : Bool :=
  w.liveRecipient ⟨id, toplevelInterface, "", []⟩

def metadataFor (w : TagWorld) (id : Id) : Option Metadata :=
  if liveToplevel w id then some (w.data.metadata id) else none

private def anchor (element quote : String) : XmlAnchor :=
  ⟨"wayland-protocols/staging/xdg-toplevel-tag/xdg-toplevel-tag-v1.xml", managerInterface, element, quote⟩

structure Binding where
  world : TagWorld
  manager : Id
  version : Nat

def bindManager : Clause Binding (Decision Data) where
  id := "xdg_toplevel_tag_manager_v1.bind.manager"
  xml := anchor "description" "This protocol allows clients to make this possible by setting a tag for toplevels."
  phase := .receiver
  guard := Guard.ofDecidable (fun c => c.version = Wire.xdg_toplevel_tag_manager_v1.version)
  effect c := .accept (c.world.put c.manager (.foreign managerInterface))

def destroyManager : Clause (TagWorld × Id) (Decision Data) where
  id := "xdg_toplevel_tag_manager_v1.destroy.keep_metadata"
  xml := anchor "request/destroy" "This request has no other effects."
  phase := .effect
  guard := Guard.ofDecidable (fun _ => True)
  effect c := .accept (c.1.kill c.2)

structure Setting where
  world : TagWorld
  field : Field
  toplevel : Id
  text : String

def invalidTarget : Clause Setting (Decision Data) where
  id := "xdg_toplevel_tag_manager_v1.set.invalid_toplevel"
  xml := ⟨"wayland/wayland.xml", "wl_display", "enum/error/entry/invalid_object", "server couldn't find object"⟩
  phase := .arguments
  guard := Guard.ofBool (fun c => !liveToplevel c.world c.toplevel)
  effect _ := badObject

def setTag : Clause Setting (Decision Data) where
  id := "xdg_toplevel_tag_manager_v1.set_toplevel_tag.set"
  xml := anchor "request/set_toplevel_tag" "Set a tag for a toplevel."
  phase := .arguments
  guard := Guard.ofBool (fun c => liveToplevel c.world c.toplevel && c.field == .tag)
  effect c :=
    let metadata := {c.world.data.metadata c.toplevel with tag := some c.text}
    .accept (c.world.withData (c.world.data.set c.toplevel metadata))

def setDescription : Clause Setting (Decision Data) where
  id := "xdg_toplevel_tag_manager_v1.set_toplevel_description.set"
  xml := anchor "request/set_toplevel_description" "Set a description for a toplevel."
  phase := .arguments
  guard := Guard.ofBool (fun c => liveToplevel c.world c.toplevel && c.field == .description)
  effect c :=
    let metadata := {c.world.data.metadata c.toplevel with description := some c.text}
    .accept (c.world.withData (c.world.data.set c.toplevel metadata))

def setterClauses := [invalidTarget, setTag, setDescription]

def setters (c : Setting) : Decision Data :=
  match Clause.active setterClauses .arguments [] c with
  | [clause] => Decision.ofClause clause c
  | _ => .gap {name := "toplevelTag.setterClausePartition"}

def rules : Rules Data Op := fun s id obj action => do
  if obj.iface != managerInterface then none else
  match action with
  | .core (.bind _ version) =>
    let c : Binding := ⟨s.world, id, version⟩
    return if bindManager.test c then Decision.ofClause bindManager c
      else .gap {name := "toplevelTag.versionEvidence"}
  | .core .destroy => return Decision.ofClause destroyManager (s.world, id)
  | .protocol (.set field toplevel text) => return setters ⟨s.world, field, toplevel, text⟩
  | _ => return badMethod

def retireMetadata (before after : TagWorld) (toplevel : Id) : TagWorld :=
  if liveToplevel before toplevel && !liveToplevel after toplevel then
    after.withData (after.data.set toplevel {})
  else after

end Wayland.ToplevelTag
