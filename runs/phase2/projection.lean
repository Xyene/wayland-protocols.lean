def roleProducer (iface name : String) (args : Array Json) : Option CoreOp := do
  let (surface, role, resource) ← match iface, name with
    | "wl_subcompositor", "get_subsurface" => some (1, "wl_subsurface", some 0)
    | "zwlr_layer_shell_v1", "get_layer_surface" => some (1, "zwlr_layer_surface_v1", some 0)
    | "ext_session_lock_v1", "get_lock_surface" => some (1, "ext_session_lock_surface_v1", some 0)
    | "wl_shell", "get_shell_surface" => some (1, "wl_shell_surface", some 0)
    | "zwp_input_method_v2", "get_input_popup_surface" => some (1, "zwp_input_popup_surface_v2", some 0)
    | "xwayland_shell_v1", "get_xwayland_surface" => some (1, "xwayland_surface_v1", some 0)
    | _, _ => none
  let obj ← nullable args[surface]!
  return .foreignRole obj (resource.map fun i => num args[i]!) role

