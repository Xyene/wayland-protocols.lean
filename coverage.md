# Recorded protocol coverage

The sweep replayed 4,546 inputs. It found 6,141
consistent, 79 divergent and 10,728
inconclusive connection prefixes.

A covered row has a processed request in at least one retained explanation
and evidence of processing. Accepted effects use a later confirmed sync.
Event clauses use accepted observed events. A matched error counts
as full when the code, interface and object
incarnation are known. The partial column counts programs with missing
error attribution and can overlap the full column. The first linked
program supplies one witness. Rows can come from the last explained prefix
of a connection whose full trace is divergent or inconclusive. Search
bounds and unsupported semantics can hide coverage.

## XML-backed clauses

557 of 876 registered clause IDs have full evidence.
9 IDs have a partial observation in at least one additional program.
34 clause IDs have a matched mandatory error with open identity.
A zero means no retained explanation with the required evidence. It can
also reflect a recorded violation of the clause. Legacy request branches
without clause IDs are outside this denominator. The error catalog below
can expose identities that lack evidence even in those legacy rules.

| Clause | Programs with full evidence | Programs with open error identity | Partial programs and full example |
| --- | ---: | ---: | --- |
| `data_control.device.data_offer.introduce` | 46 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.device.destroy` | 7 | 0 | 0 · [programs-all/00683.wlfz](programs-all/00683.wlfz) |
| `data_control.device.finished` | 0 | 0 | 0 |
| `data_control.device.primary_selection.replace_offer` | 69 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.device.primary_selection.version` | 69 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.device.selection.after_finished` | 0 | 0 | 0 |
| `data_control.device.selection.replace_offer` | 74 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.device.selection.used_source_before_enum` | 0 | 1 | 0 |
| `data_control.device.set_primary_selection.clear` | 2 | 0 | 0 · [programs-all/00395.wlfz](programs-all/00395.wlfz) |
| `data_control.device.set_primary_selection.unsupported` | 0 | 0 | 0 |
| `data_control.device.set_primary_selection.use_source` | 29 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.device.set_primary_selection.used_source` | 6 | 0 | 1 · [programs-all/00968.wlfz](programs-all/00968.wlfz) |
| `data_control.device.set_primary_selection.version` | 0 | 0 | 0 |
| `data_control.device.set_selection.clear` | 17 | 0 | 0 · [programs-all/00683.wlfz](programs-all/00683.wlfz) |
| `data_control.device.set_selection.use_source` | 29 | 0 | 0 · [programs-all/00683.wlfz](programs-all/00683.wlfz) |
| `data_control.device.set_selection.used_source` | 2 | 0 | 5 · [programs-all/01492.wlfz](programs-all/01492.wlfz) |
| `data_control.manager.bind` | 239 | 0 | 0 · [programs-all/00003.wlfz](programs-all/00003.wlfz) |
| `data_control.manager.create_data_source` | 71 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.manager.destroy` | 5 | 0 | 0 · [programs-all/00760.wlfz](programs-all/00760.wlfz) |
| `data_control.manager.get_data_device` | 67 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.offer.destroy` | 0 | 0 | 0 |
| `data_control.offer.offer.mime` | 39 | 0 | 0 · [programs-all/00567.wlfz](programs-all/00567.wlfz) |
| `data_control.offer.receive` | 15 | 0 | 0 · [programs-all/00683.wlfz](programs-all/00683.wlfz) |
| `data_control.offer.receive.inactive` | 0 | 0 | 0 |
| `data_control.offer.receive.unlisted_mime` | 5 | 0 | 0 · [programs-all/00760.wlfz](programs-all/00760.wlfz) |
| `data_control.source.cancelled` | 14 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `data_control.source.destroy` | 0 | 0 | 0 |
| `data_control.source.offer.after_clipboard` | 11 | 0 | 0 · [programs-all/00923.wlfz](programs-all/00923.wlfz) |
| `data_control.source.offer.after_primary` | 0 | 0 | 0 |
| `data_control.source.offer.mime` | 63 | 0 | 0 · [programs-all/00060.wlfz](programs-all/00060.wlfz) |
| `data_control.source.send` | 20 | 0 | 0 · [programs-all/00683.wlfz](programs-all/00683.wlfz) |
| `ext_foreign_toplevel_handle_v1.app_id.stage` | 43 | 0 | 0 · [programs-all/00252.wlfz](programs-all/00252.wlfz) |
| `ext_foreign_toplevel_handle_v1.closed.make_inert` | 16 | 0 | 0 · [programs-all/00680.wlfz](programs-all/00680.wlfz) |
| `ext_foreign_toplevel_handle_v1.destroy.handle` | 3 | 0 | 0 · [programs-all/01381.wlfz](programs-all/01381.wlfz) |
| `ext_foreign_toplevel_handle_v1.done.publish` | 55 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_foreign_toplevel_handle_v1.identifier.initial` | 55 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_foreign_toplevel_handle_v1.identifier.printable_ascii` | 55 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_foreign_toplevel_handle_v1.title.stage` | 47 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_foreign_toplevel_image_capture_source_manager_v1.create_source.toplevel` | 42 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_foreign_toplevel_image_capture_source_manager_v1.destroy.manager` | 0 | 0 | 0 |
| `ext_foreign_toplevel_list_v1.destroy.list` | 4 | 0 | 0 · [programs-all/00530.wlfz](programs-all/00530.wlfz) |
| `ext_foreign_toplevel_list_v1.finished.end_notifications` | 13 | 0 | 0 · [programs-all/01381.wlfz](programs-all/01381.wlfz) |
| `ext_foreign_toplevel_list_v1.stop.notifications` | 8 | 0 | 0 · [programs-all/01381.wlfz](programs-all/01381.wlfz) |
| `ext_foreign_toplevel_list_v1.stop.repeated` | 0 | 0 | 0 |
| `ext_foreign_toplevel_list_v1.toplevel.introduce` | 55 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_idle_notification_v1.destroy.retire` | 8 | 0 | 0 · [programs-all/00553.wlfz](programs-all/00553.wlfz) |
| `ext_idle_notification_v1.idled.elapsed_input_only` | 12 | 0 | 0 · [programs-all/00666.wlfz](programs-all/00666.wlfz) |
| `ext_idle_notification_v1.idled.elapsed_without_inhibition` | 16 | 0 | 0 · [programs-all/00553.wlfz](programs-all/00553.wlfz) |
| `ext_idle_notification_v1.resumed.activity` | 8 | 0 | 0 · [programs-all/00553.wlfz](programs-all/00553.wlfz) |
| `ext_idle_notification_v1.resumed.inhibition_started` | 0 | 0 | 0 |
| `ext_idle_notifier_v1.bind.manager` | 52 | 0 | 0 · [programs-all/00071.wlfz](programs-all/00071.wlfz) |
| `ext_idle_notifier_v1.bind.unsupported_version` | 0 | 1 | 0 |
| `ext_idle_notifier_v1.create.invalid_object_arguments` | 0 | 0 | 0 |
| `ext_idle_notifier_v1.destroy.keep_notifications` | 5 | 0 | 0 · [programs-all/00553.wlfz](programs-all/00553.wlfz) |
| `ext_idle_notifier_v1.get_idle_notification.create` | 22 | 0 | 0 · [programs-all/00553.wlfz](programs-all/00553.wlfz) |
| `ext_idle_notifier_v1.get_input_idle_notification.create` | 17 | 0 | 0 · [programs-all/00811.wlfz](programs-all/00811.wlfz) |
| `ext_idle_notifier_v1.get_input_idle_notification.unsupported_version` | 0 | 0 | 0 |
| `ext_image_capture_source_v1.destroy.source` | 7 | 0 | 0 · [programs-all/00546.wlfz](programs-all/00546.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.destroy.cursor` | 0 | 0 | 0 |
| `ext_image_copy_capture_cursor_session_v1.enter.crossing` | 8 | 0 | 0 · [programs-all/00113.wlfz](programs-all/00113.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.get_capture_session.duplicate_session` | 9 | 0 | 0 · [programs-all/00809.wlfz](programs-all/00809.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.get_capture_session.session` | 5 | 0 | 0 · [programs-all/00572.wlfz](programs-all/00572.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.hotspot.defer` | 8 | 0 | 0 · [programs-all/00113.wlfz](programs-all/00113.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.leave.crossing` | 4 | 0 | 0 · [programs-all/00113.wlfz](programs-all/00113.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.position.inside` | 8 | 0 | 0 · [programs-all/00113.wlfz](programs-all/00113.wlfz) |
| `ext_image_copy_capture_frame_v1.attach_buffer.already_captured` | 0 | 0 | 0 |
| `ext_image_copy_capture_frame_v1.attach_buffer.replace` | 1 | 0 | 0 · [programs-all/00680.wlfz](programs-all/00680.wlfz) |
| `ext_image_copy_capture_frame_v1.capture.already_captured` | 1 | 0 | 0 · [programs-all/04333.wlfz](programs-all/04333.wlfz) |
| `ext_image_copy_capture_frame_v1.capture.begin` | 1 | 0 | 0 · [programs-all/00680.wlfz](programs-all/00680.wlfz) |
| `ext_image_copy_capture_frame_v1.capture.no_buffer` | 5 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_frame_v1.damage.before_ready` | 14 | 0 | 0 · [programs-all/00312.wlfz](programs-all/00312.wlfz) |
| `ext_image_copy_capture_frame_v1.damage_buffer.accumulate` | 0 | 0 | 0 |
| `ext_image_copy_capture_frame_v1.damage_buffer.already_captured` | 0 | 0 | 0 |
| `ext_image_copy_capture_frame_v1.damage_buffer.invalid_buffer_damage` | 9 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_frame_v1.destroy.frame` | 0 | 0 | 0 |
| `ext_image_copy_capture_frame_v1.failed.terminal` | 16 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_image_copy_capture_frame_v1.presentation_time.before_ready` | 14 | 0 | 0 · [programs-all/00312.wlfz](programs-all/00312.wlfz) |
| `ext_image_copy_capture_frame_v1.ready.after_metadata` | 14 | 0 | 0 · [programs-all/00312.wlfz](programs-all/00312.wlfz) |
| `ext_image_copy_capture_frame_v1.transform.before_ready` | 14 | 0 | 0 · [programs-all/00312.wlfz](programs-all/00312.wlfz) |
| `ext_image_copy_capture_manager_v1.create_pointer_cursor_session.cursor` | 6 | 0 | 0 · [programs-all/00514.wlfz](programs-all/00514.wlfz) |
| `ext_image_copy_capture_manager_v1.create_session.invalid_option` | 0 | 0 | 0 |
| `ext_image_copy_capture_manager_v1.create_session.session` | 59 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_manager_v1.destroy.manager` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.buffer_size.one_in_batch` | 61 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_session_v1.create_frame.duplicate_frame` | 12 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_session_v1.create_frame.frame` | 2 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_session_v1.destroy.keep_frames` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.dmabuf_device.at_most_one` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.dmabuf_format.advertise` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.done.complete_batch` | 61 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_session_v1.shm_format.advertise` | 59 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_session_v1.stopped.output_removal_timing` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.stopped.unavailable` | 17 | 0 | 0 · [programs-all/00113.wlfz](programs-all/00113.wlfz) |
| `ext_output_image_capture_source_manager_v1.create_source.output` | 38 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_output_image_capture_source_manager_v1.destroy.manager` | 0 | 0 | 0 |
| `ext_session_lock_manager_v1.destroy.retire` | 10 | 0 | 0 · [programs-all/00137.wlfz](programs-all/00137.wlfz) |
| `ext_session_lock_manager_v1.lock.create` | 115 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `ext_session_lock_surface_v1.ack_configure.consume` | 32 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `ext_session_lock_surface_v1.ack_configure.invalid_serial` | 3 | 0 | 0 · [programs-all/02471.wlfz](programs-all/02471.wlfz) |
| `ext_session_lock_surface_v1.commit.commit_before_first_ack` | 3 | 1 | 0 · [programs-all/01482.wlfz](programs-all/01482.wlfz) |
| `ext_session_lock_surface_v1.commit.content` | 31 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `ext_session_lock_surface_v1.commit.dimensions_mismatch` | 5 | 1 | 0 · [programs-all/00655.wlfz](programs-all/00655.wlfz) |
| `ext_session_lock_surface_v1.commit.null_buffer` | 3 | 1 | 0 · [programs-all/01482.wlfz](programs-all/01482.wlfz) |
| `ext_session_lock_surface_v1.destroy.retire` | 4 | 0 | 0 · [programs-all/04093.wlfz](programs-all/04093.wlfz) |
| `ext_session_lock_v1.destroy.invalid_destroy` | 0 | 0 | 8 |
| `ext_session_lock_v1.destroy.retire` | 1 | 0 | 0 · [programs-all/01401.wlfz](programs-all/01401.wlfz) |
| `ext_session_lock_v1.get_lock_surface.already_constructed` | 1 | 0 | 0 · [programs-all/03753.wlfz](programs-all/03753.wlfz) |
| `ext_session_lock_v1.get_lock_surface.configure` | 80 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `ext_session_lock_v1.get_lock_surface.duplicate_output` | 4 | 0 | 0 · [programs-all/00528.wlfz](programs-all/00528.wlfz) |
| `ext_session_lock_v1.get_lock_surface.role` | 1 | 0 | 0 · [targeted/session-lock/subsurface-role-conflict.wlfz](targeted/session-lock/subsurface-role-conflict.wlfz) |
| `ext_session_lock_v1.unlock_and_destroy.invalid_unlock` | 0 | 0 | 0 |
| `ext_session_lock_v1.unlock_and_destroy.retire` | 24 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `ext_transient_seat_manager_v1.bind.manager` | 129 | 0 | 0 · [programs-all/00006.wlfz](programs-all/00006.wlfz) |
| `ext_transient_seat_manager_v1.create.allowed` | 117 | 0 | 0 · [programs-all/00006.wlfz](programs-all/00006.wlfz) |
| `ext_transient_seat_manager_v1.create.denied` | 0 | 0 | 0 |
| `ext_transient_seat_manager_v1.destroy.frame_handles` | 9 | 0 | 0 · [programs-all/00164.wlfz](programs-all/00164.wlfz) |
| `ext_transient_seat_v1.denied.once` | 0 | 0 | 0 |
| `ext_transient_seat_v1.destroy.remove_seat` | 55 | 0 | 0 · [programs-all/00006.wlfz](programs-all/00006.wlfz) |
| `ext_transient_seat_v1.ready.advertised_seat` | 117 | 0 | 0 · [programs-all/00006.wlfz](programs-all/00006.wlfz) |
| `ext_workspace_group_handle_v1.capabilities.ignore_unsupported` | 0 | 0 | 0 |
| `ext_workspace_group_handle_v1.capabilities.replace` | 72 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `ext_workspace_group_handle_v1.create_workspace.stage` | 9 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_group_handle_v1.destroy.retire` | 0 | 0 | 0 |
| `ext_workspace_group_handle_v1.output_enter.add` | 9 | 0 | 0 · [programs-all/00714.wlfz](programs-all/00714.wlfz) |
| `ext_workspace_group_handle_v1.output_leave.remove` | 0 | 0 | 0 |
| `ext_workspace_group_handle_v1.removed.ignore` | 0 | 0 | 0 |
| `ext_workspace_group_handle_v1.removed.make_inert` | 7 | 0 | 0 · [programs-all/01081.wlfz](programs-all/01081.wlfz) |
| `ext_workspace_group_handle_v1.workspace_enter.add` | 72 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `ext_workspace_group_handle_v1.workspace_leave.remove` | 16 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_handle_v1.activate.stage` | 9 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_handle_v1.assign.stage` | 9 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_handle_v1.capabilities.ignore_unsupported` | 8 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_handle_v1.capabilities.replace` | 75 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `ext_workspace_handle_v1.coordinates.replace` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.deactivate.stage` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.destroy.retire` | 6 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_handle_v1.id.assign_once` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.name.replace` | 75 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `ext_workspace_handle_v1.remove.stage` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.removed.ignore` | 7 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_handle_v1.removed.make_inert` | 16 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_handle_v1.state.replace` | 75 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `ext_workspace_manager_v1.bind.create` | 62 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_manager_v1.commit.apply_batch` | 26 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_manager_v1.done.publish` | 78 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `ext_workspace_manager_v1.finished.retire` | 32 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_manager_v1.stop.invalid_object` | 2 | 0 | 0 · [programs-all/02545.wlfz](programs-all/02545.wlfz) |
| `ext_workspace_manager_v1.stop.request_finished` | 32 | 0 | 0 · [programs-all/00159.wlfz](programs-all/00159.wlfz) |
| `ext_workspace_manager_v1.workspace.announce_unassigned` | 75 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `ext_workspace_manager_v1.workspace_group.announce` | 72 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `foreign_toplevel.manager.bind` | 140 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `org_kde_kwin_server_decoration.release.retire` | 3 | 0 | 0 · [programs-all/01357.wlfz](programs-all/01357.wlfz) |
| `org_kde_kwin_server_decoration.request_mode.acknowledge` | 7 | 0 | 0 · [programs-all/01144.wlfz](programs-all/01144.wlfz) |
| `org_kde_kwin_server_decoration.request_mode.dead_surface` | 0 | 0 | 0 |
| `org_kde_kwin_server_decoration.request_mode.unknown_mode` | 0 | 0 | 0 |
| `org_kde_kwin_server_decoration_manager.bind.default_mode` | 41 | 0 | 0 · [programs-all/00445.wlfz](programs-all/00445.wlfz) |
| `org_kde_kwin_server_decoration_manager.create.duplicate` | 0 | 0 | 0 |
| `org_kde_kwin_server_decoration_manager.create.initial_mode` | 12 | 0 | 0 · [programs-all/00445.wlfz](programs-all/00445.wlfz) |
| `wl_buffer.destroy.retire` | 66 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `wl_buffer.release.multiple_surfaces` | 1 | 0 | 0 · [programs-all/01284.wlfz](programs-all/01284.wlfz) |
| `wl_buffer.release.single_surface` | 363 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_data_device.release.destroy` | 1 | 0 | 0 · [programs-all/03247.wlfz](programs-all/03247.wlfz) |
| `wl_data_device.set_selection.drag_source` | 0 | 0 | 0 |
| `wl_data_device.set_selection.select` | 17 | 0 | 0 · [programs-all/01977.wlfz](programs-all/01977.wlfz) |
| `wl_data_device.set_selection.unset` | 5 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `wl_data_device.start_drag.invalid_grab` | 0 | 0 | 0 |
| `wl_data_device.start_drag.role` | 0 | 0 | 0 |
| `wl_data_device.start_drag.start` | 0 | 0 | 0 |
| `wl_data_device_manager.create_data_source.create` | 26 | 0 | 0 · [programs-all/00437.wlfz](programs-all/00437.wlfz) |
| `wl_data_device_manager.get_data_device.create` | 54 | 0 | 0 · [programs-all/00114.wlfz](programs-all/00114.wlfz) |
| `wl_data_device_manager.release.destroy` | 0 | 0 | 0 |
| `wl_data_offer.accept.record` | 0 | 0 | 0 |
| `wl_data_offer.destroy.destroy` | 1 | 0 | 0 · [targeted/data-device/selection-copy.wlfz](targeted/data-device/selection-copy.wlfz) |
| `wl_data_offer.finish.complete` | 0 | 0 | 0 |
| `wl_data_offer.finish.invalid_finish` | 1 | 0 | 0 · [targeted/data-device/selection-finish.wlfz](targeted/data-device/selection-finish.wlfz) |
| `wl_data_offer.finish.requests_after_finish` | 0 | 0 | 0 |
| `wl_data_offer.finish.untimely` | 0 | 0 | 0 |
| `wl_data_offer.receive.transfer` | 1 | 0 | 0 · [targeted/data-device/selection-copy.wlfz](targeted/data-device/selection-copy.wlfz) |
| `wl_data_offer.set_actions.ask_outside_source_mask` | 0 | 0 | 0 |
| `wl_data_offer.set_actions.invalid_action` | 0 | 1 | 0 |
| `wl_data_offer.set_actions.invalid_action_mask` | 0 | 1 | 0 |
| `wl_data_offer.set_actions.invalid_offer` | 1 | 2 | 0 · [targeted/data-device/selection-set-actions.wlfz](targeted/data-device/selection-set-actions.wlfz) |
| `wl_data_offer.set_actions.negotiate` | 0 | 0 | 0 |
| `wl_data_source.destroy.cancel` | 2 | 0 | 0 · [programs-all/03247.wlfz](programs-all/03247.wlfz) |
| `wl_data_source.offer.advertise` | 23 | 0 | 0 · [programs-all/00437.wlfz](programs-all/00437.wlfz) |
| `wl_data_source.set_actions.invalid_action_mask` | 5 | 0 | 0 · [programs-all/02449.wlfz](programs-all/02449.wlfz) |
| `wl_data_source.set_actions.record` | 2 | 0 | 0 · [programs-all/00907.wlfz](programs-all/00907.wlfz) |
| `wl_data_source.set_actions.timing` | 0 | 2 | 0 |
| `wl_display.get_registry.create` | 19 | 0 | 0 · [programs-all/00063.wlfz](programs-all/00063.wlfz) |
| `wl_fixes.ack_global_remove.acknowledge` | 0 | 0 | 0 |
| `wl_fixes.ack_global_remove.invalid_ack_remove` | 0 | 0 | 0 |
| `wl_fixes.ack_global_remove.version` | 0 | 0 | 0 |
| `wl_fixes.ack_global_remove.without_notice` | 0 | 0 | 0 |
| `wl_fixes.bind.unsupported_version` | 0 | 8 | 0 |
| `wl_fixes.bind.version` | 50 | 0 | 0 · [programs-all/00063.wlfz](programs-all/00063.wlfz) |
| `wl_fixes.destroy.retire` | 6 | 0 | 0 · [programs-all/01755.wlfz](programs-all/01755.wlfz) |
| `wl_fixes.destroy_registry.retire_registry` | 19 | 0 | 0 · [programs-all/00063.wlfz](programs-all/00063.wlfz) |
| `wl_fixes.registry.invalid_argument` | 0 | 0 | 0 |
| `wl_keyboard.enter.assign_focus` | 134 | 0 | 0 · [programs-all/00057.wlfz](programs-all/00057.wlfz) |
| `wl_keyboard.key.press` | 37 | 0 | 0 · [programs-all/00967.wlfz](programs-all/00967.wlfz) |
| `wl_keyboard.key.release` | 18 | 0 | 0 · [programs-all/01183.wlfz](programs-all/01183.wlfz) |
| `wl_keyboard.key.repeat` | 0 | 0 | 0 |
| `wl_keyboard.key.repeat_info_precedes_press` | 37 | 0 | 0 · [programs-all/00967.wlfz](programs-all/00967.wlfz) |
| `wl_keyboard.key.require_focus` | 37 | 0 | 0 · [programs-all/00967.wlfz](programs-all/00967.wlfz) |
| `wl_keyboard.leave.clear_focus` | 56 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `wl_keyboard.release.destroy` | 16 | 0 | 0 · [programs-all/00071.wlfz](programs-all/00071.wlfz) |
| `wl_keyboard.repeat_info.nonnegative` | 226 | 0 | 0 · [programs-all/00057.wlfz](programs-all/00057.wlfz) |
| `wl_output.bind.create` | 437 | 0 | 0 · [programs-all/00002.wlfz](programs-all/00002.wlfz) |
| `wl_output.description.stage` | 387 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `wl_output.done.publish` | 436 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `wl_output.geometry.stage` | 473 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `wl_output.mode.stage_current` | 473 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `wl_output.name.stage_once` | 387 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `wl_output.release.retire` | 47 | 0 | 0 · [programs-all/00002.wlfz](programs-all/00002.wlfz) |
| `wl_output.scale.stage_positive` | 436 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `wl_pointer.axis.satisfy_pairing` | 1 | 0 | 0 · [programs-all/03826.wlfz](programs-all/03826.wlfz) |
| `wl_pointer.axis_discrete.one_per_axis` | 0 | 0 | 0 |
| `wl_pointer.axis_discrete.version` | 0 | 0 | 0 |
| `wl_pointer.axis_relative_direction.expect_axis` | 1 | 0 | 0 · [programs-all/03826.wlfz](programs-all/03826.wlfz) |
| `wl_pointer.axis_source.one_per_frame` | 2 | 0 | 0 · [programs-all/03826.wlfz](programs-all/03826.wlfz) |
| `wl_pointer.axis_value120.nonzero` | 1 | 0 | 0 · [programs-all/03826.wlfz](programs-all/03826.wlfz) |
| `wl_pointer.enter.assign_focus` | 141 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `wl_pointer.frame.close_axes` | 141 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `wl_pointer.leave.clear_focus` | 83 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `wl_pointer.release.destroy` | 0 | 0 | 0 |
| `wl_pointer.set_cursor.assign` | 31 | 0 | 0 · [programs-all/00145.wlfz](programs-all/00145.wlfz) |
| `wl_pointer.set_cursor.ignore_serial` | 19 | 0 | 0 · [programs-all/00481.wlfz](programs-all/00481.wlfz) |
| `wl_pointer.set_cursor.role` | 0 | 0 | 0 |
| `wl_pointer.warp.exclude_enter_or_motion` | 141 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `wl_pointer.warp.mark_frame` | 0 | 0 | 0 |
| `wl_registry.bind.seat` | 1159 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `wl_registry.global.transient_seat_advertisement` | 3807 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_registry.global_remove.fixes_acknowledgment` | 0 | 0 | 0 |
| `wl_registry.global_remove.output_incarnations` | 12 | 0 | 0 · [programs-all/00113.wlfz](programs-all/00113.wlfz) |
| `wl_registry.global_remove.transient_seat_advertisement` | 84 | 0 | 0 · [programs-all/00006.wlfz](programs-all/00006.wlfz) |
| `wl_registry.global_remove.transient_seat_inert` | 50 | 0 | 0 · [programs-all/00006.wlfz](programs-all/00006.wlfz) |
| `wl_seat.capabilities.replace` | 1227 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `wl_seat.get_device.removed_global` | 0 | 0 | 0 |
| `wl_seat.get_keyboard.initialize` | 242 | 0 | 0 · [programs-all/00057.wlfz](programs-all/00057.wlfz) |
| `wl_seat.get_keyboard.missing_capability` | 211 | 0 | 0 · [programs-all/00001.wlfz](programs-all/00001.wlfz) |
| `wl_seat.get_pointer.initialize` | 245 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `wl_seat.get_pointer.missing_capability` | 313 | 0 | 1 · [programs-all/00001.wlfz](programs-all/00001.wlfz) |
| `wl_seat.get_touch.initialize` | 1 | 0 | 0 · [programs-all/00548.wlfz](programs-all/00548.wlfz) |
| `wl_seat.get_touch.missing_capability` | 123 | 0 | 0 · [programs-all/00009.wlfz](programs-all/00009.wlfz) |
| `wl_seat.name.global_identity` | 1214 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `wl_seat.name.once` | 1214 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `wl_seat.release.destroy` | 2 | 0 | 0 · [targeted/tablet-v2/bind-teardown.wlfz](targeted/tablet-v2/bind-teardown.wlfz) |
| `wl_shm.bind.resource` | 1991 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_shm.create_pool.create` | 1844 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_shm.create_pool.invalid_fd` | 8 | 31 | 0 · [programs-all/01386.wlfz](programs-all/01386.wlfz) |
| `wl_shm.create_pool.invalid_size` | 30 | 31 | 0 · [programs-all/00005.wlfz](programs-all/00005.wlfz) |
| `wl_shm.format.advertise` | 2066 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_shm.release.retire` | 0 | 0 | 0 |
| `wl_shm_pool.create_buffer.create` | 1791 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_shm_pool.create_buffer.extent_unresolved` | 0 | 37 | 0 |
| `wl_shm_pool.create_buffer.invalid_bounds` | 0 | 96 | 0 |
| `wl_shm_pool.create_buffer.overlapping_rows` | 0 | 0 | 0 |
| `wl_shm_pool.create_buffer.unadvertised_format` | 0 | 96 | 0 |
| `wl_shm_pool.destroy.retire` | 4 | 0 | 0 · [programs-all/01124.wlfz](programs-all/01124.wlfz) |
| `wl_shm_pool.resize.grow` | 14 | 0 | 0 · [programs-all/00454.wlfz](programs-all/00454.wlfz) |
| `wl_shm_pool.resize.non_growing` | 0 | 0 | 0 |
| `wl_shm_pool.resize.unmapped_extent` | 0 | 0 | 0 |
| `wl_subcompositor.destroy.unbind` | 3 | 0 | 0 · [programs-all/01284.wlfz](programs-all/01284.wlfz) |
| `wl_subcompositor.get_subsurface.conflicting_role` | 2 | 0 | 0 · [programs-all/03340.wlfz](programs-all/03340.wlfz) |
| `wl_subcompositor.get_subsurface.create` | 124 | 0 | 0 · [programs-all/00021.wlfz](programs-all/00021.wlfz) |
| `wl_subcompositor.get_subsurface.invalid_object` | 0 | 0 | 0 |
| `wl_subcompositor.get_subsurface.invalid_parent` | 5 | 2 | 0 · [programs-all/00458.wlfz](programs-all/00458.wlfz) |
| `wl_subcompositor.get_subsurface.live_role` | 3 | 2 | 0 · [programs-all/00458.wlfz](programs-all/00458.wlfz) |
| `wl_subsurface.commit.dcu` | 33 | 0 | 0 · [programs-all/00271.wlfz](programs-all/00271.wlfz) |
| `wl_subsurface.commit.orphan` | 0 | 0 | 0 |
| `wl_subsurface.commit.scu` | 79 | 0 | 0 · [programs-all/00021.wlfz](programs-all/00021.wlfz) |
| `wl_subsurface.destroy.unlink` | 9 | 0 | 0 · [programs-all/00962.wlfz](programs-all/00962.wlfz) |
| `wl_subsurface.offset.ignore` | 4 | 0 | 0 · [programs-all/01905.wlfz](programs-all/01905.wlfz) |
| `wl_subsurface.place.bad_surface` | 14 | 0 | 0 · [programs-all/00610.wlfz](programs-all/00610.wlfz) |
| `wl_subsurface.place.orphan` | 0 | 0 | 0 |
| `wl_subsurface.place_above.pending` | 14 | 0 | 0 · [programs-all/00962.wlfz](programs-all/00962.wlfz) |
| `wl_subsurface.place_below.pending` | 15 | 0 | 0 · [programs-all/00786.wlfz](programs-all/00786.wlfz) |
| `wl_subsurface.set_desync.desynchronize` | 40 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wl_subsurface.set_mode.orphan` | 0 | 0 | 0 |
| `wl_subsurface.set_position.orphan` | 0 | 0 | 0 |
| `wl_subsurface.set_position.pending` | 89 | 0 | 0 · [programs-all/00021.wlfz](programs-all/00021.wlfz) |
| `wl_subsurface.set_sync.synchronize` | 11 | 0 | 0 · [programs-all/00973.wlfz](programs-all/00973.wlfz) |
| `wl_surface.attach.invalid_offset` | 18 | 4 | 0 · [programs-all/00529.wlfz](programs-all/00529.wlfz) |
| `wl_surface.commit.destroyed_pending_buffer` | 0 | 0 | 0 |
| `wl_surface.commit.invalid_size` | 5 | 1 | 0 · [programs-all/00555.wlfz](programs-all/00555.wlfz) |
| `wl_surface.commit.shm_buffer_use` | 1633 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_surface.destroy.defunct_role_object` | 0 | 0 | 6 |
| `wl_surface.set_buffer_scale.invalid_scale` | 84 | 0 | 1 · [programs-all/00091.wlfz](programs-all/00091.wlfz) |
| `wl_surface.set_buffer_scale.pending` | 815 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `wl_surface.set_buffer_transform.invalid_transform` | 3 | 0 | 0 · [programs-all/00529.wlfz](programs-all/00529.wlfz) |
| `wl_touch.cancel.release_contacts` | 0 | 0 | 0 |
| `wl_touch.down.allocate_contact` | 0 | 0 | 0 |
| `wl_touch.frame.nonempty` | 0 | 0 | 0 |
| `wl_touch.motion.require_contact` | 0 | 0 | 0 |
| `wl_touch.orientation.require_contact` | 0 | 0 | 0 |
| `wl_touch.release.destroy` | 0 | 0 | 0 |
| `wl_touch.shape.require_contact` | 0 | 0 | 0 |
| `wl_touch.up.release_contact` | 0 | 0 | 0 |
| `wp_alpha_modifier_surface_v1.destroy.reset_pending` | 10 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_alpha_modifier_surface_v1.request.no_surface` | 2 | 0 | 0 · [programs-all/00790.wlfz](programs-all/00790.wlfz) |
| `wp_alpha_modifier_surface_v1.set_multiplier.pending` | 21 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_alpha_modifier_v1.destroy.keep_children` | 4 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_alpha_modifier_v1.get_surface.already_constructed` | 2 | 0 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_alpha_modifier_v1.get_surface.associate` | 25 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_color_representation_manager_v1.bind.initialize` | 48 | 0 | 0 · [programs-all/00491.wlfz](programs-all/00491.wlfz) |
| `wp_color_representation_manager_v1.bind.unsupported_version` | 0 | 0 | 0 |
| `wp_color_representation_manager_v1.destroy.keep_children` | 0 | 0 | 0 |
| `wp_color_representation_manager_v1.done.seal` | 64 | 0 | 0 · [programs-all/00145.wlfz](programs-all/00145.wlfz) |
| `wp_color_representation_manager_v1.get_surface.associate` | 26 | 0 | 0 · [programs-all/00491.wlfz](programs-all/00491.wlfz) |
| `wp_color_representation_manager_v1.get_surface.surface_exists` | 1 | 0 | 0 · [programs-all/01005.wlfz](programs-all/01005.wlfz) |
| `wp_color_representation_manager_v1.supported_alpha_mode.once` | 64 | 0 | 0 · [programs-all/00145.wlfz](programs-all/00145.wlfz) |
| `wp_color_representation_manager_v1.supported_coefficients_and_ranges.once` | 64 | 0 | 0 · [programs-all/00145.wlfz](programs-all/00145.wlfz) |
| `wp_color_representation_surface_v1.commit.chroma_pixel_format` | 0 | 0 | 0 |
| `wp_color_representation_surface_v1.commit.matrix_pixel_format` | 0 | 0 | 0 |
| `wp_color_representation_surface_v1.destroy.reset_pending` | 6 | 0 | 0 · [programs-all/01281.wlfz](programs-all/01281.wlfz) |
| `wp_color_representation_surface_v1.set.inert` | 3 | 7 | 0 · [programs-all/00607.wlfz](programs-all/00607.wlfz) |
| `wp_color_representation_surface_v1.set_alpha_mode.alpha_mode` | 4 | 0 | 0 · [programs-all/01653.wlfz](programs-all/01653.wlfz) |
| `wp_color_representation_surface_v1.set_alpha_mode.pending` | 11 | 0 | 0 · [programs-all/00571.wlfz](programs-all/00571.wlfz) |
| `wp_color_representation_surface_v1.set_chroma_location.chroma_location` | 1 | 0 | 0 · [programs-all/02943.wlfz](programs-all/02943.wlfz) |
| `wp_color_representation_surface_v1.set_chroma_location.pending` | 5 | 0 | 0 · [programs-all/00491.wlfz](programs-all/00491.wlfz) |
| `wp_color_representation_surface_v1.set_coefficients_and_range.coefficients` | 2 | 3 | 0 · [programs-all/00790.wlfz](programs-all/00790.wlfz) |
| `wp_color_representation_surface_v1.set_coefficients_and_range.pending` | 3 | 0 | 0 · [programs-all/00491.wlfz](programs-all/00491.wlfz) |
| `wp_content_type_manager_v1.bind.manager` | 63 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_content_type_manager_v1.bind.unsupported_version` | 0 | 5 | 0 |
| `wp_content_type_manager_v1.destroy.keep_children` | 4 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_content_type_manager_v1.get_surface_content_type.already_constructed` | 1 | 0 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_content_type_manager_v1.get_surface_content_type.associate` | 18 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_content_type_v1.destroy.inert` | 0 | 0 | 0 |
| `wp_content_type_v1.destroy.reset_pending` | 10 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_content_type_v1.set_content_type.inert` | 0 | 0 | 0 |
| `wp_content_type_v1.set_content_type.pending` | 15 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_content_type_v1.set_content_type.unlisted_type` | 0 | 0 | 0 |
| `wp_cursor_shape_device_v1.destroy.retire` | 2 | 0 | 0 · [programs-all/01691.wlfz](programs-all/01691.wlfz) |
| `wp_cursor_shape_device_v1.pointer_capability_removed.inert` | 3 | 0 | 0 · [programs-all/01691.wlfz](programs-all/01691.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.ignore_serial` | 0 | 0 | 0 |
| `wp_cursor_shape_device_v1.set_shape.inert` | 2 | 0 | 0 · [programs-all/01691.wlfz](programs-all/01691.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.invalid_shape` | 3 | 0 | 0 · [programs-all/01653.wlfz](programs-all/01653.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.replace` | 5 | 0 | 0 · [programs-all/00522.wlfz](programs-all/00522.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.unfocused` | 0 | 0 | 0 |
| `wp_cursor_shape_device_v1.tablet_removed.inert` | 0 | 0 | 0 |
| `wp_cursor_shape_manager_v1.bind.manager` | 224 | 0 | 0 · [programs-all/00056.wlfz](programs-all/00056.wlfz) |
| `wp_cursor_shape_manager_v1.destroy.retire` | 2 | 0 | 0 · [programs-all/01691.wlfz](programs-all/01691.wlfz) |
| `wp_cursor_shape_manager_v1.get_pointer.create` | 18 | 0 | 0 · [programs-all/00522.wlfz](programs-all/00522.wlfz) |
| `wp_cursor_shape_manager_v1.get_tablet_tool_v2.create` | 0 | 0 | 0 |
| `wp_fractional_scale_manager_v1.destroy.keep_children` | 3 | 0 | 0 · [programs-all/01160.wlfz](programs-all/01160.wlfz) |
| `wp_fractional_scale_manager_v1.get_fractional_scale.associate` | 21 | 0 | 0 · [programs-all/00756.wlfz](programs-all/00756.wlfz) |
| `wp_fractional_scale_manager_v1.get_fractional_scale.fractional_scale_exists` | 2 | 0 | 0 · [programs-all/01554.wlfz](programs-all/01554.wlfz) |
| `wp_fractional_scale_v1.destroy.detach` | 17 | 0 | 0 · [programs-all/00756.wlfz](programs-all/00756.wlfz) |
| `wp_fractional_scale_v1.preferred_scale.suggestion` | 10 | 0 | 0 · [programs-all/01160.wlfz](programs-all/01160.wlfz) |
| `wp_presentation.bind.clock` | 49 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation.clock_id.stable` | 56 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation.destroy.preserve_feedback` | 1 | 0 | 0 · [targeted/surface-timing/presentation-same-submission.wlfz](targeted/surface-timing/presentation-same-submission.wlfz) |
| `wp_presentation.feedback.create` | 32 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation.feedback.same_submission` | 4 | 0 | 0 · [programs-all/01518.wlfz](programs-all/01518.wlfz) |
| `wp_presentation_feedback.commit.associate` | 21 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation_feedback.discarded.unshown` | 16 | 0 | 0 · [programs-all/00571.wlfz](programs-all/00571.wlfz) |
| `wp_presentation_feedback.done.retire` | 20 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation_feedback.presented.negotiated_flags` | 5 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation_feedback.presented.refresh_with_rate_flag` | 5 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation_feedback.presented.submitted` | 5 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation_feedback.presented.timestamp` | 5 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_presentation_feedback.surface_destroy.discard_pending` | 1 | 0 | 0 · [targeted/surface-timing/presentation-destroy-pending.wlfz](targeted/surface-timing/presentation-destroy-pending.wlfz) |
| `wp_presentation_feedback.sync_output.alias` | 3 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `wp_security_context_manager_v1.bind.manager` | 53 | 0 | 0 · [programs-all/00203.wlfz](programs-all/00203.wlfz) |
| `wp_security_context_manager_v1.close_fd.stop_accepting` | 0 | 0 | 0 |
| `wp_security_context_manager_v1.create_listener.create` | 33 | 0 | 0 · [programs-all/00203.wlfz](programs-all/00203.wlfz) |
| `wp_security_context_manager_v1.create_listener.invalid_listen_fd` | 4 | 0 | 0 · [programs-all/01133.wlfz](programs-all/01133.wlfz) |
| `wp_security_context_manager_v1.create_listener.nested` | 0 | 0 | 0 |
| `wp_security_context_manager_v1.creator_disconnect.keep_accepting` | 0 | 0 | 0 |
| `wp_security_context_manager_v1.destroy.keep_children` | 6 | 0 | 0 · [programs-all/00540.wlfz](programs-all/00540.wlfz) |
| `wp_security_context_v1.commit.eventual_invalid_metadata` | 0 | 0 | 0 |
| `wp_security_context_v1.commit.register` | 28 | 0 | 0 · [programs-all/00203.wlfz](programs-all/00203.wlfz) |
| `wp_security_context_v1.destroy.retire_proxy` | 11 | 0 | 0 · [programs-all/00203.wlfz](programs-all/00203.wlfz) |
| `wp_security_context_v1.request.already_used` | 9 | 0 | 0 · [programs-all/00542.wlfz](programs-all/00542.wlfz) |
| `wp_security_context_v1.set_app_id.already_set` | 1 | 0 | 0 · [programs-all/00452.wlfz](programs-all/00452.wlfz) |
| `wp_security_context_v1.set_app_id.set` | 18 | 0 | 0 · [programs-all/00510.wlfz](programs-all/00510.wlfz) |
| `wp_security_context_v1.set_instance_id.already_set` | 3 | 0 | 2 · [programs-all/01289.wlfz](programs-all/01289.wlfz) |
| `wp_security_context_v1.set_instance_id.set` | 22 | 0 | 0 · [programs-all/00510.wlfz](programs-all/00510.wlfz) |
| `wp_security_context_v1.set_sandbox_engine.already_set` | 3 | 0 | 0 · [programs-all/00193.wlfz](programs-all/00193.wlfz) |
| `wp_security_context_v1.set_sandbox_engine.set` | 20 | 0 | 0 · [programs-all/00510.wlfz](programs-all/00510.wlfz) |
| `wp_single_pixel_buffer_manager_v1.bind.manager` | 63 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `wp_single_pixel_buffer_manager_v1.create_u32_rgba_buffer.create` | 49 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `wp_single_pixel_buffer_manager_v1.destroy.keep_buffers` | 3 | 0 | 0 · [programs-all/00595.wlfz](programs-all/00595.wlfz) |
| `wp_tearing_control_manager_v1.destroy.keep_children` | 4 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_tearing_control_manager_v1.get_tearing_control.associate` | 19 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_tearing_control_manager_v1.get_tearing_control.tearing_control_exists` | 2 | 0 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_tearing_control_v1.destroy.inert` | 0 | 0 | 0 |
| `wp_tearing_control_v1.destroy.reset_pending` | 10 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_tearing_control_v1.set_presentation_hint.inert` | 0 | 0 | 0 |
| `wp_tearing_control_v1.set_presentation_hint.pending` | 14 | 0 | 0 · [programs-all/00058.wlfz](programs-all/00058.wlfz) |
| `wp_tearing_control_v1.set_presentation_hint.unknown_hint` | 0 | 0 | 0 |
| `wp_viewport.commit.apply` | 121 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `wp_viewport.commit.bad_size` | 1 | 0 | 0 · [targeted/surface-timing/viewport-fractional-source.wlfz](targeted/surface-timing/viewport-fractional-source.wlfz) |
| `wp_viewport.commit.out_of_buffer` | 4 | 0 | 0 · [programs-all/02791.wlfz](programs-all/02791.wlfz) |
| `wp_viewport.destroy.remove_on_commit` | 9 | 0 | 0 · [programs-all/01160.wlfz](programs-all/01160.wlfz) |
| `wp_viewport.set.no_surface` | 1 | 1 | 0 · [targeted/surface-timing/viewport-destroyed-surface.wlfz](targeted/surface-timing/viewport-destroyed-surface.wlfz) |
| `wp_viewport.set_destination.bad_value` | 2 | 1 | 0 · [programs-all/02240.wlfz](programs-all/02240.wlfz) |
| `wp_viewport.set_destination.pending` | 87 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `wp_viewport.set_destination.unset` | 46 | 0 | 0 · [programs-all/00117.wlfz](programs-all/00117.wlfz) |
| `wp_viewport.set_source.bad_value` | 11 | 0 | 0 · [programs-all/00598.wlfz](programs-all/00598.wlfz) |
| `wp_viewport.set_source.pending` | 54 | 0 | 0 · [programs-all/00623.wlfz](programs-all/00623.wlfz) |
| `wp_viewport.set_source.unset` | 31 | 0 | 0 · [programs-all/00623.wlfz](programs-all/00623.wlfz) |
| `wp_viewporter.destroy.retire` | 1 | 0 | 0 · [targeted/surface-timing/viewport-manager-lifetime.wlfz](targeted/surface-timing/viewport-manager-lifetime.wlfz) |
| `wp_viewporter.get_viewport.create` | 133 | 0 | 0 · [programs-all/00046.wlfz](programs-all/00046.wlfz) |
| `wp_viewporter.get_viewport.viewport_exists` | 5 | 0 | 0 · [programs-all/01331.wlfz](programs-all/01331.wlfz) |
| `xdg_activation_token_v1.commit.after_commit` | 0 | 0 | 0 |
| `xdg_activation_token_v1.commit.issue_request` | 31 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_activation_token_v1.destroy.retire_resource` | 23 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_activation_token_v1.done.issue` | 43 | 0 | 0 · [programs-all/00061.wlfz](programs-all/00061.wlfz) |
| `xdg_activation_token_v1.error.already_used` | 20 | 0 | 0 · [programs-all/00620.wlfz](programs-all/00620.wlfz) |
| `xdg_activation_token_v1.set_app_id.after_commit` | 0 | 0 | 0 |
| `xdg_activation_token_v1.set_app_id.configure` | 37 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_activation_token_v1.set_serial.after_commit` | 0 | 0 | 0 |
| `xdg_activation_token_v1.set_serial.configure` | 23 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_activation_token_v1.set_surface.after_commit` | 0 | 0 | 0 |
| `xdg_activation_token_v1.set_surface.configure` | 32 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_activation_v1.activate.compositor_choice` | 49 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_activation_v1.destroy.retire_manager` | 21 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_activation_v1.get_activation_token.create` | 54 | 0 | 0 · [programs-all/00074.wlfz](programs-all/00074.wlfz) |
| `xdg_popup.grab.denied` | 2 | 0 | 0 · [targeted/grab-repeat-key.wlfz](targeted/grab-repeat-key.wlfz) |
| `xdg_popup.grab.parent_never_grabbed` | 0 | 0 | 0 |
| `xdg_positioner.set_anchor.undefined_value` | 0 | 0 | 0 |
| `xdg_positioner.set_anchor_rect.invalid_input` | 6 | 0 | 0 · [programs-all/00504.wlfz](programs-all/00504.wlfz) |
| `xdg_positioner.set_constraint_adjustment.undefined_bits` | 0 | 0 | 0 |
| `xdg_positioner.set_gravity.invalid_input` | 5 | 0 | 0 · [programs-all/00817.wlfz](programs-all/00817.wlfz) |
| `xdg_positioner.set_size.invalid_input` | 3 | 0 | 1 · [programs-all/00504.wlfz](programs-all/00504.wlfz) |
| `xdg_surface.ack_configure.consume_serials` | 1608 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `xdg_surface.ack_configure.invalid_serial` | 0 | 0 | 0 |
| `xdg_surface.attach.unconfigured_buffer` | 10 | 4 | 0 · [programs-all/01056.wlfz](programs-all/01056.wlfz) |
| `xdg_surface.commit.initial_configure` | 2100 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `xdg_surface.destroy.defunct_role_object` | 0 | 0 | 1 |
| `xdg_surface.get_popup.already_constructed` | 0 | 0 | 0 |
| `xdg_surface.get_popup.assign_role` | 77 | 0 | 0 · [programs-all/00219.wlfz](programs-all/00219.wlfz) |
| `xdg_surface.get_popup.invalid_positioner` | 7 | 0 | 0 · [programs-all/01644.wlfz](programs-all/01644.wlfz) |
| `xdg_surface.get_popup.role` | 1 | 0 | 0 · [targeted/role-switch-live-base.wlfz](targeted/role-switch-live-base.wlfz) |
| `xdg_surface.get_toplevel.already_constructed` | 0 | 0 | 0 |
| `xdg_surface.get_toplevel.assign_role` | 2112 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `xdg_surface.get_toplevel.role` | 0 | 0 | 0 |
| `xdg_surface.set_window_geometry.invalid_size` | 5 | 0 | 1 · [programs-all/02427.wlfz](programs-all/02427.wlfz) |
| `xdg_toplevel_tag_manager_v1.bind.manager` | 35 | 0 | 0 · [programs-all/00090.wlfz](programs-all/00090.wlfz) |
| `xdg_toplevel_tag_manager_v1.destroy.keep_metadata` | 3 | 0 | 0 · [programs-all/01590.wlfz](programs-all/01590.wlfz) |
| `xdg_toplevel_tag_manager_v1.set.invalid_toplevel` | 0 | 0 | 0 |
| `xdg_toplevel_tag_manager_v1.set_toplevel_description.set` | 4 | 0 | 0 · [programs-all/01590.wlfz](programs-all/01590.wlfz) |
| `xdg_toplevel_tag_manager_v1.set_toplevel_tag.set` | 13 | 0 | 0 · [programs-all/00571.wlfz](programs-all/00571.wlfz) |
| `xdg_wm_base.create_positioner.create` | 180 | 0 | 0 · [programs-all/00039.wlfz](programs-all/00039.wlfz) |
| `xdg_wm_base.destroy.defunct_surfaces` | 0 | 0 | 0 |
| `xdg_wm_base.get_xdg_surface.buffered_surface` | 17 | 4 | 0 · [programs-all/00416.wlfz](programs-all/00416.wlfz) |
| `xdg_wm_base.get_xdg_surface.role` | 36 | 0 | 0 · [programs-all/00141.wlfz](programs-all/00141.wlfz) |
| `zwlr_export_dmabuf_frame_v1.cancel.before_ready` | 18 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `zwlr_export_dmabuf_frame_v1.cancel.remember_permanent_failure` | 3 | 0 | 0 · [programs-all/03344.wlfz](programs-all/03344.wlfz) |
| `zwlr_export_dmabuf_frame_v1.destroy.retire_frame` | 19 | 0 | 0 · [programs-all/00399.wlfz](programs-all/00399.wlfz) |
| `zwlr_export_dmabuf_frame_v1.frame.describe` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.frame.object_count` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.object.transfer` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.ready.readable` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.ready.valid_timestamp` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_manager_v1.bind.manager` | 47 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `zwlr_export_dmabuf_manager_v1.capture_output.create_frame` | 21 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `zwlr_export_dmabuf_manager_v1.destroy.preserve_frames` | 2 | 0 | 0 · [programs-all/01468.wlfz](programs-all/01468.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.activate.policy` | 18 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.app_id.stage` | 44 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.close.policy` | 5 | 0 | 0 · [programs-all/01060.wlfz](programs-all/01060.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.closed.ignore_request` | 7 | 0 | 0 · [programs-all/01719.wlfz](programs-all/01719.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.closed.make_inert` | 14 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.destroy.handle` | 1 | 0 | 0 · [programs-all/02012.wlfz](programs-all/02012.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.done.publish` | 44 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.output_enter.add` | 21 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.output_leave.remove` | 0 | 0 | 0 |
| `zwlr_foreign_toplevel_handle_v1.parent.stage` | 24 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_fullscreen.policy` | 13 | 0 | 0 · [programs-all/01060.wlfz](programs-all/01060.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_maximized.policy` | 17 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_minimized.policy` | 7 | 0 | 0 · [programs-all/01642.wlfz](programs-all/01642.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_rectangle.remove` | 0 | 0 | 0 |
| `zwlr_foreign_toplevel_handle_v1.set_rectangle.replace` | 3 | 0 | 0 · [programs-all/02012.wlfz](programs-all/02012.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_rectangle.unspecified_dimensions` | 0 | 0 | 0 |
| `zwlr_foreign_toplevel_handle_v1.state.stage` | 44 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.title.stage` | 44 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.unset_fullscreen.policy` | 12 | 0 | 0 · [programs-all/01060.wlfz](programs-all/01060.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.unset_maximized.policy` | 17 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.unset_minimized.policy` | 5 | 0 | 0 · [programs-all/01642.wlfz](programs-all/01642.wlfz) |
| `zwlr_foreign_toplevel_manager_v1.finished.end_notifications` | 21 | 0 | 0 · [programs-all/00331.wlfz](programs-all/00331.wlfz) |
| `zwlr_foreign_toplevel_manager_v1.stop.notifications` | 17 | 0 | 0 · [programs-all/00331.wlfz](programs-all/00331.wlfz) |
| `zwlr_foreign_toplevel_manager_v1.stop.repeated` | 0 | 0 | 0 |
| `zwlr_foreign_toplevel_manager_v1.toplevel.introduce` | 44 | 0 | 0 · [programs-all/00023.wlfz](programs-all/00023.wlfz) |
| `zwlr_gamma_control_manager_v1.destroy.preserve_controls` | 0 | 0 | 0 |
| `zwlr_gamma_control_manager_v1.get_gamma_control.acquire` | 30 | 0 | 0 · [programs-all/00153.wlfz](programs-all/00153.wlfz) |
| `zwlr_gamma_control_manager_v1.get_gamma_control.decline` | 12 | 0 | 0 · [programs-all/00676.wlfz](programs-all/00676.wlfz) |
| `zwlr_gamma_control_v1.destroy.inactive` | 1 | 0 | 0 · [programs-all/02814.wlfz](programs-all/02814.wlfz) |
| `zwlr_gamma_control_v1.destroy.restore` | 0 | 0 | 0 |
| `zwlr_gamma_control_v1.failed.release` | 29 | 0 | 0 · [programs-all/00153.wlfz](programs-all/00153.wlfz) |
| `zwlr_gamma_control_v1.gamma_size.advertise` | 35 | 0 | 0 · [programs-all/00153.wlfz](programs-all/00153.wlfz) |
| `zwlr_gamma_control_v1.set_gamma.failed` | 15 | 0 | 0 · [programs-all/00153.wlfz](programs-all/00153.wlfz) |
| `zwlr_gamma_control_v1.set_gamma.inactive` | 0 | 0 | 0 |
| `zwlr_gamma_control_v1.set_gamma.invalid_gamma` | 9 | 0 | 0 · [programs-all/01346.wlfz](programs-all/01346.wlfz) |
| `zwlr_gamma_control_v1.set_gamma.submit` | 18 | 0 | 0 · [programs-all/00153.wlfz](programs-all/00153.wlfz) |
| `zwlr_layer_shell_v1.destroy.release_manager` | 12 | 0 | 0 · [programs-all/00998.wlfz](programs-all/00998.wlfz) |
| `zwlr_layer_shell_v1.destroy.since` | 0 | 0 | 0 |
| `zwlr_layer_shell_v1.get_layer_surface.already_constructed` | 0 | 0 | 0 |
| `zwlr_layer_shell_v1.get_layer_surface.assign_role` | 167 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_layer_shell_v1.get_layer_surface.duplicate` | 0 | 3 | 0 |
| `zwlr_layer_shell_v1.get_layer_surface.invalid_layer` | 4 | 3 | 0 · [programs-all/01708.wlfz](programs-all/01708.wlfz) |
| `zwlr_layer_shell_v1.get_layer_surface.role` | 1 | 0 | 0 · [programs-all/00525.wlfz](programs-all/00525.wlfz) |
| `zwlr_layer_surface_v1.ack_configure.duplicate_serial` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.ack_configure.respond` | 112 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_layer_surface_v1.ack_configure.unknown_serial` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.attach.before_ack` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.attach.before_configure` | 0 | 2 | 0 |
| `zwlr_layer_surface_v1.closed.ignore_changes` | 13 | 0 | 0 · [programs-all/00514.wlfz](programs-all/00514.wlfz) |
| `zwlr_layer_surface_v1.closed.unmap` | 23 | 0 | 0 · [programs-all/00514.wlfz](programs-all/00514.wlfz) |
| `zwlr_layer_surface_v1.commit.apply_settings` | 112 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_layer_surface_v1.commit.buffer_before_ack` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.commit.initial_configure` | 151 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_layer_surface_v1.commit.invalid_exclusive_edge` | 3 | 0 | 0 · [programs-all/01355.wlfz](programs-all/01355.wlfz) |
| `zwlr_layer_surface_v1.commit.invalid_size` | 9 | 0 | 0 · [programs-all/01361.wlfz](programs-all/01361.wlfz) |
| `zwlr_layer_surface_v1.commit.unmap` | 6 | 0 | 0 · [programs-all/02339.wlfz](programs-all/02339.wlfz) |
| `zwlr_layer_surface_v1.configure.remember_serial` | 151 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_layer_surface_v1.destroy.release_role_object` | 15 | 0 | 0 · [programs-all/01629.wlfz](programs-all/01629.wlfz) |
| `zwlr_layer_surface_v1.get_popup.assign_parent` | 3 | 0 | 0 · [targeted/layer-shell/popup-parent-destroyed.wlfz](targeted/layer-shell/popup-parent-destroyed.wlfz) |
| `zwlr_layer_surface_v1.get_popup.invalid_parent` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_anchor.invalid_anchor` | 3 | 0 | 0 · [programs-all/01374.wlfz](programs-all/01374.wlfz) |
| `zwlr_layer_surface_v1.set_anchor.invalid_while_closed` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_anchor.pending` | 112 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_layer_surface_v1.set_exclusive_edge.automatic` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_exclusive_edge.bitfield` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_exclusive_edge.pending` | 15 | 0 | 0 · [programs-all/00631.wlfz](programs-all/00631.wlfz) |
| `zwlr_layer_surface_v1.set_exclusive_edge.since` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_exclusive_zone.pending` | 93 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_layer_surface_v1.set_keyboard_interactivity.invalid_mode` | 2 | 0 | 0 · [programs-all/01374.wlfz](programs-all/01374.wlfz) |
| `zwlr_layer_surface_v1.set_keyboard_interactivity.legacy_mode` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_keyboard_interactivity.pending` | 29 | 0 | 0 · [programs-all/00794.wlfz](programs-all/00794.wlfz) |
| `zwlr_layer_surface_v1.set_layer.invalid_layer` | 0 | 4 | 0 |
| `zwlr_layer_surface_v1.set_layer.pending` | 12 | 0 | 0 · [programs-all/00631.wlfz](programs-all/00631.wlfz) |
| `zwlr_layer_surface_v1.set_layer.since` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_margin.pending` | 15 | 0 | 0 · [programs-all/00861.wlfz](programs-all/00861.wlfz) |
| `zwlr_layer_surface_v1.set_size.pending` | 156 | 0 | 0 · [programs-all/00080.wlfz](programs-all/00080.wlfz) |
| `zwlr_output_configuration_head_v1.set.already_set` | 0 | 0 | 0 |
| `zwlr_output_configuration_head_v1.set_adaptive_sync` | 3 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_adaptive_sync.invalid_adaptive_sync_state` | 0 | 0 | 0 |
| `zwlr_output_configuration_head_v1.set_custom_mode` | 5 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_custom_mode.invalid_custom_mode` | 1 | 0 | 0 · [programs-all/02115.wlfz](programs-all/02115.wlfz) |
| `zwlr_output_configuration_head_v1.set_mode` | 4 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_mode.invalid_mode` | 0 | 0 | 0 |
| `zwlr_output_configuration_head_v1.set_position` | 8 | 0 | 0 · [programs-all/00582.wlfz](programs-all/00582.wlfz) |
| `zwlr_output_configuration_head_v1.set_scale` | 6 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_scale.invalid_scale` | 1 | 0 | 0 · [programs-all/03703.wlfz](programs-all/03703.wlfz) |
| `zwlr_output_configuration_head_v1.set_transform` | 5 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_transform.invalid_transform` | 6 | 0 | 0 · [programs-all/01436.wlfz](programs-all/01436.wlfz) |
| `zwlr_output_configuration_v1.already_used` | 10 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_configuration_v1.apply` | 8 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_v1.cancelled` | 12 | 0 | 0 · [programs-all/00523.wlfz](programs-all/00523.wlfz) |
| `zwlr_output_configuration_v1.configure_head.already_configured_head` | 1 | 0 | 0 · [programs-all/02107.wlfz](programs-all/02107.wlfz) |
| `zwlr_output_configuration_v1.destroy` | 12 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_v1.disable_head` | 7 | 0 | 0 · [programs-all/00582.wlfz](programs-all/00582.wlfz) |
| `zwlr_output_configuration_v1.enable_head` | 13 | 0 | 0 · [programs-all/00582.wlfz](programs-all/00582.wlfz) |
| `zwlr_output_configuration_v1.failed` | 0 | 0 | 0 |
| `zwlr_output_configuration_v1.submit.cancelled` | 12 | 0 | 0 · [programs-all/00523.wlfz](programs-all/00523.wlfz) |
| `zwlr_output_configuration_v1.submit.unconfigured_head` | 11 | 0 | 0 · [programs-all/00460.wlfz](programs-all/00460.wlfz) |
| `zwlr_output_configuration_v1.succeeded` | 9 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_v1.test` | 5 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_head_v1.finished.inert` | 5 | 0 | 0 · [programs-all/01751.wlfz](programs-all/01751.wlfz) |
| `zwlr_output_head_v1.mode` | 108 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_head_v1.property.stage` | 108 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_head_v1.release` | 1 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_manager_v1.after_stop` | 0 | 2 | 0 |
| `zwlr_output_manager_v1.bind` | 100 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_manager_v1.create_configuration` | 52 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_manager_v1.done.publish` | 109 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_manager_v1.finished.retire` | 22 | 0 | 0 · [programs-all/00136.wlfz](programs-all/00136.wlfz) |
| `zwlr_output_manager_v1.head` | 108 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_manager_v1.stop` | 20 | 0 | 0 · [programs-all/00136.wlfz](programs-all/00136.wlfz) |
| `zwlr_output_mode_v1.finished.inert` | 5 | 0 | 0 · [programs-all/01751.wlfz](programs-all/01751.wlfz) |
| `zwlr_output_mode_v1.property.stage` | 108 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_mode_v1.release` | 1 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_power_manager_v1.destroy.keeps_controls` | 0 | 0 | 0 |
| `zwlr_output_power_manager_v1.get_output_power.authorized` | 22 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `zwlr_output_power_manager_v1.get_output_power.unavailable` | 13 | 0 | 0 · [programs-all/00742.wlfz](programs-all/00742.wlfz) |
| `zwlr_output_power_v1.destroy.control` | 2 | 0 | 0 · [programs-all/00757.wlfz](programs-all/00757.wlfz) |
| `zwlr_output_power_v1.failed.invalidates` | 16 | 0 | 0 · [programs-all/00742.wlfz](programs-all/00742.wlfz) |
| `zwlr_output_power_v1.mode.initial` | 22 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `zwlr_output_power_v1.mode.update` | 7 | 0 | 0 · [programs-all/01097.wlfz](programs-all/01097.wlfz) |
| `zwlr_output_power_v1.set_mode.invalid_mode` | 2 | 0 | 0 · [programs-all/02376.wlfz](programs-all/02376.wlfz) |
| `zwlr_output_power_v1.set_mode.invalidated` | 17 | 0 | 0 · [programs-all/00742.wlfz](programs-all/00742.wlfz) |
| `zwlr_output_power_v1.set_mode.output_disappeared` | 0 | 0 | 0 |
| `zwlr_output_power_v1.set_mode.supported` | 18 | 0 | 0 · [programs-all/00742.wlfz](programs-all/00742.wlfz) |
| `zwlr_output_power_v1.set_mode.unsupported` | 15 | 0 | 0 · [programs-all/00757.wlfz](programs-all/00757.wlfz) |
| `zwlr_screencopy_frame_v1.buffer.shm_layout` | 92 | 0 | 0 · [programs-all/00002.wlfz](programs-all/00002.wlfz) |
| `zwlr_screencopy_frame_v1.buffer_done.complete_offers` | 66 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `zwlr_screencopy_frame_v1.copy.after_failure` | 0 | 0 | 0 |
| `zwlr_screencopy_frame_v1.copy.already_used` | 0 | 1 | 0 |
| `zwlr_screencopy_frame_v1.copy.before_offers_complete` | 0 | 0 | 0 |
| `zwlr_screencopy_frame_v1.copy.invalid_buffer` | 2 | 1 | 0 · [programs-all/00949.wlfz](programs-all/00949.wlfz) |
| `zwlr_screencopy_frame_v1.copy.submit` | 6 | 0 | 0 · [programs-all/01832.wlfz](programs-all/01832.wlfz) |
| `zwlr_screencopy_frame_v1.copy_with_damage.submit` | 3 | 0 | 0 · [programs-all/01302.wlfz](programs-all/01302.wlfz) |
| `zwlr_screencopy_frame_v1.damage.damage_copy` | 33 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `zwlr_screencopy_frame_v1.destroy.retire_frame` | 0 | 0 | 0 |
| `zwlr_screencopy_frame_v1.failed.terminate` | 34 | 0 | 0 · [programs-all/00002.wlfz](programs-all/00002.wlfz) |
| `zwlr_screencopy_frame_v1.flags.before_ready` | 51 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `zwlr_screencopy_frame_v1.linux_dmabuf.dmabuf_layout` | 0 | 0 | 0 |
| `zwlr_screencopy_frame_v1.ready.success` | 51 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `zwlr_screencopy_manager_v1.bind.manager` | 104 | 0 | 0 · [programs-all/00002.wlfz](programs-all/00002.wlfz) |
| `zwlr_screencopy_manager_v1.capture_output.create_frame` | 66 | 0 | 0 · [programs-all/00007.wlfz](programs-all/00007.wlfz) |
| `zwlr_screencopy_manager_v1.capture_output_region.create_frame` | 43 | 0 | 0 · [programs-all/00002.wlfz](programs-all/00002.wlfz) |
| `zwlr_screencopy_manager_v1.destroy.preserve_frames` | 0 | 0 | 0 |
| `zwlr_virtual_pointer_manager_v1.bind.version` | 361 | 0 | 0 · [programs-all/00024.wlfz](programs-all/00024.wlfz) |
| `zwlr_virtual_pointer_manager_v1.create_virtual_pointer.suggest_seat` | 323 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.since_version_2` | 0 | 0 | 0 |
| `zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.suggest_mapping` | 20 | 0 | 0 · [programs-all/00570.wlfz](programs-all/00570.wlfz) |
| `zwlr_virtual_pointer_manager_v1.destroy.retire_manager` | 0 | 0 | 0 |
| `zwlr_virtual_pointer_v1.axis.invalid_enum` | 9 | 0 | 0 · [programs-all/00684.wlfz](programs-all/00684.wlfz) |
| `zwlr_virtual_pointer_v1.axis.scroll` | 3 | 0 | 0 · [programs-all/00684.wlfz](programs-all/00684.wlfz) |
| `zwlr_virtual_pointer_v1.axis_discrete.record` | 4 | 0 | 0 · [programs-all/00570.wlfz](programs-all/00570.wlfz) |
| `zwlr_virtual_pointer_v1.axis_source.invalid_enum` | 6 | 0 | 0 · [programs-all/01645.wlfz](programs-all/01645.wlfz) |
| `zwlr_virtual_pointer_v1.axis_source.record` | 5 | 0 | 0 · [programs-all/01458.wlfz](programs-all/01458.wlfz) |
| `zwlr_virtual_pointer_v1.axis_stop.record` | 9 | 0 | 0 · [programs-all/00092.wlfz](programs-all/00092.wlfz) |
| `zwlr_virtual_pointer_v1.button.press_or_release` | 83 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `zwlr_virtual_pointer_v1.destroy.retire_pointer` | 0 | 0 | 0 |
| `zwlr_virtual_pointer_v1.frame.close_group` | 156 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `zwlr_virtual_pointer_v1.motion.relative` | 98 | 0 | 0 · [programs-all/00394.wlfz](programs-all/00394.wlfz) |
| `zwlr_virtual_pointer_v1.motion_absolute.in_range` | 152 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `zwlr_virtual_pointer_v1.motion_absolute.out_of_range` | 0 | 0 | 0 |
| `zwp_confined_pointer_v1.confined.activate` | 2 | 0 | 0 · [programs-all/02333.wlfz](programs-all/02333.wlfz) |
| `zwp_confined_pointer_v1.destroy.retire` | 3 | 0 | 0 · [programs-all/01989.wlfz](programs-all/01989.wlfz) |
| `zwp_confined_pointer_v1.set_region.queue` | 3 | 0 | 0 · [programs-all/01989.wlfz](programs-all/01989.wlfz) |
| `zwp_confined_pointer_v1.unconfined.deactivate` | 0 | 0 | 0 |
| `zwp_idle_inhibit_manager_v1.bind.manager` | 96 | 0 | 0 · [programs-all/00061.wlfz](programs-all/00061.wlfz) |
| `zwp_idle_inhibit_manager_v1.create_inhibitor.associate` | 51 | 0 | 0 · [programs-all/00263.wlfz](programs-all/00263.wlfz) |
| `zwp_idle_inhibit_manager_v1.destroy.retire_manager` | 13 | 0 | 0 · [programs-all/00553.wlfz](programs-all/00553.wlfz) |
| `zwp_idle_inhibitor_v1.destroy.remove_effect` | 26 | 0 | 0 · [programs-all/00553.wlfz](programs-all/00553.wlfz) |
| `zwp_idle_inhibitor_v1.effect.destroyed_surface` | 0 | 0 | 0 |
| `zwp_idle_inhibitor_v1.effect.hidden_surface` | 0 | 0 | 0 |
| `zwp_idle_inhibitor_v1.effect.honor_visible_surface` | 0 | 0 | 0 |
| `zwp_idle_inhibitor_v1.effect.preexisting_idle_cycle` | 0 | 0 | 0 |
| `zwp_input_method_keyboard_grab_v2.release.remove_grab` | 2 | 0 | 0 · [programs-all/00625.wlfz](programs-all/00625.wlfz) |
| `zwp_input_method_manager_v2.destroy.keep_children` | 1 | 0 | 0 · [targeted/text-input/duplicate-method.wlfz](targeted/text-input/duplicate-method.wlfz) |
| `zwp_input_method_manager_v2.get_input_method.associate` | 105 | 0 | 0 · [programs-all/00070.wlfz](programs-all/00070.wlfz) |
| `zwp_input_method_manager_v2.get_input_method.unavailable` | 9 | 0 | 0 · [programs-all/01015.wlfz](programs-all/01015.wlfz) |
| `zwp_input_method_v2.commit.apply_state` | 10 | 0 | 0 · [programs-all/00625.wlfz](programs-all/00625.wlfz) |
| `zwp_input_method_v2.commit.stale_serial` | 0 | 0 | 0 |
| `zwp_input_method_v2.commit_string.invalid_length` | 0 | 0 | 0 |
| `zwp_input_method_v2.commit_string.pending` | 5 | 0 | 0 · [programs-all/00625.wlfz](programs-all/00625.wlfz) |
| `zwp_input_method_v2.delete_surrounding_text.pending` | 4 | 0 | 0 · [programs-all/00625.wlfz](programs-all/00625.wlfz) |
| `zwp_input_method_v2.destroy.retire_children` | 3 | 0 | 0 · [programs-all/01372.wlfz](programs-all/01372.wlfz) |
| `zwp_input_method_v2.get_input_popup_surface.assign_role` | 56 | 0 | 0 · [programs-all/00070.wlfz](programs-all/00070.wlfz) |
| `zwp_input_method_v2.get_input_popup_surface.role` | 0 | 0 | 0 |
| `zwp_input_method_v2.grab_keyboard.construct` | 32 | 0 | 0 · [programs-all/00071.wlfz](programs-all/00071.wlfz) |
| `zwp_input_method_v2.grab_keyboard.existing_grab` | 0 | 0 | 0 |
| `zwp_input_method_v2.set_preedit_string.invalid_range` | 0 | 0 | 0 |
| `zwp_input_method_v2.set_preedit_string.pending` | 3 | 0 | 0 · [programs-all/00625.wlfz](programs-all/00625.wlfz) |
| `zwp_input_method_v2.unavailable.ignore_requests` | 4 | 0 | 0 · [programs-all/01278.wlfz](programs-all/01278.wlfz) |
| `zwp_input_popup_surface_v2.destroy.retire_role_object` | 3 | 0 | 0 · [programs-all/01372.wlfz](programs-all/01372.wlfz) |
| `zwp_keyboard_shortcuts_inhibit_manager_v1.destroy.retire_manager` | 20 | 0 | 0 · [programs-all/01629.wlfz](programs-all/01629.wlfz) |
| `zwp_keyboard_shortcuts_inhibit_manager_v1.inhibit_shortcuts.already_inhibited` | 11 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `zwp_keyboard_shortcuts_inhibit_manager_v1.inhibit_shortcuts.associate` | 79 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `zwp_keyboard_shortcuts_inhibitor_v1.active.grant` | 81 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `zwp_keyboard_shortcuts_inhibitor_v1.destroy.detach` | 28 | 0 | 0 · [programs-all/01183.wlfz](programs-all/01183.wlfz) |
| `zwp_keyboard_shortcuts_inhibitor_v1.inactive.withdraw` | 12 | 0 | 0 · [programs-all/00163.wlfz](programs-all/00163.wlfz) |
| `zwp_locked_pointer_v1.destroy.retire` | 13 | 0 | 0 · [programs-all/01629.wlfz](programs-all/01629.wlfz) |
| `zwp_locked_pointer_v1.locked.activate` | 10 | 0 | 0 · [programs-all/01629.wlfz](programs-all/01629.wlfz) |
| `zwp_locked_pointer_v1.locked.blocks_motion` | 0 | 0 | 0 |
| `zwp_locked_pointer_v1.set_cursor_position_hint.queue` | 8 | 0 | 0 · [programs-all/01629.wlfz](programs-all/01629.wlfz) |
| `zwp_locked_pointer_v1.set_region.queue` | 3 | 0 | 0 · [programs-all/01989.wlfz](programs-all/01989.wlfz) |
| `zwp_locked_pointer_v1.surface_destroy.retire_waiting` | 0 | 0 | 0 |
| `zwp_locked_pointer_v1.unlocked.deactivate` | 3 | 0 | 0 · [programs-all/01989.wlfz](programs-all/01989.wlfz) |
| `zwp_pointer_constraints_v1.confine_pointer.request` | 4 | 0 | 0 · [programs-all/01989.wlfz](programs-all/01989.wlfz) |
| `zwp_pointer_constraints_v1.create.already_constrained` | 3 | 0 | 0 · [programs-all/00509.wlfz](programs-all/00509.wlfz) |
| `zwp_pointer_constraints_v1.create.duplicate_after_unconfined` | 0 | 0 | 0 |
| `zwp_pointer_constraints_v1.create.unavailable_pointer_duplicate` | 0 | 0 | 0 |
| `zwp_pointer_constraints_v1.create.unknown_lifetime` | 0 | 0 | 0 |
| `zwp_pointer_constraints_v1.destroy.retire` | 10 | 0 | 0 · [programs-all/01629.wlfz](programs-all/01629.wlfz) |
| `zwp_pointer_constraints_v1.lock_pointer.request` | 15 | 0 | 0 · [programs-all/01629.wlfz](programs-all/01629.wlfz) |
| `zwp_pointer_constraints_v1.surface_commit.apply_pending` | 3 | 0 | 0 · [programs-all/01989.wlfz](programs-all/01989.wlfz) |
| `zwp_pointer_constraints_v1.update.ended_constraint` | 0 | 0 | 0 |
| `zwp_pointer_gesture_hold_v1.begin.start` | 0 | 0 | 0 |
| `zwp_pointer_gesture_hold_v1.destroy.retire` | 0 | 0 | 0 |
| `zwp_pointer_gesture_hold_v1.end.finish` | 0 | 0 | 0 |
| `zwp_pointer_gesture_pinch_v1.begin.start` | 0 | 0 | 0 |
| `zwp_pointer_gesture_pinch_v1.destroy.retire` | 0 | 0 | 0 |
| `zwp_pointer_gesture_pinch_v1.end.finish` | 0 | 0 | 0 |
| `zwp_pointer_gesture_pinch_v1.update.active` | 0 | 0 | 0 |
| `zwp_pointer_gesture_swipe_v1.begin.start` | 0 | 0 | 0 |
| `zwp_pointer_gesture_swipe_v1.destroy.retire` | 0 | 0 | 0 |
| `zwp_pointer_gesture_swipe_v1.end.finish` | 0 | 0 | 0 |
| `zwp_pointer_gesture_swipe_v1.update.active` | 0 | 0 | 0 |
| `zwp_pointer_gestures_v1.bind.manager` | 23 | 0 | 0 · [programs-all/00677.wlfz](programs-all/00677.wlfz) |
| `zwp_pointer_gestures_v1.get_hold_gesture.create` | 0 | 0 | 0 |
| `zwp_pointer_gestures_v1.get_pinch_gesture.create` | 1 | 0 | 0 · [programs-all/04196.wlfz](programs-all/04196.wlfz) |
| `zwp_pointer_gestures_v1.get_swipe_gesture.create` | 0 | 0 | 0 |
| `zwp_pointer_gestures_v1.release.retain_children` | 0 | 0 | 0 |
| `zwp_primary_selection_device_manager_v1.bind.manager` | 61 | 0 | 0 · [programs-all/00071.wlfz](programs-all/00071.wlfz) |
| `zwp_primary_selection_device_manager_v1.create_source.create` | 19 | 0 | 0 · [programs-all/00593.wlfz](programs-all/00593.wlfz) |
| `zwp_primary_selection_device_manager_v1.destroy.retire` | 3 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_device_manager_v1.get_device.create` | 24 | 0 | 0 · [programs-all/00071.wlfz](programs-all/00071.wlfz) |
| `zwp_primary_selection_device_v1.data_offer.announce` | 6 | 0 | 0 · [programs-all/00593.wlfz](programs-all/00593.wlfz) |
| `zwp_primary_selection_device_v1.destroy.retire` | 3 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_device_v1.selection.activate` | 6 | 0 | 0 · [programs-all/00593.wlfz](programs-all/00593.wlfz) |
| `zwp_primary_selection_device_v1.selection.focus_lost` | 0 | 0 | 0 |
| `zwp_primary_selection_device_v1.selection.null` | 6 | 0 | 0 · [programs-all/00593.wlfz](programs-all/00593.wlfz) |
| `zwp_primary_selection_device_v1.set_selection.clear` | 5 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_device_v1.set_selection.no_change` | 9 | 0 | 0 · [programs-all/00593.wlfz](programs-all/00593.wlfz) |
| `zwp_primary_selection_device_v1.set_selection.press_witness` | 0 | 0 | 0 |
| `zwp_primary_selection_device_v1.set_selection.replace` | 9 | 0 | 0 · [programs-all/00593.wlfz](programs-all/00593.wlfz) |
| `zwp_primary_selection_offer_v1.destroy.retire` | 2 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_offer_v1.offer.announce_mime` | 4 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_offer_v1.receive.inactive` | 0 | 0 | 0 |
| `zwp_primary_selection_offer_v1.receive.mime` | 3 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_offer_v1.receive.unadvertised` | 0 | 0 | 0 |
| `zwp_primary_selection_source_v1.cancelled.invalid` | 0 | 0 | 0 |
| `zwp_primary_selection_source_v1.cancelled.retire_contents` | 0 | 0 | 0 |
| `zwp_primary_selection_source_v1.destroy.retire` | 3 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_source_v1.offer.mime` | 12 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_primary_selection_source_v1.send.transfer` | 3 | 0 | 0 · [programs-all/00597.wlfz](programs-all/00597.wlfz) |
| `zwp_relative_pointer_manager_v1.bind.manager` | 41 | 0 | 0 · [programs-all/00050.wlfz](programs-all/00050.wlfz) |
| `zwp_relative_pointer_manager_v1.destroy.retire` | 0 | 0 | 0 |
| `zwp_relative_pointer_manager_v1.get_relative_pointer.create` | 0 | 0 | 0 |
| `zwp_relative_pointer_v1.destroy.retire` | 0 | 0 | 0 |
| `zwp_relative_pointer_v1.relative_motion.seat_focus` | 0 | 0 | 0 |
| `zwp_tablet_manager_v2.bind` | 248 | 0 | 0 · [programs-all/00064.wlfz](programs-all/00064.wlfz) |
| `zwp_tablet_manager_v2.destroy.retire` | 6 | 0 | 0 · [programs-all/01691.wlfz](programs-all/01691.wlfz) |
| `zwp_tablet_manager_v2.get_tablet_seat.create` | 214 | 0 | 0 · [programs-all/00064.wlfz](programs-all/00064.wlfz) |
| `zwp_tablet_pad_dial_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.event/delta.record_value` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.event/frame.close_frame` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.set_feedback.current` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.set_feedback.stale` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/buttons.advertise_membership` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/dial.initial_axis` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/done.complete` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/mode_switch.activate` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/modes.initial_count` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/ring.initial_axis` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/strip.initial_axis` | 0 | 0 | 0 |
| `zwp_tablet_pad_ring_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_pad_ring_v2.event/angle.record_value` | 0 | 0 | 0 |
| `zwp_tablet_pad_ring_v2.event/source.close_frame` | 0 | 0 | 0 |
| `zwp_tablet_pad_ring_v2.event/source.start_frame` | 0 | 0 | 0 |
| `zwp_tablet_pad_ring_v2.event/stop.end_interaction` | 0 | 0 | 0 |
| `zwp_tablet_pad_ring_v2.set_feedback.current` | 0 | 0 | 0 |
| `zwp_tablet_pad_ring_v2.set_feedback.stale` | 0 | 0 | 0 |
| `zwp_tablet_pad_strip_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_pad_strip_v2.event/position.record_value` | 0 | 0 | 0 |
| `zwp_tablet_pad_strip_v2.event/source.close_frame` | 0 | 0 | 0 |
| `zwp_tablet_pad_strip_v2.event/source.start_frame` | 0 | 0 | 0 |
| `zwp_tablet_pad_strip_v2.event/stop.end_interaction` | 0 | 0 | 0 |
| `zwp_tablet_pad_strip_v2.set_feedback.current` | 0 | 0 | 0 |
| `zwp_tablet_pad_strip_v2.set_feedback.stale` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.description.complete` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.event/button.state` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.event/buttons.initial_count` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.event/enter.focus` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.event/group.initial_group` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.event/leave.unfocus` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.event/path.initial_path` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.event/removed.retire_device` | 0 | 0 | 0 |
| `zwp_tablet_pad_v2.set_feedback.optional_display` | 0 | 0 | 0 |
| `zwp_tablet_seat_v2.destroy.retire` | 9 | 0 | 0 · [programs-all/00775.wlfz](programs-all/00775.wlfz) |
| `zwp_tablet_seat_v2.event/pad_added.allocate` | 0 | 0 | 0 |
| `zwp_tablet_seat_v2.event/tablet_added.allocate` | 0 | 0 | 0 |
| `zwp_tablet_seat_v2.event/tool_added.allocate` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.description.frame` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/button.record_state` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/capability.one_per_capability` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/capability.use_distance` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/capability.use_pressure` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/capability.use_rotation` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/capability.use_slider` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/capability.use_tilt` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/capability.use_wheel` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/done.complete` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/down.contact` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/hardware_id_wacom.hardware_id` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/hardware_serial.hardware_serial` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/motion.coordinates` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/proximity_in.focus` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/proximity_out.unfocus` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/removed.proximity_out_first` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/type.tool_type` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.event/up.end_contact` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.set_cursor.inactive` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.set_cursor.replace` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.set_cursor.role` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.set_cursor.serial_source` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.set_cursor.shared_cursor` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.wl_surface.attach.defer_hotspot` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.wl_surface.commit.apply_hotspot` | 0 | 0 | 0 |
| `zwp_tablet_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_v2.event/bustype.initial_description` | 0 | 0 | 0 |
| `zwp_tablet_v2.event/done.complete` | 0 | 0 | 0 |
| `zwp_tablet_v2.event/id.initial_description` | 0 | 0 | 0 |
| `zwp_tablet_v2.event/name.initial_description` | 0 | 0 | 0 |
| `zwp_tablet_v2.event/path.initial_description` | 0 | 0 | 0 |
| `zwp_tablet_v2.event/removed.retire_device` | 0 | 0 | 0 |
| `zwp_text_input_manager_v3.destroy.retire_manager` | 0 | 0 | 0 |
| `zwp_text_input_manager_v3.get_text_input.construct` | 129 | 0 | 0 · [programs-all/00070.wlfz](programs-all/00070.wlfz) |
| `zwp_text_input_v3.commit.apply_state` | 86 | 0 | 0 · [programs-all/00070.wlfz](programs-all/00070.wlfz) |
| `zwp_text_input_v3.destroy.clear_enabled` | 1 | 0 | 0 · [programs-all/00515.wlfz](programs-all/00515.wlfz) |
| `zwp_text_input_v3.disable.pending` | 2 | 0 | 0 · [programs-all/03395.wlfz](programs-all/03395.wlfz) |
| `zwp_text_input_v3.enable.already_enabled` | 0 | 0 | 0 |
| `zwp_text_input_v3.enable.pending` | 64 | 0 | 0 · [programs-all/00070.wlfz](programs-all/00070.wlfz) |
| `zwp_text_input_v3.hide_input_panel.hint` | 0 | 0 | 0 |
| `zwp_text_input_v3.leave.ignore_requests` | 29 | 0 | 0 · [programs-all/00418.wlfz](programs-all/00418.wlfz) |
| `zwp_text_input_v3.set_available_actions.invalid_action` | 0 | 0 | 0 |
| `zwp_text_input_v3.set_available_actions.pending` | 0 | 0 | 0 |
| `zwp_text_input_v3.set_content_type.pending` | 15 | 0 | 0 · [programs-all/00470.wlfz](programs-all/00470.wlfz) |
| `zwp_text_input_v3.set_cursor_rectangle.pending` | 58 | 0 | 0 · [programs-all/00070.wlfz](programs-all/00070.wlfz) |
| `zwp_text_input_v3.set_surrounding_text.invalid_range` | 0 | 0 | 0 |
| `zwp_text_input_v3.set_surrounding_text.pending` | 14 | 0 | 0 · [programs-all/00470.wlfz](programs-all/00470.wlfz) |
| `zwp_text_input_v3.set_text_change_cause.pending` | 14 | 0 | 0 · [programs-all/00470.wlfz](programs-all/00470.wlfz) |
| `zwp_text_input_v3.show_input_panel.hint` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_manager_v1.bind.manager` | 311 | 0 | 0 · [programs-all/00057.wlfz](programs-all/00057.wlfz) |
| `zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.create` | 273 | 0 | 0 · [programs-all/00057.wlfz](programs-all/00057.wlfz) |
| `zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.unauthorized` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_v1.destroy.retire` | 3 | 0 | 0 · [programs-all/01027.wlfz](programs-all/01027.wlfz) |
| `zwp_virtual_keyboard_v1.key.accept` | 86 | 0 | 0 · [programs-all/00163.wlfz](programs-all/00163.wlfz) |
| `zwp_virtual_keyboard_v1.key.no_keymap` | 2 | 0 | 0 · [programs-all/01387.wlfz](programs-all/01387.wlfz) |
| `zwp_virtual_keyboard_v1.key.unresolved_state` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_v1.keymap.install` | 246 | 0 | 0 · [programs-all/00057.wlfz](programs-all/00057.wlfz) |
| `zwp_virtual_keyboard_v1.keymap.invalid_keymap_format` | 8 | 0 | 0 · [programs-all/00438.wlfz](programs-all/00438.wlfz) |
| `zwp_virtual_keyboard_v1.keymap.no_keymap_format` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_v1.keymap.unverified_file` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_v1.modifiers.no_keymap` | 2 | 0 | 0 · [programs-all/00537.wlfz](programs-all/00537.wlfz) |
| `zwp_virtual_keyboard_v1.modifiers.update` | 24 | 0 | 0 · [programs-all/00071.wlfz](programs-all/00071.wlfz) |
| `zxdg_decoration_manager_v1.destroy.retire_manager` | 2 | 0 | 0 · [programs-all/02058.wlfz](programs-all/02058.wlfz) |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.already_constructed` | 0 | 0 | 0 |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.buffered_v1` | 0 | 1 | 0 |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.create` | 85 | 0 | 0 · [programs-all/00019.wlfz](programs-all/00019.wlfz) |
| `zxdg_exported_v1.destroy.retire` | 7 | 0 | 0 · [programs-all/01393.wlfz](programs-all/01393.wlfz) |
| `zxdg_exported_v1.handle.receive` | 39 | 0 | 0 · [programs-all/00349.wlfz](programs-all/00349.wlfz) |
| `zxdg_exported_v2.destroy.retire` | 28 | 0 | 0 · [programs-all/00349.wlfz](programs-all/00349.wlfz) |
| `zxdg_exported_v2.handle.receive` | 49 | 0 | 0 · [programs-all/00349.wlfz](programs-all/00349.wlfz) |
| `zxdg_exporter_v1.destroy.retire` | 11 | 0 | 0 · [programs-all/01393.wlfz](programs-all/01393.wlfz) |
| `zxdg_exporter_v1.export.create` | 39 | 0 | 0 · [programs-all/00349.wlfz](programs-all/00349.wlfz) |
| `zxdg_exporter_v1.export.invalid_surface` | 0 | 0 | 0 |
| `zxdg_exporter_v1.export.retired_role` | 0 | 0 | 0 |
| `zxdg_exporter_v2.destroy.retire` | 0 | 0 | 0 |
| `zxdg_exporter_v2.export_toplevel.create` | 49 | 0 | 0 · [programs-all/00349.wlfz](programs-all/00349.wlfz) |
| `zxdg_exporter_v2.export_toplevel.invalid_surface` | 1 | 0 | 0 · [programs-all/01276.wlfz](programs-all/01276.wlfz) |
| `zxdg_exporter_v2.export_toplevel.retired_role` | 0 | 0 | 0 |
| `zxdg_imported_v1.destroy.retire` | 0 | 0 | 0 |
| `zxdg_imported_v1.destroyed.invalidate` | 34 | 0 | 0 · [programs-all/00412.wlfz](programs-all/00412.wlfz) |
| `zxdg_imported_v1.set_parent_of.assign` | 0 | 0 | 0 |
| `zxdg_imported_v1.set_parent_of.cycle` | 0 | 0 | 0 |
| `zxdg_imported_v1.set_parent_of.invalid_surface` | 0 | 0 | 0 |
| `zxdg_imported_v1.set_parent_of.retired_role` | 0 | 0 | 0 |
| `zxdg_imported_v1.set_parent_of.unavailable` | 0 | 0 | 0 |
| `zxdg_imported_v2.destroy.retire` | 0 | 0 | 0 |
| `zxdg_imported_v2.destroyed.invalidate` | 35 | 0 | 0 · [programs-all/00412.wlfz](programs-all/00412.wlfz) |
| `zxdg_imported_v2.set_parent_of.assign` | 9 | 0 | 0 · [programs-all/00412.wlfz](programs-all/00412.wlfz) |
| `zxdg_imported_v2.set_parent_of.cycle` | 0 | 0 | 0 |
| `zxdg_imported_v2.set_parent_of.invalid_surface` | 1 | 0 | 0 · [programs-all/01333.wlfz](programs-all/01333.wlfz) |
| `zxdg_imported_v2.set_parent_of.retired_role` | 0 | 0 | 0 |
| `zxdg_imported_v2.set_parent_of.unavailable` | 0 | 0 | 0 |
| `zxdg_importer_v1.destroy.retire` | 0 | 0 | 0 |
| `zxdg_importer_v1.import.create` | 34 | 0 | 0 · [programs-all/00412.wlfz](programs-all/00412.wlfz) |
| `zxdg_importer_v2.destroy.retire` | 0 | 0 | 0 |
| `zxdg_importer_v2.import_toplevel.create` | 31 | 0 | 0 · [programs-all/00412.wlfz](programs-all/00412.wlfz) |
| `zxdg_output_manager_v1.bind.create` | 24 | 0 | 0 · [programs-all/00057.wlfz](programs-all/00057.wlfz) |
| `zxdg_output_manager_v1.destroy.retire` | 0 | 0 | 0 |
| `zxdg_output_manager_v1.get_xdg_output.create` | 9 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `zxdg_output_v1.description.stage` | 5 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `zxdg_output_v1.destroy.retire` | 9 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `zxdg_output_v1.done.accept_deprecated` | 0 | 0 | 0 |
| `zxdg_output_v1.done.publish_legacy` | 8 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `zxdg_output_v1.logical_position.stage` | 9 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `zxdg_output_v1.logical_size.stage` | 9 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `zxdg_output_v1.name.stage_once` | 5 | 0 | 0 · [programs-all/00627.wlfz](programs-all/00627.wlfz) |
| `zxdg_output_v1.wl_output_done.publish` | 0 | 0 | 0 |
| `zxdg_toplevel_decoration_v1.before_configure.unconfigured_buffer` | 0 | 0 | 0 |
| `zxdg_toplevel_decoration_v1.destroy.defer_client_mode` | 9 | 0 | 0 · [programs-all/01281.wlfz](programs-all/01281.wlfz) |
| `zxdg_toplevel_decoration_v1.parent_destroy.orphaned` | 7 | 0 | 0 · [programs-all/01264.wlfz](programs-all/01264.wlfz) |
| `zxdg_toplevel_decoration_v1.set_mode.invalid_mode` | 0 | 0 | 0 |
| `zxdg_toplevel_decoration_v1.set_mode.prefer_mode` | 80 | 0 | 0 · [programs-all/00193.wlfz](programs-all/00193.wlfz) |
| `zxdg_toplevel_decoration_v1.set_mode.repeated_mode` | 0 | 0 | 0 |
| `zxdg_toplevel_decoration_v1.unset_mode.clear_preference` | 5 | 0 | 0 · [programs-all/00193.wlfz](programs-all/00193.wlfz) |

## Error identities

This catalog includes the XML error enums of the registered wire modules.
Unused error codes and model gaps can therefore have zero evidence. A
match on one identity does not establish coverage for every guard that
can produce it.

| Error | Programs with full evidence | Partial programs and full example |
| --- | ---: | --- |
| `ext_data_control_device_v1:1` | 2 | 6 · [programs-all/01448.wlfz](programs-all/01448.wlfz) |
| `ext_data_control_source_v1:1` | 11 | 0 · [programs-all/00923.wlfz](programs-all/00923.wlfz) |
| `ext_image_copy_capture_cursor_session_v1:1` | 9 | 0 · [programs-all/00809.wlfz](programs-all/00809.wlfz) |
| `ext_image_copy_capture_frame_v1:1` | 5 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_frame_v1:2` | 9 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_frame_v1:3` | 1 | 0 · [programs-all/04333.wlfz](programs-all/04333.wlfz) |
| `ext_image_copy_capture_manager_v1:1` | 0 | 0 |
| `ext_image_copy_capture_session_v1:1` | 12 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_session_lock_surface_v1:0` | 3 | 0 · [programs-all/01482.wlfz](programs-all/01482.wlfz) |
| `ext_session_lock_surface_v1:1` | 3 | 0 · [programs-all/01482.wlfz](programs-all/01482.wlfz) |
| `ext_session_lock_surface_v1:2` | 5 | 0 · [programs-all/00655.wlfz](programs-all/00655.wlfz) |
| `ext_session_lock_surface_v1:3` | 3 | 0 · [programs-all/02471.wlfz](programs-all/02471.wlfz) |
| `ext_session_lock_v1:0` | 0 | 8 |
| `ext_session_lock_v1:1` | 0 | 0 |
| `ext_session_lock_v1:2` | 1 | 0 · [targeted/session-lock/subsurface-role-conflict.wlfz](targeted/session-lock/subsurface-role-conflict.wlfz) |
| `ext_session_lock_v1:3` | 4 | 0 · [programs-all/00528.wlfz](programs-all/00528.wlfz) |
| `ext_session_lock_v1:4` | 1 | 0 · [programs-all/03753.wlfz](programs-all/03753.wlfz) |
| `wl_data_device:0` | 0 | 0 |
| `wl_data_device:1` | 0 | 0 |
| `wl_data_offer:0` | 1 | 0 · [targeted/data-device/selection-finish.wlfz](targeted/data-device/selection-finish.wlfz) |
| `wl_data_offer:1` | 0 | 0 |
| `wl_data_offer:2` | 0 | 0 |
| `wl_data_offer:3` | 1 | 0 · [targeted/data-device/selection-set-actions.wlfz](targeted/data-device/selection-set-actions.wlfz) |
| `wl_data_source:0` | 5 | 0 · [programs-all/02449.wlfz](programs-all/02449.wlfz) |
| `wl_data_source:1` | 0 | 0 |
| `wl_display:0` | 4 | 0 · [programs-all/00896.wlfz](programs-all/00896.wlfz) |
| `wl_display:1` | 0 | 0 |
| `wl_display:2` | 0 | 0 |
| `wl_display:3` | 0 | 0 |
| `wl_fixes:0` | 0 | 0 |
| `wl_pointer:0` | 0 | 0 |
| `wl_seat:0` | 491 | 1 · [programs-all/00001.wlfz](programs-all/00001.wlfz) |
| `wl_shm:0` | 0 | 0 |
| `wl_shm:1` | 30 | 0 · [programs-all/00005.wlfz](programs-all/00005.wlfz) |
| `wl_shm:2` | 8 | 0 · [programs-all/01386.wlfz](programs-all/01386.wlfz) |
| `wl_shm_pool:0` | 0 | 0 |
| `wl_shm_pool:1` | 0 | 0 |
| `wl_subcompositor:0` | 5 | 0 · [programs-all/00458.wlfz](programs-all/00458.wlfz) |
| `wl_subcompositor:1` | 5 | 0 · [programs-all/00458.wlfz](programs-all/00458.wlfz) |
| `wl_subsurface:0` | 14 | 0 · [programs-all/00610.wlfz](programs-all/00610.wlfz) |
| `wl_surface:0` | 84 | 1 · [programs-all/00091.wlfz](programs-all/00091.wlfz) |
| `wl_surface:1` | 3 | 0 · [programs-all/00529.wlfz](programs-all/00529.wlfz) |
| `wl_surface:2` | 5 | 0 · [programs-all/00555.wlfz](programs-all/00555.wlfz) |
| `wl_surface:3` | 18 | 0 · [programs-all/00529.wlfz](programs-all/00529.wlfz) |
| `wl_surface:4` | 0 | 6 |
| `wl_surface:5` | 0 | 0 |
| `wp_alpha_modifier_surface_v1:0` | 2 | 0 · [programs-all/00790.wlfz](programs-all/00790.wlfz) |
| `wp_alpha_modifier_v1:0` | 2 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_color_representation_manager_v1:1` | 1 | 0 · [programs-all/01005.wlfz](programs-all/01005.wlfz) |
| `wp_color_representation_surface_v1:1` | 4 | 0 · [programs-all/01653.wlfz](programs-all/01653.wlfz) |
| `wp_color_representation_surface_v1:2` | 2 | 0 · [programs-all/00790.wlfz](programs-all/00790.wlfz) |
| `wp_color_representation_surface_v1:3` | 0 | 0 |
| `wp_color_representation_surface_v1:4` | 3 | 0 · [programs-all/00607.wlfz](programs-all/00607.wlfz) |
| `wp_color_representation_surface_v1:5` | 1 | 0 · [programs-all/02943.wlfz](programs-all/02943.wlfz) |
| `wp_content_type_manager_v1:0` | 1 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_cursor_shape_device_v1:1` | 3 | 0 · [programs-all/01653.wlfz](programs-all/01653.wlfz) |
| `wp_fractional_scale_manager_v1:0` | 2 | 0 · [programs-all/01554.wlfz](programs-all/01554.wlfz) |
| `wp_presentation:0` | 0 | 0 |
| `wp_presentation:1` | 0 | 0 |
| `wp_security_context_manager_v1:1` | 4 | 0 · [programs-all/01133.wlfz](programs-all/01133.wlfz) |
| `wp_security_context_manager_v1:2` | 0 | 0 |
| `wp_security_context_v1:1` | 9 | 0 · [programs-all/00542.wlfz](programs-all/00542.wlfz) |
| `wp_security_context_v1:2` | 7 | 2 · [programs-all/00193.wlfz](programs-all/00193.wlfz) |
| `wp_security_context_v1:3` | 0 | 0 |
| `wp_tearing_control_manager_v1:0` | 2 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_viewport:0` | 13 | 0 · [programs-all/00598.wlfz](programs-all/00598.wlfz) |
| `wp_viewport:1` | 1 | 0 · [targeted/surface-timing/viewport-fractional-source.wlfz](targeted/surface-timing/viewport-fractional-source.wlfz) |
| `wp_viewport:2` | 4 | 0 · [programs-all/02791.wlfz](programs-all/02791.wlfz) |
| `wp_viewport:3` | 1 | 0 · [targeted/surface-timing/viewport-destroyed-surface.wlfz](targeted/surface-timing/viewport-destroyed-surface.wlfz) |
| `wp_viewporter:0` | 5 | 0 · [programs-all/01331.wlfz](programs-all/01331.wlfz) |
| `xdg_activation_token_v1:0` | 20 | 0 · [programs-all/00620.wlfz](programs-all/00620.wlfz) |
| `xdg_popup:0` | 1 | 0 · [targeted/late-grab.wlfz](targeted/late-grab.wlfz) |
| `xdg_positioner:0` | 11 | 1 · [programs-all/00504.wlfz](programs-all/00504.wlfz) |
| `xdg_surface:1` | 21 | 0 · [programs-all/00518.wlfz](programs-all/00518.wlfz) |
| `xdg_surface:2` | 0 | 0 |
| `xdg_surface:3` | 10 | 6 · [programs-all/01056.wlfz](programs-all/01056.wlfz) |
| `xdg_surface:4` | 0 | 0 |
| `xdg_surface:5` | 5 | 1 · [programs-all/02427.wlfz](programs-all/02427.wlfz) |
| `xdg_surface:6` | 0 | 1 |
| `xdg_toplevel:0` | 0 | 0 |
| `xdg_toplevel:1` | 0 | 0 |
| `xdg_toplevel:2` | 0 | 0 |
| `xdg_wm_base:0` | 37 | 0 · [programs-all/00141.wlfz](programs-all/00141.wlfz) |
| `xdg_wm_base:1` | 0 | 0 |
| `xdg_wm_base:2` | 1 | 0 · [targeted/nested-order.wlfz](targeted/nested-order.wlfz) |
| `xdg_wm_base:3` | 0 | 0 |
| `xdg_wm_base:4` | 0 | 0 |
| `xdg_wm_base:5` | 7 | 0 · [programs-all/01644.wlfz](programs-all/01644.wlfz) |
| `xdg_wm_base:6` | 0 | 0 |
| `zwlr_data_control_device_v1:1` | 6 | 0 · [programs-all/00968.wlfz](programs-all/00968.wlfz) |
| `zwlr_data_control_source_v1:1` | 0 | 0 |
| `zwlr_foreign_toplevel_handle_v1:0` | 0 | 0 |
| `zwlr_gamma_control_v1:1` | 9 | 0 · [programs-all/01346.wlfz](programs-all/01346.wlfz) |
| `zwlr_layer_shell_v1:0` | 1 | 0 · [programs-all/00525.wlfz](programs-all/00525.wlfz) |
| `zwlr_layer_shell_v1:1` | 4 | 0 · [programs-all/01708.wlfz](programs-all/01708.wlfz) |
| `zwlr_layer_shell_v1:2` | 0 | 0 |
| `zwlr_layer_surface_v1:0` | 0 | 0 |
| `zwlr_layer_surface_v1:1` | 9 | 0 · [programs-all/01361.wlfz](programs-all/01361.wlfz) |
| `zwlr_layer_surface_v1:2` | 3 | 0 · [programs-all/01374.wlfz](programs-all/01374.wlfz) |
| `zwlr_layer_surface_v1:3` | 2 | 0 · [programs-all/01374.wlfz](programs-all/01374.wlfz) |
| `zwlr_layer_surface_v1:4` | 3 | 0 · [programs-all/01355.wlfz](programs-all/01355.wlfz) |
| `zwlr_output_configuration_head_v1:1` | 0 | 0 |
| `zwlr_output_configuration_head_v1:2` | 0 | 0 |
| `zwlr_output_configuration_head_v1:3` | 1 | 0 · [programs-all/02115.wlfz](programs-all/02115.wlfz) |
| `zwlr_output_configuration_head_v1:4` | 6 | 0 · [programs-all/01436.wlfz](programs-all/01436.wlfz) |
| `zwlr_output_configuration_head_v1:5` | 1 | 0 · [programs-all/03703.wlfz](programs-all/03703.wlfz) |
| `zwlr_output_configuration_head_v1:6` | 0 | 0 |
| `zwlr_output_configuration_v1:1` | 1 | 0 · [programs-all/02107.wlfz](programs-all/02107.wlfz) |
| `zwlr_output_configuration_v1:2` | 11 | 0 · [programs-all/00460.wlfz](programs-all/00460.wlfz) |
| `zwlr_output_configuration_v1:3` | 10 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_power_v1:1` | 2 | 0 · [programs-all/02376.wlfz](programs-all/02376.wlfz) |
| `zwlr_screencopy_frame_v1:0` | 0 | 0 |
| `zwlr_screencopy_frame_v1:1` | 2 | 0 · [programs-all/00949.wlfz](programs-all/00949.wlfz) |
| `zwlr_virtual_pointer_v1:0` | 9 | 0 · [programs-all/00684.wlfz](programs-all/00684.wlfz) |
| `zwlr_virtual_pointer_v1:1` | 6 | 0 · [programs-all/01645.wlfz](programs-all/01645.wlfz) |
| `zwp_input_method_v2:0` | 0 | 0 |
| `zwp_keyboard_shortcuts_inhibit_manager_v1:0` | 11 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `zwp_pointer_constraints_v1:1` | 3 | 0 · [programs-all/00509.wlfz](programs-all/00509.wlfz) |
| `zwp_tablet_tool_v2:0` | 0 | 0 |
| `zwp_text_input_v3:0` | 0 | 0 |
| `zwp_virtual_keyboard_manager_v1:0` | 0 | 0 |
| `zwp_virtual_keyboard_v1:0` | 4 | 0 · [programs-all/00537.wlfz](programs-all/00537.wlfz) |
| `zwp_virtual_keyboard_v1:1` | 8 | 0 · [programs-all/00438.wlfz](programs-all/00438.wlfz) |
| `zxdg_exporter_v2:0` | 1 | 0 · [programs-all/01276.wlfz](programs-all/01276.wlfz) |
| `zxdg_imported_v2:0` | 1 | 0 · [programs-all/01333.wlfz](programs-all/01333.wlfz) |
| `zxdg_toplevel_decoration_v1:0` | 0 | 0 |
| `zxdg_toplevel_decoration_v1:1` | 0 | 0 |
| `zxdg_toplevel_decoration_v1:2` | 7 | 0 · [programs-all/01264.wlfz](programs-all/01264.wlfz) |
| `zxdg_toplevel_decoration_v1:3` | 0 | 0 |

## Named XDG gaps

The XDG list comes from the model's gap constructors. An explained error
matches a mandatory-error gap. A named stop is an inconclusive checker
diagnostic. One diagnostic per connection is recorded, so this is a lower
bound on reached gaps.

| Gap | Programs with a matched error | Programs with a named stop |
| --- | ---: | ---: |
| `attachPrecedence` | 4 | 0 |
| `baseOnlyDestroy` | 0 | 0 |
| `bufferedBase` | 4 | 0 |
| `constructorPrecedence` | 0 | 0 |
| `cyclicParent` | 0 | 1 |
| `degenerateAnchor` | 0 | 0 |
| `dismissedPopup` | 0 | 0 |
| `grabAgain` | 0 | 0 |
| `grabNotTop` | 0 | 0 |
| `invalidAnchorValue` | 0 | 1 |
| `invalidGrabSerial` | 0 | 0 |
| `missingParent` | 0 | 7 |
| `noParentGrab` | 0 | 0 |
| `nullParentGrab` | 0 | 1 |
| `parentEnds` | 0 | 0 |
| `popupReconfigure` | 0 | 0 |
| `repositionUnmapped` | 0 | 0 |
| `rolelessParent` | 0 | 3 |
| `secondBase` | 0 | 4 |
| `unknownConstraintBits` | 0 | 8 |
| `unmappedParent` | 0 | 0 |

## Other named request gaps

This catalog includes literal gap IDs and resolver labels. Some resolvers
accept only one fault. The protocol gap reports document further open
request and event interpretations.

| Gap | Programs with a matched error | Programs with a named stop |
| --- | ---: | ---: |
| `colorRepresentation.chromaOnRgb` | 0 | 0 |
| `colorRepresentation.commitOverlap` | 0 | 0 |
| `colorRepresentation.inertAndUnsupported` | 3 | 0 |
| `colorRepresentation.inertWithUnknownSupport` | 4 | 0 |
| `colorRepresentation.pixelFormatEvidence` | 0 | 0 |
| `colorRepresentation.pixelFormatRecipient` | 0 | 0 |
| `colorRepresentation.subsurfaceCommitState` | 0 | 0 |
| `colorRepresentation.unobservedCapabilities` | 0 | 0 |
| `colorRepresentation.unsupportedBindVersion` | 0 | 0 |
| `colorRepresentation.zeroBindVersion` | 0 | 1 |
| `contentType.unlistedType` | 0 | 0 |
| `contentType.unsupportedBindVersion` | 5 | 0 |
| `contentType.zeroBindVersion` | 0 | 0 |
| `core.eventWithoutLiveRecipient` | 0 | 0 |
| `core.incompatibleRole` | 0 | 0 |
| `core.requestConstraintOverlap` | 1 | 0 |
| `core.roleReserved` | 0 | 0 |
| `core.sharedRuleOwnershipOverlap` | 0 | 0 |
| `cursorShape.focusUnobserved` | 0 | 0 |
| `cursorShape.inactiveConstructorSource` | 0 | 0 |
| `cursorShape.invalidAndStale` | 0 | 0 |
| `cursorShape.invalidConstructorArguments` | 0 | 0 |
| `cursorShape.latestSerialUnobserved` | 0 | 0 |
| `cursorShape.sourceActivityUnknown` | 0 | 0 |
| `cursorShape.unsupportedBindVersion` | 0 | 1 |
| `dataControl.inactiveOffer` | 0 | 0 |
| `dataControl.offerAfterPrimary` | 0 | 0 |
| `dataControl.offerOnInvalidSource` | 0 | 0 |
| `dataControl.receiveClauseOverlap` | 0 | 0 |
| `dataControl.requestAfterFinished` | 0 | 0 |
| `dataControl.selectionClauseOverlap` | 0 | 0 |
| `dataControl.selectionSourceUnproven` | 0 | 0 |
| `dataControl.sourceClauseOverlap` | 0 | 0 |
| `dataControl.usedSourceBeforeEnum` | 1 | 0 |
| `dataDevice.afterFinish` | 0 | 0 |
| `dataDevice.askActionMismatch` | 0 | 0 |
| `dataDevice.cancelledSource` | 0 | 0 |
| `dataDevice.dragRoleAndGrab` | 0 | 0 |
| `dataDevice.expiredOffer` | 0 | 0 |
| `dataDevice.invalidGrab` | 0 | 0 |
| `dataDevice.offerActionOverlap` | 2 | 0 |
| `dataDevice.offerPurpose` | 0 | 0 |
| `dataDevice.overlappingDrag` | 0 | 0 |
| `dataDevice.selectionWithActions` | 0 | 0 |
| `dataDevice.sourceActionsTiming` | 2 | 0 |
| `dataDevice.unobservedGrab` | 0 | 7 |
| `dataDevice.unofferedMime` | 0 | 0 |
| `dataDevice.usedSource` | 0 | 0 |
| `decoration.` | 0 | 0 |
| `decoration.bufferedV1ConstructorRecipient` | 1 | 0 |
| `decoration.duplicateKdeDecoration` | 0 | 5 |
| `decoration.invalidKdeMode` | 0 | 2 |
| `decoration.kdeDeadSurface` | 0 | 1 |
| `decoration.repeatXdgMode` | 0 | 6 |
| `fixes.ackBeforeObservedRemoval` | 0 | 0 |
| `fixes.unsupportedBindVersion` | 8 | 0 |
| `foreignToplevel.invalidRectangleDefinition` | 0 | 2 |
| `foreignToplevel.rectangleOverlap` | 0 | 0 |
| `foreignToplevel.stopRepeated` | 0 | 7 |
| `gammaControl.setInactive` | 0 | 7 |
| `gammaControl.unresolvedClause` | 0 | 0 |
| `idleInhibit.unsupportedBindVersion` | 0 | 1 |
| `idleNotify.invalidConstructorArguments` | 0 | 0 |
| `idleNotify.unknownManagerVersion` | 0 | 0 |
| `idleNotify.unsupportedBindVersion` | 1 | 0 |
| `idleNotify.zeroBindVersion` | 0 | 0 |
| `imageCopyCapture.attachOverlap` | 0 | 0 |
| `imageCopyCapture.capturePrecedence` | 0 | 0 |
| `imageCopyCapture.damagePrecedence` | 0 | 0 |
| `imageCopyCapture.frameAfterStop` | 0 | 0 |
| `imageCopyCapture.removedOutputTiming` | 0 | 3 |
| `imageCopyCapture.unknownPointer` | 0 | 0 |
| `imageCopyCapture.unknownToplevel` | 0 | 0 |
| `keyboardShortcutsInhibit.constructorOverlap` | 0 | 0 |
| `layerShell.` | 0 | 0 |
| `layerShell.attachPrecedence` | 0 | 0 |
| `layerShell.automaticExclusiveEdge` | 0 | 1 |
| `layerShell.bufferBeforeAck` | 0 | 0 |
| `layerShell.bufferBeforeConfigure` | 2 | 0 |
| `layerShell.commitPrecedence` | 0 | 0 |
| `layerShell.constructorPrecedence` | 3 | 0 |
| `layerShell.duplicateConfigureSerial` | 0 | 1 |
| `layerShell.duplicateLayerResource` | 0 | 15 |
| `layerShell.exclusiveEdgeBitfield` | 0 | 2 |
| `layerShell.invalidAnchorAfterClosed` | 0 | 0 |
| `layerShell.invalidPopupParent` | 0 | 0 |
| `layerShell.invalidSetLayer` | 4 | 0 |
| `layerShell.legacyKeyboardMode` | 0 | 1 |
| `layerShell.popupLinkUnavailable` | 0 | 0 |
| `layerShell.unknownConfigureSerial` | 0 | 3 |
| `multipleConstructorErrors` | 2 | 0 |
| `output.constructorAfterRemoval` | 0 | 0 |
| `output.unknownBindVersion` | 0 | 0 |
| `output.unknownManagerVersion` | 0 | 0 |
| `outputManagement.requestAfterStop` | 2 | 0 |
| `outputManagement.setterErrorOrder` | 0 | 0 |
| `outputPower.unspecifiedSetMode` | 0 | 0 |
| `pointerConstraints.duplicateAfterPersistentUnconfined` | 0 | 0 |
| `pointerConstraints.duplicateUnknownLifetime` | 0 | 0 |
| `pointerConstraints.duplicateWithoutPointerCapability` | 0 | 3 |
| `pointerConstraints.missingPointerSeat` | 0 | 0 |
| `pointerConstraints.missingRegionRevision` | 0 | 0 |
| `pointerConstraints.overlappingDuplicateGaps` | 0 | 0 |
| `pointerConstraints.unknownLifetime` | 0 | 0 |
| `pointerConstraints.updateAfterConstraintEnded` | 0 | 0 |
| `primarySelection.cancelledSource` | 0 | 0 |
| `primarySelection.inactiveAndUnadvertised` | 0 | 0 |
| `primarySelection.inactiveOffer` | 0 | 0 |
| `primarySelection.unadvertisedMime` | 0 | 0 |
| `primarySelection.unsupportedBindVersion` | 0 | 0 |
| `relativePointer.invalidConstructorArguments` | 0 | 0 |
| `relativePointer.unknownSeat` | 0 | 0 |
| `relativePointer.unsupportedBindVersion` | 0 | 0 |
| `screencopy.copyAfterUnusedFailure` | 0 | 0 |
| `screencopy.copyBeforeOffersComplete` | 0 | 3 |
| `screencopy.copyFaultPrecedence` | 1 | 0 |
| `screencopy.unavailableCopyChoice` | 0 | 0 |
| `seat.cursorRoleAndSerial` | 0 | 2 |
| `seat.ignoredConstructorAfterRemoval` | 0 | 0 |
| `securityContext.originEvidenceConflict` | 0 | 0 |
| `securityContext.unsupportedVersion` | 0 | 2 |
| `sessionLock.ackAfterDefunct` | 0 | 0 |
| `sessionLock.commitAfterDefunct` | 0 | 1 |
| `sessionLock.commitPrecedence` | 1 | 0 |
| `sessionLock.constructAfterDefunct` | 0 | 12 |
| `sessionLock.constructorPrecedence` | 0 | 0 |
| `sessionLock.retirementPrecedence` | 0 | 0 |
| `sessionLock.unknownDimensions` | 0 | 4 |
| `sessionLock.unobservedSerial` | 0 | 10 |
| `shm.bufferExtentUnresolved` | 37 | 0 |
| `shm.bufferFaultPrecedence` | 0 | 0 |
| `shm.destroyedPendingBuffer` | 0 | 0 |
| `shm.legacyPoolError` | 130 | 0 |
| `shm.nonGrowingResize` | 0 | 2 |
| `shm.overlappingRows` | 0 | 0 |
| `shm.poolFaultPrecedence` | 31 | 0 |
| `shm.resizeExtentUnknown` | 0 | 0 |
| `shm.resizeFaultPrecedence` | 0 | 0 |
| `singlePixelBuffer.unsupportedBindVersion` | 0 | 4 |
| `tearingControl.inertHint` | 0 | 0 |
| `tearingControl.inertUnknownHint` | 0 | 0 |
| `tearingControl.unknownHint` | 0 | 13 |
| `textInput.actionWhileUnfocused` | 0 | 0 |
| `textInput.duplicateKeyboardGrab` | 0 | 3 |
| `textInput.invalidText` | 0 | 9 |
| `textInput.staleMethodCommit` | 0 | 0 |
| `toplevelTag.setterClausePartition` | 0 | 0 |
| `toplevelTag.versionEvidence` | 0 | 3 |
| `transientSeat.authorizationOverlap` | 0 | 0 |
| `transientSeat.unknownManagerVersion` | 0 | 1 |
| `viewporter.bufferGeometry` | 0 | 0 |
| `viewporter.commitPrecedence` | 0 | 0 |
| `viewporter.commitUncertainPrecedence` | 0 | 0 |
| `viewporter.constructor` | 0 | 0 |
| `viewporter.destinationPrecedence` | 1 | 0 |
| `viewporter.sourcePrecedence` | 0 | 0 |
| `viewporter.subsurfaceApplication` | 0 | 1 |
| `virtualKeyboard.invalidConstructorArguments` | 0 | 0 |
| `virtualKeyboard.keyState` | 0 | 0 |
| `virtualKeyboard.keyStateAndMissingMap` | 0 | 0 |
| `virtualKeyboard.keymapContents` | 0 | 174 |
| `virtualKeyboard.noKeymapFormat` | 0 | 10 |
| `virtualKeyboard.unsupportedBindVersion` | 0 | 1 |
| `virtualPointer.absoluteOutOfRange` | 0 | 9 |
| `virtualPointer.axisClauseOverlap` | 0 | 0 |
| `virtualPointer.constructorErrorOverlap` | 0 | 0 |
| `virtualPointer.invalidButtonState` | 0 | 2 |
| `virtualPointer.invalidConstructorArguments` | 0 | 0 |
| `virtualPointer.opaqueBinding` | 0 | 0 |
| `virtualPointer.unknownManagerVersion` | 0 | 0 |
| `virtualPointer.unknownPointer` | 0 | 0 |
| `virtualPointer.unsupportedManagerVersion` | 9 | 0 |
| `wl_surface.attach.overlap` | 0 | 0 |
| `wl_surface.destroy.overlap` | 0 | 0 |
| `wl_surface.set_buffer_scale.overlap` | 0 | 0 |
| `wl_surface.set_buffer_transform.overlap` | 0 | 0 |
| `workspace.commandDestination` | 0 | 4 |
| `xdgActivation.repeatCommit` | 0 | 0 |
| `xdgActivation.set_app_idAfterCommit` | 0 | 0 |
| `xdgActivation.set_serialAfterCommit` | 0 | 0 |
| `xdgActivation.set_surfaceAfterCommit` | 0 | 0 |
