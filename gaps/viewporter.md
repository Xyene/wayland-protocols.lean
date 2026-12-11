# Viewporter gaps

## Malformed setter after surface retirement

The viewport description says “If the wl_surface associated with the wp_viewport is destroyed, all wp_viewport requests except 'destroy' raise the protocol error no_surface.” The two setter descriptions separately require `bad_value` for dimensions outside their valid ranges. A legal prefix creates a viewport, destroys the surface and keeps the viewport resource. A malformed setter can then satisfy both error guards. The reflected witness `dead_surface_setter_overlaps` checks this prefix and both setter pairs. The decision requires a fatal error and leaves the identity open.

The archived surface-retirement control uses a valid destination size and reports `no_surface`. The archived negative-source control keeps its surface live and reports `bad_value`. [XML](../../../protocols/wayland-protocols/stable/viewporter/viewporter.xml#L115) · [Retirement recording](../runs/surface-timing/targeted/surface-timing/viewport-destroyed-surface/result.json) · [Negative-source recording](../runs/pilot/programs-all/00598/result.json)

## Fractional source outside the buffer

Without a destination, the viewport description requires `bad_size` when the crop width or height is fractional. It requires `out_of_buffer` when a source rectangle extends outside the non-null buffer. A crop at x=120 with width=12.5, y=0 and height=1 activates both error requirements on a 128×64 buffer at scale 1. `fractional_and_outside_overlap` checks the reachable prefix, and `commit_errors_distinct` checks the two error codes. The decision on this pair requires a fatal error and leaves the identity open.

The two isolated faults have recorded controls. One uses an in-bounds fractional source. The other uses an integral source extending beyond the buffer. [XML](../../../protocols/wayland-protocols/stable/viewporter/viewporter.xml#L88) · [Fractional recording](../runs/surface-timing/targeted/surface-timing/viewport-fractional-source/result.json) · [Bounds recording](../runs/surface-timing/targeted/surface-timing/viewport-bounds/result.json)

## Coverage boundaries

- Applying viewport state to a subsurface depends on the core update queue and effective synchronization mode. The viewport adapter returns inconclusive on a subsurface commit with nonempty pending or current crop state. The replay stopped at this boundary in 16 connection prefixes. [Wayland core commit](../../../protocols/wayland/wayland.xml#L1713) · [Replay](../runs/phase3-viewporter-worker/replay.tsv)
- Buffer extent comes from normalized buffer incarnation and dimension evidence. The model can check bounds for known supported geometry, and the XML expressly exempts null buffers from bounds errors. Unknown non-null geometry leaves bounds and its error precedence open. Buffer scale and transform are projected from accepted shared surface requests. [Viewport XML](../../../protocols/wayland-protocols/stable/viewporter/viewporter.xml#L100) · [Replay adapter](../model/Wayland/Proto/ViewporterReplay.lean)
- The archive exercises valid destination updates and the destination-unset sentinel. The `wp_viewport.set_destination.bad_value` clause has no fully attributed match in the covered prefixes. Neither error-precedence overlap has a dedicated recording. [Targeted controls](../targeted/surface-timing/)
