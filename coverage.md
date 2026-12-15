# Recorded protocol coverage

The sweep replayed 5,021 inputs. It found 3,031
consistent, 113 divergent and 11,050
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

718 of 888 registered clause IDs have full evidence.
9 IDs have a partial observation in at least one additional program.
52 clause IDs have a matched mandatory error with open identity.
A zero means no retained explanation with the required evidence. It can
also reflect a recorded violation of the clause. Legacy request branches
without clause IDs are outside this denominator. The error catalog below
can expose identities that lack evidence even in those legacy rules.

| Clause | Programs with full evidence | Programs with open error identity | Partial programs and full example |
| --- | ---: | ---: | --- |
| `data_control.device.data_offer.introduce` | 56 | 0 | 0 · [generated/data-control/data_control.device.selection.used_source_before_enum.wlfz](generated/data-control/data_control.device.selection.used_source_before_enum.wlfz) |
| `data_control.device.destroy` | 13 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.device.finished` | 3 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.device.primary_selection.replace_offer` | 79 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.device.primary_selection.version` | 79 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.device.selection.after_finished` | 0 | 0 | 0 |
| `data_control.device.selection.replace_offer` | 86 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.device.selection.used_source_before_enum` | 0 | 2 | 0 |
| `data_control.device.set_primary_selection.clear` | 2 | 0 | 0 · [programs-all/00395.wlfz](programs-all/00395.wlfz) |
| `data_control.device.set_primary_selection.unsupported` | 0 | 0 | 0 |
| `data_control.device.set_primary_selection.use_source` | 31 | 0 | 0 · [generated/data-control/data_control.source.offer.after_primary.wlfz](generated/data-control/data_control.source.offer.after_primary.wlfz) |
| `data_control.device.set_primary_selection.used_source` | 6 | 0 | 1 · [programs-all/00968.wlfz](programs-all/00968.wlfz) |
| `data_control.device.set_primary_selection.version` | 0 | 0 | 0 |
| `data_control.device.set_selection.clear` | 22 | 0 | 0 · [generated/data-control/data_control.offer.destroy.wlfz](generated/data-control/data_control.offer.destroy.wlfz) |
| `data_control.device.set_selection.use_source` | 35 | 0 | 0 · [generated/data-control/data_control.device.selection.used_source_before_enum.wlfz](generated/data-control/data_control.device.selection.used_source_before_enum.wlfz) |
| `data_control.device.set_selection.used_source` | 2 | 0 | 5 · [programs-all/01492.wlfz](programs-all/01492.wlfz) |
| `data_control.manager.bind` | 246 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.manager.create_data_source` | 79 | 0 | 0 · [generated/data-control/data_control.device.selection.used_source_before_enum.wlfz](generated/data-control/data_control.device.selection.used_source_before_enum.wlfz) |
| `data_control.manager.destroy` | 11 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.manager.get_data_device` | 79 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `data_control.offer.destroy` | 4 | 0 | 0 · [generated/data-control/data_control.offer.destroy.wlfz](generated/data-control/data_control.offer.destroy.wlfz) |
| `data_control.offer.offer.mime` | 49 | 0 | 0 · [generated/data-control/data_control.device.selection.used_source_before_enum.wlfz](generated/data-control/data_control.device.selection.used_source_before_enum.wlfz) |
| `data_control.offer.receive` | 15 | 0 | 0 · [programs-all/00683.wlfz](programs-all/00683.wlfz) |
| `data_control.offer.receive.inactive` | 0 | 0 | 0 |
| `data_control.offer.receive.unlisted_mime` | 7 | 0 | 0 · [generated/data-control/gap-unlisted-mime-ext.wlfz](generated/data-control/gap-unlisted-mime-ext.wlfz) |
| `data_control.source.cancelled` | 19 | 0 | 0 · [generated/data-control/data_control.offer.destroy.wlfz](generated/data-control/data_control.offer.destroy.wlfz) |
| `data_control.source.destroy` | 4 | 0 | 0 · [generated/data-control/data_control.offer.destroy.wlfz](generated/data-control/data_control.offer.destroy.wlfz) |
| `data_control.source.offer.after_clipboard` | 11 | 0 | 0 · [programs-all/00923.wlfz](programs-all/00923.wlfz) |
| `data_control.source.offer.after_primary` | 0 | 0 | 0 |
| `data_control.source.offer.mime` | 71 | 0 | 0 · [generated/data-control/data_control.device.selection.used_source_before_enum.wlfz](generated/data-control/data_control.device.selection.used_source_before_enum.wlfz) |
| `data_control.source.send` | 22 | 0 | 0 · [generated/data-control/gap-unlisted-mime-ext.wlfz](generated/data-control/gap-unlisted-mime-ext.wlfz) |
| `ext_foreign_toplevel_handle_v1.app_id.stage` | 45 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_handle_v1.closed.make_inert` | 18 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_handle_v1.destroy.handle` | 6 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_handle_v1.done.publish` | 58 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_handle_v1.identifier.initial` | 58 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_handle_v1.identifier.printable_ascii` | 58 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_handle_v1.title.stage` | 50 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_image_capture_source_manager_v1.create_source.toplevel` | 43 | 0 | 0 · [generated/image-copy-capture/control-toplevel-source-outlives-factory.wlfz](generated/image-copy-capture/control-toplevel-source-outlives-factory.wlfz) |
| `ext_foreign_toplevel_image_capture_source_manager_v1.destroy.manager` | 2 | 0 | 0 · [generated/image-copy-capture/control-toplevel-source-outlives-factory.wlfz](generated/image-copy-capture/control-toplevel-source-outlives-factory.wlfz) |
| `ext_foreign_toplevel_list_v1.destroy.list` | 7 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_foreign_toplevel_list_v1.finished.end_notifications` | 17 | 0 | 0 · [generated/foreign-toplevel/ext_foreign_toplevel_list_v1.stop.repeated.wlfz](generated/foreign-toplevel/ext_foreign_toplevel_list_v1.stop.repeated.wlfz) |
| `ext_foreign_toplevel_list_v1.stop.notifications` | 10 | 0 | 0 · [generated/foreign-toplevel/gap-ext-metadata-close-and-stop.wlfz](generated/foreign-toplevel/gap-ext-metadata-close-and-stop.wlfz) |
| `ext_foreign_toplevel_list_v1.stop.repeated` | 0 | 0 | 0 |
| `ext_foreign_toplevel_list_v1.toplevel.introduce` | 58 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `ext_idle_notification_v1.destroy.retire` | 22 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notification_v1.idled.elapsed_input_only` | 26 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notification_v1.idled.elapsed_without_inhibition` | 29 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notification_v1.resumed.activity` | 12 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notification_v1.resumed.inhibition_started` | 0 | 0 | 0 |
| `ext_idle_notifier_v1.bind.manager` | 67 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notifier_v1.bind.unsupported_version` | 0 | 1 | 0 |
| `ext_idle_notifier_v1.create.invalid_object_arguments` | 0 | 0 | 0 |
| `ext_idle_notifier_v1.destroy.keep_notifications` | 19 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notifier_v1.get_idle_notification.create` | 36 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notifier_v1.get_input_idle_notification.create` | 31 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `ext_idle_notifier_v1.get_input_idle_notification.unsupported_version` | 0 | 0 | 0 |
| `ext_image_capture_source_v1.destroy.source` | 16 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.destroy.cursor` | 2 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.enter.crossing` | 10 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.get_capture_session.duplicate_session` | 9 | 0 | 0 · [programs-all/00809.wlfz](programs-all/00809.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.get_capture_session.session` | 6 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.hotspot.defer` | 10 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.leave.crossing` | 4 | 0 | 0 · [programs-all/00113.wlfz](programs-all/00113.wlfz) |
| `ext_image_copy_capture_cursor_session_v1.position.inside` | 10 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_frame_v1.attach_buffer.already_captured` | 0 | 0 | 0 |
| `ext_image_copy_capture_frame_v1.attach_buffer.replace` | 1 | 0 | 0 · [programs-all/00680.wlfz](programs-all/00680.wlfz) |
| `ext_image_copy_capture_frame_v1.capture.already_captured` | 1 | 0 | 0 · [programs-all/04333.wlfz](programs-all/04333.wlfz) |
| `ext_image_copy_capture_frame_v1.capture.begin` | 1 | 0 | 0 · [programs-all/00680.wlfz](programs-all/00680.wlfz) |
| `ext_image_copy_capture_frame_v1.capture.no_buffer` | 5 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_frame_v1.damage.before_ready` | 15 | 0 | 0 · [generated/image-copy-capture/control-output-frame-reuse.wlfz](generated/image-copy-capture/control-output-frame-reuse.wlfz) |
| `ext_image_copy_capture_frame_v1.damage_buffer.accumulate` | 1 | 0 | 0 · [generated/image-copy-capture/ext_image_copy_capture_frame_v1.damage_buffer.accumulate.wlfz](generated/image-copy-capture/ext_image_copy_capture_frame_v1.damage_buffer.accumulate.wlfz) |
| `ext_image_copy_capture_frame_v1.damage_buffer.already_captured` | 0 | 0 | 0 |
| `ext_image_copy_capture_frame_v1.damage_buffer.invalid_buffer_damage` | 9 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_frame_v1.destroy.frame` | 4 | 0 | 0 · [generated/image-copy-capture/control-frame-retire-before-reallocation.wlfz](generated/image-copy-capture/control-frame-retire-before-reallocation.wlfz) |
| `ext_image_copy_capture_frame_v1.failed.terminal` | 16 | 0 | 0 · [programs-all/00198.wlfz](programs-all/00198.wlfz) |
| `ext_image_copy_capture_frame_v1.presentation_time.before_ready` | 15 | 0 | 0 · [generated/image-copy-capture/control-output-frame-reuse.wlfz](generated/image-copy-capture/control-output-frame-reuse.wlfz) |
| `ext_image_copy_capture_frame_v1.ready.after_metadata` | 15 | 0 | 0 · [generated/image-copy-capture/control-output-frame-reuse.wlfz](generated/image-copy-capture/control-output-frame-reuse.wlfz) |
| `ext_image_copy_capture_frame_v1.transform.before_ready` | 15 | 0 | 0 · [generated/image-copy-capture/control-output-frame-reuse.wlfz](generated/image-copy-capture/control-output-frame-reuse.wlfz) |
| `ext_image_copy_capture_manager_v1.create_pointer_cursor_session.cursor` | 8 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_manager_v1.create_session.invalid_option` | 0 | 0 | 0 |
| `ext_image_copy_capture_manager_v1.create_session.session` | 69 | 0 | 0 · [generated/image-copy-capture/control-frame-retire-before-reallocation.wlfz](generated/image-copy-capture/control-frame-retire-before-reallocation.wlfz) |
| `ext_image_copy_capture_manager_v1.destroy.manager` | 10 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_session_v1.buffer_size.one_in_batch` | 72 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_session_v1.create_frame.duplicate_frame` | 12 | 0 | 0 · [programs-all/00095.wlfz](programs-all/00095.wlfz) |
| `ext_image_copy_capture_session_v1.create_frame.frame` | 8 | 0 | 0 · [generated/image-copy-capture/control-frame-retire-before-reallocation.wlfz](generated/image-copy-capture/control-frame-retire-before-reallocation.wlfz) |
| `ext_image_copy_capture_session_v1.destroy.keep_frames` | 8 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_session_v1.dmabuf_device.at_most_one` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.dmabuf_format.advertise` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.done.complete_batch` | 72 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_session_v1.shm_format.advertise` | 72 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_image_copy_capture_session_v1.stopped.output_removal_timing` | 0 | 0 | 0 |
| `ext_image_copy_capture_session_v1.stopped.unavailable` | 19 | 0 | 0 · [generated/image-copy-capture/control-output-removal-after-batch.wlfz](generated/image-copy-capture/control-output-removal-after-batch.wlfz) |
| `ext_output_image_capture_source_manager_v1.create_source.output` | 49 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_output_image_capture_source_manager_v1.destroy.manager` | 9 | 0 | 0 · [generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz](generated/image-copy-capture/control-cursor-destroy-with-virtual-pointer.wlfz) |
| `ext_session_lock_manager_v1.destroy.retire` | 14 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.destroy.retire.wlfz](generated/session-lock/ext_session_lock_v1.destroy.retire.wlfz) |
| `ext_session_lock_manager_v1.lock.create` | 122 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz](generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz) |
| `ext_session_lock_surface_v1.ack_configure.consume` | 35 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz](generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz) |
| `ext_session_lock_surface_v1.ack_configure.invalid_serial` | 2 | 0 | 0 · [programs-all/03854.wlfz](programs-all/03854.wlfz) |
| `ext_session_lock_surface_v1.commit.commit_before_first_ack` | 3 | 1 | 0 · [programs-all/01482.wlfz](programs-all/01482.wlfz) |
| `ext_session_lock_surface_v1.commit.content` | 34 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz](generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz) |
| `ext_session_lock_surface_v1.commit.dimensions_mismatch` | 5 | 1 | 0 · [programs-all/00655.wlfz](programs-all/00655.wlfz) |
| `ext_session_lock_surface_v1.commit.null_buffer` | 4 | 1 | 0 · [programs-all/01482.wlfz](programs-all/01482.wlfz) |
| `ext_session_lock_surface_v1.destroy.retire` | 7 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.unlock_and_destroy.invalid_unlock.wlfz](generated/session-lock/ext_session_lock_v1.unlock_and_destroy.invalid_unlock.wlfz) |
| `ext_session_lock_v1.destroy.invalid_destroy` | 0 | 0 | 8 |
| `ext_session_lock_v1.destroy.retire` | 2 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.destroy.retire.wlfz](generated/session-lock/ext_session_lock_v1.destroy.retire.wlfz) |
| `ext_session_lock_v1.get_lock_surface.already_constructed` | 1 | 0 | 0 · [programs-all/03753.wlfz](programs-all/03753.wlfz) |
| `ext_session_lock_v1.get_lock_surface.configure` | 85 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz](generated/session-lock/ext_session_lock_v1.destroy.invalid_destroy.wlfz) |
| `ext_session_lock_v1.get_lock_surface.duplicate_output` | 4 | 0 | 0 · [programs-all/00528.wlfz](programs-all/00528.wlfz) |
| `ext_session_lock_v1.get_lock_surface.role` | 1 | 0 | 0 · [targeted/session-lock/subsurface-role-conflict.wlfz](targeted/session-lock/subsurface-role-conflict.wlfz) |
| `ext_session_lock_v1.unlock_and_destroy.invalid_unlock` | 0 | 0 | 0 |
| `ext_session_lock_v1.unlock_and_destroy.retire` | 29 | 0 | 0 · [generated/session-lock/ext_session_lock_v1.destroy.retire.wlfz](generated/session-lock/ext_session_lock_v1.destroy.retire.wlfz) |
| `ext_transient_seat_manager_v1.bind.manager` | 140 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `ext_transient_seat_manager_v1.create.allowed` | 128 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `ext_transient_seat_manager_v1.create.denied` | 0 | 0 | 0 |
| `ext_transient_seat_manager_v1.destroy.frame_handles` | 18 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `ext_transient_seat_v1.denied.once` | 0 | 0 | 0 |
| `ext_transient_seat_v1.destroy.remove_seat` | 65 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `ext_transient_seat_v1.ready.advertised_seat` | 128 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `ext_workspace_group_handle_v1.capabilities.ignore_unsupported` | 0 | 0 | 0 |
| `ext_workspace_group_handle_v1.capabilities.replace` | 82 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_group_handle_v1.create_workspace.stage` | 11 | 0 | 0 · [generated/workspace/gap-pending-before-manager-stop.wlfz](generated/workspace/gap-pending-before-manager-stop.wlfz) |
| `ext_workspace_group_handle_v1.destroy.retire` | 9 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_group_handle_v1.output_enter.add` | 13 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz](generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz) |
| `ext_workspace_group_handle_v1.output_leave.remove` | 0 | 0 | 0 |
| `ext_workspace_group_handle_v1.removed.ignore` | 1 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.removed.ignore.wlfz](generated/workspace/ext_workspace_group_handle_v1.removed.ignore.wlfz) |
| `ext_workspace_group_handle_v1.removed.make_inert` | 10 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz](generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz) |
| `ext_workspace_group_handle_v1.workspace_enter.add` | 82 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_group_handle_v1.workspace_leave.remove` | 22 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz](generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz) |
| `ext_workspace_handle_v1.activate.stage` | 10 | 0 | 0 · [generated/workspace/gap-pending-before-manager-stop.wlfz](generated/workspace/gap-pending-before-manager-stop.wlfz) |
| `ext_workspace_handle_v1.assign.stage` | 10 | 0 | 0 · [generated/workspace/gap-cross-binding-commit.wlfz](generated/workspace/gap-cross-binding-commit.wlfz) |
| `ext_workspace_handle_v1.capabilities.ignore_unsupported` | 10 | 0 | 0 · [generated/workspace/overlap-workspace-removed-unsupported.wlfz](generated/workspace/overlap-workspace-removed-unsupported.wlfz) |
| `ext_workspace_handle_v1.capabilities.replace` | 85 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_handle_v1.coordinates.replace` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.deactivate.stage` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.destroy.retire` | 15 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_handle_v1.id.assign_once` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.name.replace` | 85 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_handle_v1.remove.stage` | 0 | 0 | 0 |
| `ext_workspace_handle_v1.removed.ignore` | 8 | 0 | 0 · [generated/workspace/overlap-workspace-removed-unsupported.wlfz](generated/workspace/overlap-workspace-removed-unsupported.wlfz) |
| `ext_workspace_handle_v1.removed.make_inert` | 23 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz](generated/workspace/ext_workspace_group_handle_v1.output_leave.remove.wlfz) |
| `ext_workspace_handle_v1.state.replace` | 85 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_manager_v1.bind.create` | 72 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_manager_v1.commit.apply_batch` | 32 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.removed.ignore.wlfz](generated/workspace/ext_workspace_group_handle_v1.removed.ignore.wlfz) |
| `ext_workspace_manager_v1.done.publish` | 88 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_manager_v1.finished.retire` | 42 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_manager_v1.stop.invalid_object` | 2 | 0 | 0 · [programs-all/02545.wlfz](programs-all/02545.wlfz) |
| `ext_workspace_manager_v1.stop.request_finished` | 42 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_manager_v1.workspace.announce_unassigned` | 85 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `ext_workspace_manager_v1.workspace_group.announce` | 82 | 0 | 0 · [generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz](generated/workspace/ext_workspace_group_handle_v1.destroy.retire.wlfz) |
| `foreign_toplevel.manager.bind` | 148 | 0 | 0 · [generated/foreign-toplevel/ext_foreign_toplevel_list_v1.stop.repeated.wlfz](generated/foreign-toplevel/ext_foreign_toplevel_list_v1.stop.repeated.wlfz) |
| `org_kde_kwin_server_decoration.release.retire` | 8 | 0 | 0 · [generated/decoration/control-kde-release-after-surface.wlfz](generated/decoration/control-kde-release-after-surface.wlfz) |
| `org_kde_kwin_server_decoration.request_mode.acknowledge` | 9 | 0 | 0 · [generated/decoration/gap-xdg-kde-coexistence.wlfz](generated/decoration/gap-xdg-kde-coexistence.wlfz) |
| `org_kde_kwin_server_decoration.request_mode.dead_surface` | 0 | 0 | 0 |
| `org_kde_kwin_server_decoration.request_mode.unknown_mode` | 0 | 0 | 0 |
| `org_kde_kwin_server_decoration_manager.bind.default_mode` | 50 | 0 | 0 · [generated/decoration/control-kde-release-after-surface.wlfz](generated/decoration/control-kde-release-after-surface.wlfz) |
| `org_kde_kwin_server_decoration_manager.create.duplicate` | 0 | 0 | 0 |
| `org_kde_kwin_server_decoration_manager.create.initial_mode` | 17 | 0 | 0 · [generated/decoration/control-kde-release-after-surface.wlfz](generated/decoration/control-kde-release-after-surface.wlfz) |
| `wl_buffer.destroy.retire` | 139 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_buffer.release.multiple_surfaces` | 2 | 0 | 0 · [generated/shm-buffer/control-buffer-shared-with-subsurface.wlfz](generated/shm-buffer/control-buffer-shared-with-subsurface.wlfz) |
| `wl_buffer.release.single_surface` | 432 | 0 | 0 · [generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz](generated/foreign-toplevel/gap-ext-list-destroy-retains-handle.wlfz) |
| `wl_data_device.release.destroy` | 5 | 0 | 0 · [generated/data-device/wl_data_device.start_drag.start.wlfz](generated/data-device/wl_data_device.start_drag.start.wlfz) |
| `wl_data_device.set_selection.drag_source` | 0 | 0 | 0 |
| `wl_data_device.set_selection.select` | 18 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_data_device.set_selection.unset` | 8 | 0 | 0 · [generated/data-device/gap-cancelled-source.wlfz](generated/data-device/gap-cancelled-source.wlfz) |
| `wl_data_device.start_drag.invalid_grab` | 0 | 0 | 0 |
| `wl_data_device.start_drag.role` | 0 | 0 | 0 |
| `wl_data_device.start_drag.start` | 42 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `wl_data_device_manager.create_data_source.create` | 80 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `wl_data_device_manager.get_data_device.create` | 146 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `wl_data_device_manager.release.destroy` | 0 | 0 | 0 |
| `wl_data_offer.accept.record` | 9 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `wl_data_offer.destroy.destroy` | 7 | 0 | 0 · [generated/data-device/wl_data_device.start_drag.start.wlfz](generated/data-device/wl_data_device.start_drag.start.wlfz) |
| `wl_data_offer.finish.complete` | 4 | 0 | 0 · [generated/data-device/wl_data_offer.finish.complete.wlfz](generated/data-device/wl_data_offer.finish.complete.wlfz) |
| `wl_data_offer.finish.invalid_finish` | 1 | 0 | 0 · [targeted/data-device/selection-finish.wlfz](targeted/data-device/selection-finish.wlfz) |
| `wl_data_offer.finish.requests_after_finish` | 0 | 0 | 0 |
| `wl_data_offer.finish.untimely` | 1 | 0 | 0 · [programs-all/02914.wlfz](programs-all/02914.wlfz) |
| `wl_data_offer.receive.transfer` | 5 | 0 | 0 · [generated/data-device/wl_data_offer.finish.complete.wlfz](generated/data-device/wl_data_offer.finish.complete.wlfz) |
| `wl_data_offer.set_actions.ask_outside_source_mask` | 0 | 0 | 0 |
| `wl_data_offer.set_actions.invalid_action` | 1 | 0 | 0 · [generated/data-device/wl_data_offer.set_actions.invalid_action.wlfz](generated/data-device/wl_data_offer.set_actions.invalid_action.wlfz) |
| `wl_data_offer.set_actions.invalid_action_mask` | 1 | 0 | 0 · [generated/data-device/wl_data_offer.set_actions.invalid_action_mask.wlfz](generated/data-device/wl_data_offer.set_actions.invalid_action_mask.wlfz) |
| `wl_data_offer.set_actions.invalid_offer` | 1 | 0 | 0 · [targeted/data-device/selection-set-actions.wlfz](targeted/data-device/selection-set-actions.wlfz) |
| `wl_data_offer.set_actions.negotiate` | 9 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `wl_data_source.destroy.cancel` | 16 | 0 | 0 · [generated/data-device/wl_data_device.start_drag.start.wlfz](generated/data-device/wl_data_device.start_drag.start.wlfz) |
| `wl_data_source.offer.advertise` | 73 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `wl_data_source.set_actions.invalid_action_mask` | 5 | 0 | 0 · [programs-all/02449.wlfz](programs-all/02449.wlfz) |
| `wl_data_source.set_actions.record` | 44 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `wl_data_source.set_actions.timing` | 0 | 3 | 0 |
| `wl_display.get_registry.create` | 30 | 0 | 0 · [generated/fixes/control-registry-id-reuse.wlfz](generated/fixes/control-registry-id-reuse.wlfz) |
| `wl_fixes.ack_global_remove.acknowledge` | 0 | 0 | 0 |
| `wl_fixes.ack_global_remove.invalid_ack_remove` | 0 | 0 | 0 |
| `wl_fixes.ack_global_remove.version` | 0 | 0 | 0 |
| `wl_fixes.ack_global_remove.without_notice` | 0 | 0 | 0 |
| `wl_fixes.bind.unsupported_version` | 0 | 9 | 0 |
| `wl_fixes.bind.version` | 61 | 0 | 0 · [generated/fixes/control-registry-id-reuse.wlfz](generated/fixes/control-registry-id-reuse.wlfz) |
| `wl_fixes.destroy.retire` | 9 | 0 | 0 · [generated/fixes/control-registry-id-reuse.wlfz](generated/fixes/control-registry-id-reuse.wlfz) |
| `wl_fixes.destroy_registry.retire_registry` | 30 | 0 | 0 · [generated/fixes/control-registry-id-reuse.wlfz](generated/fixes/control-registry-id-reuse.wlfz) |
| `wl_fixes.registry.invalid_argument` | 0 | 0 | 0 |
| `wl_keyboard.enter.assign_focus` | 171 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_keyboard.key.press` | 62 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_keyboard.key.release` | 31 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_keyboard.key.repeat` | 0 | 0 | 0 |
| `wl_keyboard.key.repeat_info_precedes_press` | 62 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_keyboard.key.require_focus` | 62 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_keyboard.leave.clear_focus` | 55 | 0 | 0 · [generated/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices.wlfz](generated/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices.wlfz) |
| `wl_keyboard.release.destroy` | 29 | 0 | 0 · [generated/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices.wlfz](generated/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices.wlfz) |
| `wl_keyboard.repeat_info.nonnegative` | 309 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_output.bind.create` | 487 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_output.description.stage` | 433 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_output.done.publish` | 491 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_output.geometry.stage` | 529 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_output.mode.stage_current` | 529 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_output.name.stage_once` | 433 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_output.release.retire` | 85 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_output.scale.stage_positive` | 491 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `wl_pointer.axis.satisfy_pairing` | 11 | 0 | 0 · [generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz](generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz) |
| `wl_pointer.axis_discrete.one_per_axis` | 4 | 0 | 0 · [generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz](generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz) |
| `wl_pointer.axis_discrete.version` | 4 | 0 | 0 · [generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz](generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz) |
| `wl_pointer.axis_relative_direction.expect_axis` | 7 | 0 | 0 · [programs-all/00626.wlfz](programs-all/00626.wlfz) |
| `wl_pointer.axis_source.one_per_frame` | 12 | 0 | 0 · [generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz](generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz) |
| `wl_pointer.axis_value120.nonzero` | 8 | 0 | 0 · [generated/seat/wl_pointer.axis_discrete.version.wlfz](generated/seat/wl_pointer.axis_discrete.version.wlfz) |
| `wl_pointer.enter.assign_focus` | 235 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `wl_pointer.frame.close_axes` | 235 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `wl_pointer.leave.clear_focus` | 166 | 0 | 0 · [generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz](generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz) |
| `wl_pointer.release.destroy` | 45 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wl_pointer.set_cursor.assign` | 36 | 0 | 0 · [generated/seat/cursor-fresh-role-control.wlfz](generated/seat/cursor-fresh-role-control.wlfz) |
| `wl_pointer.set_cursor.ignore_serial` | 35 | 0 | 0 · [programs-all/00431.wlfz](programs-all/00431.wlfz) |
| `wl_pointer.set_cursor.role` | 0 | 0 | 0 |
| `wl_pointer.warp.exclude_enter_or_motion` | 235 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `wl_pointer.warp.mark_frame` | 0 | 0 | 0 |
| `wl_registry.bind.seat` | 1332 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wl_registry.global.transient_seat_advertisement` | 4221 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_registry.global_remove.fixes_acknowledgment` | 0 | 0 | 0 |
| `wl_registry.global_remove.output_incarnations` | 27 | 0 | 0 · [generated/export-dmabuf/gap-permanent-source-identity.wlfz](generated/export-dmabuf/gap-permanent-source-identity.wlfz) |
| `wl_registry.global_remove.transient_seat_advertisement` | 119 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `wl_registry.global_remove.transient_seat_inert` | 61 | 0 | 0 · [generated/data-control/control-wlr-device-finished.wlfz](generated/data-control/control-wlr-device-finished.wlfz) |
| `wl_seat.capabilities.replace` | 1410 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wl_seat.get_device.removed_global` | 0 | 0 | 0 |
| `wl_seat.get_keyboard.initialize` | 327 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `wl_seat.get_keyboard.missing_capability` | 90 | 0 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `wl_seat.get_pointer.initialize` | 457 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wl_seat.get_pointer.missing_capability` | 85 | 0 | 0 · [programs-all/00091.wlfz](programs-all/00091.wlfz) |
| `wl_seat.get_touch.initialize` | 64 | 0 | 0 · [generated/seat/touch-down-motion-up-cancel.wlfz](generated/seat/touch-down-motion-up-cancel.wlfz) |
| `wl_seat.get_touch.missing_capability` | 57 | 0 | 0 · [programs-all/00009.wlfz](programs-all/00009.wlfz) |
| `wl_seat.name.global_identity` | 1395 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wl_seat.name.once` | 1395 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wl_seat.release.destroy` | 116 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wl_shm.bind.resource` | 2215 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_shm.create_pool.create` | 2080 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_shm.create_pool.invalid_fd` | 11 | 34 | 0 · [programs-all/00519.wlfz](programs-all/00519.wlfz) |
| `wl_shm.create_pool.invalid_size` | 33 | 34 | 0 · [programs-all/00005.wlfz](programs-all/00005.wlfz) |
| `wl_shm.format.advertise` | 2313 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_shm.release.retire` | 16 | 0 | 0 · [generated/color-representation/control-advertised-formats.wlfz](generated/color-representation/control-advertised-formats.wlfz) |
| `wl_shm_pool.create_buffer.create` | 2057 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_shm_pool.create_buffer.extent_unresolved` | 0 | 39 | 0 |
| `wl_shm_pool.create_buffer.invalid_bounds` | 0 | 129 | 0 |
| `wl_shm_pool.create_buffer.overlapping_rows` | 0 | 0 | 0 |
| `wl_shm_pool.create_buffer.unadvertised_format` | 0 | 95 | 0 |
| `wl_shm_pool.destroy.retire` | 80 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_shm_pool.resize.grow` | 17 | 0 | 0 · [generated/shm-buffer/control-v1-packed-padded-stride.wlfz](generated/shm-buffer/control-v1-packed-padded-stride.wlfz) |
| `wl_shm_pool.resize.non_growing` | 0 | 0 | 0 |
| `wl_shm_pool.resize.unmapped_extent` | 0 | 0 | 0 |
| `wl_subcompositor.destroy.unbind` | 8 | 0 | 0 · [generated/alpha-modifier/control-synchronized-child-commit.wlfz](generated/alpha-modifier/control-synchronized-child-commit.wlfz) |
| `wl_subcompositor.get_subsurface.conflicting_role` | 2 | 1 | 0 · [programs-all/03340.wlfz](programs-all/03340.wlfz) |
| `wl_subcompositor.get_subsurface.create` | 141 | 0 | 0 · [generated/alpha-modifier/control-synchronized-child-commit.wlfz](generated/alpha-modifier/control-synchronized-child-commit.wlfz) |
| `wl_subcompositor.get_subsurface.invalid_object` | 0 | 0 | 0 |
| `wl_subcompositor.get_subsurface.invalid_parent` | 6 | 5 | 0 · [generated/subsurface/wl_subcompositor.get_subsurface.invalid_parent.wlfz](generated/subsurface/wl_subcompositor.get_subsurface.invalid_parent.wlfz) |
| `wl_subcompositor.get_subsurface.live_role` | 4 | 4 | 0 · [generated/subsurface/wl_subcompositor.get_subsurface.live_role.wlfz](generated/subsurface/wl_subcompositor.get_subsurface.live_role.wlfz) |
| `wl_subsurface.commit.dcu` | 37 | 0 | 0 · [generated/layer-shell/gap-role-buffer.wlfz](generated/layer-shell/gap-role-buffer.wlfz) |
| `wl_subsurface.commit.orphan` | 0 | 0 | 0 |
| `wl_subsurface.commit.scu` | 86 | 0 | 0 · [generated/alpha-modifier/control-synchronized-child-commit.wlfz](generated/alpha-modifier/control-synchronized-child-commit.wlfz) |
| `wl_subsurface.destroy.unlink` | 14 | 0 | 0 · [generated/alpha-modifier/control-synchronized-child-commit.wlfz](generated/alpha-modifier/control-synchronized-child-commit.wlfz) |
| `wl_subsurface.offset.ignore` | 5 | 0 | 0 · [generated/subsurface/control-commit-mode-and-placement.wlfz](generated/subsurface/control-commit-mode-and-placement.wlfz) |
| `wl_subsurface.place.bad_surface` | 14 | 0 | 0 · [programs-all/00610.wlfz](programs-all/00610.wlfz) |
| `wl_subsurface.place.orphan` | 0 | 0 | 0 |
| `wl_subsurface.place_above.pending` | 15 | 0 | 0 · [generated/subsurface/control-commit-mode-and-placement.wlfz](generated/subsurface/control-commit-mode-and-placement.wlfz) |
| `wl_subsurface.place_below.pending` | 16 | 0 | 0 · [generated/subsurface/control-commit-mode-and-placement.wlfz](generated/subsurface/control-commit-mode-and-placement.wlfz) |
| `wl_subsurface.set_desync.desynchronize` | 43 | 0 | 0 · [generated/layer-shell/gap-role-buffer.wlfz](generated/layer-shell/gap-role-buffer.wlfz) |
| `wl_subsurface.set_mode.orphan` | 0 | 0 | 0 |
| `wl_subsurface.set_position.orphan` | 0 | 0 | 0 |
| `wl_subsurface.set_position.pending` | 96 | 0 | 0 · [generated/fractional-scale/gap-subsurface-rounding.wlfz](generated/fractional-scale/gap-subsurface-rounding.wlfz) |
| `wl_subsurface.set_sync.synchronize` | 12 | 0 | 0 · [generated/subsurface/control-commit-mode-and-placement.wlfz](generated/subsurface/control-commit-mode-and-placement.wlfz) |
| `wl_surface.attach.invalid_offset` | 26 | 5 | 0 · [generated/core/attach-invalid-offset.wlfz](generated/core/attach-invalid-offset.wlfz) |
| `wl_surface.commit.destroyed_pending_buffer` | 0 | 0 | 0 |
| `wl_surface.commit.invalid_size` | 4 | 3 | 0 · [programs-all/00668.wlfz](programs-all/00668.wlfz) |
| `wl_surface.commit.shm_buffer_use` | 1855 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wl_surface.destroy.defunct_role_object` | 0 | 0 | 9 |
| `wl_surface.set_buffer_scale.invalid_scale` | 92 | 0 | 1 · [generated/core/scale-invalid.wlfz](generated/core/scale-invalid.wlfz) |
| `wl_surface.set_buffer_scale.pending` | 822 | 0 | 0 · [generated/core/control-invalid-size-roleless.wlfz](generated/core/control-invalid-size-roleless.wlfz) |
| `wl_surface.set_buffer_transform.invalid_transform` | 7 | 0 | 0 · [generated/core/transform-invalid.wlfz](generated/core/transform-invalid.wlfz) |
| `wl_surface.set_buffer_transform.pending` | 53 | 0 | 0 · [generated/core/transform-seven.wlfz](generated/core/transform-seven.wlfz) |
| `wl_touch.cancel.release_contacts` | 3 | 0 | 0 · [generated/seat/touch-down-motion-up-cancel.wlfz](generated/seat/touch-down-motion-up-cancel.wlfz) |
| `wl_touch.down.allocate_contact` | 30 | 0 | 0 · [generated/seat/touch-down-motion-up-cancel.wlfz](generated/seat/touch-down-motion-up-cancel.wlfz) |
| `wl_touch.frame.nonempty` | 30 | 0 | 0 · [generated/seat/touch-down-motion-up-cancel.wlfz](generated/seat/touch-down-motion-up-cancel.wlfz) |
| `wl_touch.motion.require_contact` | 4 | 0 | 0 · [generated/seat/touch-down-motion-up-cancel.wlfz](generated/seat/touch-down-motion-up-cancel.wlfz) |
| `wl_touch.orientation.require_contact` | 0 | 0 | 0 |
| `wl_touch.release.destroy` | 2 | 0 | 0 · [generated/seat/touch-down-motion-up-cancel.wlfz](generated/seat/touch-down-motion-up-cancel.wlfz) |
| `wl_touch.shape.require_contact` | 0 | 0 | 0 |
| `wl_touch.up.release_contact` | 5 | 0 | 0 · [generated/seat/touch-down-motion-up-cancel.wlfz](generated/seat/touch-down-motion-up-cancel.wlfz) |
| `wp_alpha_modifier_surface_v1.destroy.reset_pending` | 14 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wp_alpha_modifier_surface_v1.request.no_surface` | 2 | 0 | 0 · [programs-all/00790.wlfz](programs-all/00790.wlfz) |
| `wp_alpha_modifier_surface_v1.set_multiplier.pending` | 27 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wp_alpha_modifier_v1.destroy.keep_children` | 8 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wp_alpha_modifier_v1.get_surface.already_constructed` | 2 | 0 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_alpha_modifier_v1.get_surface.associate` | 32 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `wp_color_representation_manager_v1.bind.initialize` | 59 | 0 | 0 · [generated/color-representation/control-advertised-formats.wlfz](generated/color-representation/control-advertised-formats.wlfz) |
| `wp_color_representation_manager_v1.bind.unsupported_version` | 0 | 0 | 0 |
| `wp_color_representation_manager_v1.destroy.keep_children` | 5 | 0 | 0 · [generated/color-representation/control-advertised-formats.wlfz](generated/color-representation/control-advertised-formats.wlfz) |
| `wp_color_representation_manager_v1.done.seal` | 72 | 0 | 0 · [generated/color-representation/control-advertised-formats.wlfz](generated/color-representation/control-advertised-formats.wlfz) |
| `wp_color_representation_manager_v1.get_surface.associate` | 34 | 0 | 0 · [generated/color-representation/control-destroy-inert-child.wlfz](generated/color-representation/control-destroy-inert-child.wlfz) |
| `wp_color_representation_manager_v1.get_surface.surface_exists` | 1 | 0 | 0 · [programs-all/01005.wlfz](programs-all/01005.wlfz) |
| `wp_color_representation_manager_v1.supported_alpha_mode.once` | 72 | 0 | 0 · [generated/color-representation/control-advertised-formats.wlfz](generated/color-representation/control-advertised-formats.wlfz) |
| `wp_color_representation_manager_v1.supported_coefficients_and_ranges.once` | 72 | 0 | 0 · [generated/color-representation/control-advertised-formats.wlfz](generated/color-representation/control-advertised-formats.wlfz) |
| `wp_color_representation_surface_v1.commit.chroma_pixel_format` | 0 | 0 | 0 |
| `wp_color_representation_surface_v1.commit.matrix_pixel_format` | 0 | 0 | 0 |
| `wp_color_representation_surface_v1.destroy.reset_pending` | 9 | 0 | 0 · [generated/color-representation/control-destroy-inert-child.wlfz](generated/color-representation/control-destroy-inert-child.wlfz) |
| `wp_color_representation_surface_v1.set.inert` | 3 | 7 | 0 · [programs-all/00607.wlfz](programs-all/00607.wlfz) |
| `wp_color_representation_surface_v1.set_alpha_mode.alpha_mode` | 4 | 0 | 0 · [programs-all/01653.wlfz](programs-all/01653.wlfz) |
| `wp_color_representation_surface_v1.set_alpha_mode.pending` | 16 | 0 | 0 · [generated/color-representation/control-live-child-after-manager.wlfz](generated/color-representation/control-live-child-after-manager.wlfz) |
| `wp_color_representation_surface_v1.set_chroma_location.chroma_location` | 1 | 0 | 0 · [programs-all/02943.wlfz](programs-all/02943.wlfz) |
| `wp_color_representation_surface_v1.set_chroma_location.pending` | 8 | 0 | 0 · [generated/color-representation/control-stage-commit-reset.wlfz](generated/color-representation/control-stage-commit-reset.wlfz) |
| `wp_color_representation_surface_v1.set_coefficients_and_range.coefficients` | 2 | 3 | 0 · [programs-all/00790.wlfz](programs-all/00790.wlfz) |
| `wp_color_representation_surface_v1.set_coefficients_and_range.pending` | 7 | 0 | 0 · [generated/color-representation/control-live-child-after-manager.wlfz](generated/color-representation/control-live-child-after-manager.wlfz) |
| `wp_content_type_manager_v1.bind.manager` | 69 | 0 | 0 · [generated/content-type/control-synchronized-content-hints.wlfz](generated/content-type/control-synchronized-content-hints.wlfz) |
| `wp_content_type_manager_v1.bind.unsupported_version` | 0 | 6 | 0 |
| `wp_content_type_manager_v1.destroy.keep_children` | 5 | 0 | 0 · [generated/content-type/control-synchronized-content-hints.wlfz](generated/content-type/control-synchronized-content-hints.wlfz) |
| `wp_content_type_manager_v1.get_surface_content_type.already_constructed` | 1 | 0 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_content_type_manager_v1.get_surface_content_type.associate` | 23 | 0 | 0 · [generated/content-type/control-synchronized-content-hints.wlfz](generated/content-type/control-synchronized-content-hints.wlfz) |
| `wp_content_type_v1.destroy.inert` | 2 | 0 | 0 · [generated/content-type/wp_content_type_v1.destroy.inert.wlfz](generated/content-type/wp_content_type_v1.destroy.inert.wlfz) |
| `wp_content_type_v1.destroy.reset_pending` | 9 | 0 | 0 · [generated/content-type/control-synchronized-content-hints.wlfz](generated/content-type/control-synchronized-content-hints.wlfz) |
| `wp_content_type_v1.set_content_type.inert` | 1 | 0 | 0 · [generated/content-type/wp_content_type_v1.set_content_type.inert.wlfz](generated/content-type/wp_content_type_v1.set_content_type.inert.wlfz) |
| `wp_content_type_v1.set_content_type.pending` | 17 | 0 | 0 · [generated/content-type/control-synchronized-content-hints.wlfz](generated/content-type/control-synchronized-content-hints.wlfz) |
| `wp_content_type_v1.set_content_type.unlisted_type` | 0 | 0 | 0 |
| `wp_cursor_shape_device_v1.destroy.retire` | 13 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wp_cursor_shape_device_v1.pointer_capability_removed.inert` | 4 | 0 | 0 · [programs-all/01691.wlfz](programs-all/01691.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.ignore_serial` | 7 | 0 | 0 · [generated/cursor-shape/gap-latest-serial-unobserved.wlfz](generated/cursor-shape/gap-latest-serial-unobserved.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.inert` | 2 | 0 | 0 · [programs-all/01691.wlfz](programs-all/01691.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.invalid_shape` | 3 | 0 | 0 · [programs-all/01653.wlfz](programs-all/01653.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.replace` | 30 | 0 | 0 · [generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz](generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz) |
| `wp_cursor_shape_device_v1.set_shape.unfocused` | 9 | 0 | 0 · [generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.unfocused.wlfz](generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.unfocused.wlfz) |
| `wp_cursor_shape_device_v1.tablet_removed.inert` | 13 | 0 | 0 · [programs-all/00069.wlfz](programs-all/00069.wlfz) |
| `wp_cursor_shape_manager_v1.bind.manager` | 190 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wp_cursor_shape_manager_v1.destroy.retire` | 10 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wp_cursor_shape_manager_v1.get_pointer.create` | 24 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `wp_cursor_shape_manager_v1.get_tablet_tool_v2.create` | 24 | 0 | 0 · [programs-all/00069.wlfz](programs-all/00069.wlfz) |
| `wp_fractional_scale_manager_v1.destroy.keep_children` | 6 | 0 | 0 · [generated/fractional-scale/gap-orphan-event-lifetime.wlfz](generated/fractional-scale/gap-orphan-event-lifetime.wlfz) |
| `wp_fractional_scale_manager_v1.get_fractional_scale.associate` | 28 | 0 | 0 · [generated/fractional-scale/gap-orphan-event-lifetime.wlfz](generated/fractional-scale/gap-orphan-event-lifetime.wlfz) |
| `wp_fractional_scale_manager_v1.get_fractional_scale.fractional_scale_exists` | 2 | 0 | 0 · [programs-all/01554.wlfz](programs-all/01554.wlfz) |
| `wp_fractional_scale_v1.destroy.detach` | 20 | 0 | 0 · [generated/fractional-scale/gap-orphan-event-lifetime.wlfz](generated/fractional-scale/gap-orphan-event-lifetime.wlfz) |
| `wp_fractional_scale_v1.preferred_scale.suggestion` | 16 | 0 | 0 · [generated/fractional-scale/gap-orphan-event-lifetime.wlfz](generated/fractional-scale/gap-orphan-event-lifetime.wlfz) |
| `wp_presentation.bind.clock` | 60 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation.clock_id.stable` | 64 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation.destroy.preserve_feedback` | 7 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation.feedback.create` | 41 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation.feedback.same_submission` | 5 | 0 | 0 · [generated/presentation/gap-feedback-progress.wlfz](generated/presentation/gap-feedback-progress.wlfz) |
| `wp_presentation_feedback.commit.associate` | 30 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation_feedback.discarded.unshown` | 19 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation_feedback.done.retire` | 26 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation_feedback.presented.negotiated_flags` | 8 | 0 | 0 · [generated/presentation/gap-commit-association.wlfz](generated/presentation/gap-commit-association.wlfz) |
| `wp_presentation_feedback.presented.refresh_with_rate_flag` | 8 | 0 | 0 · [generated/presentation/gap-commit-association.wlfz](generated/presentation/gap-commit-association.wlfz) |
| `wp_presentation_feedback.presented.submitted` | 8 | 0 | 0 · [generated/presentation/gap-commit-association.wlfz](generated/presentation/gap-commit-association.wlfz) |
| `wp_presentation_feedback.presented.timestamp` | 8 | 0 | 0 · [generated/presentation/gap-commit-association.wlfz](generated/presentation/gap-commit-association.wlfz) |
| `wp_presentation_feedback.surface_destroy.discard_pending` | 3 | 0 | 0 · [generated/presentation/feedback-incarnation-reuse.wlfz](generated/presentation/feedback-incarnation-reuse.wlfz) |
| `wp_presentation_feedback.sync_output.alias` | 5 | 0 | 0 · [generated/presentation/gap-commit-association.wlfz](generated/presentation/gap-commit-association.wlfz) |
| `wp_security_context_manager_v1.bind.manager` | 63 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_security_context_manager_v1.close_fd.stop_accepting` | 0 | 0 | 0 |
| `wp_security_context_manager_v1.create_listener.create` | 43 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_security_context_manager_v1.create_listener.invalid_listen_fd` | 4 | 0 | 0 · [programs-all/01133.wlfz](programs-all/01133.wlfz) |
| `wp_security_context_manager_v1.create_listener.nested` | 0 | 0 | 0 |
| `wp_security_context_manager_v1.creator_disconnect.keep_accepting` | 0 | 0 | 0 |
| `wp_security_context_manager_v1.destroy.keep_children` | 11 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_security_context_v1.commit.eventual_invalid_metadata` | 0 | 0 | 0 |
| `wp_security_context_v1.commit.register` | 37 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_security_context_v1.destroy.retire_proxy` | 16 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_security_context_v1.request.already_used` | 13 | 0 | 0 · [generated/security-context/control-first-instance-setter-after-commit.wlfz](generated/security-context/control-first-instance-setter-after-commit.wlfz) |
| `wp_security_context_v1.set_app_id.already_set` | 1 | 0 | 0 · [programs-all/00452.wlfz](programs-all/00452.wlfz) |
| `wp_security_context_v1.set_app_id.set` | 21 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_security_context_v1.set_instance_id.already_set` | 4 | 0 | 2 · [generated/security-context/wp_security_context_v1.set_instance_id.already_set.wlfz](generated/security-context/wp_security_context_v1.set_instance_id.already_set.wlfz) |
| `wp_security_context_v1.set_instance_id.set` | 25 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_security_context_v1.set_sandbox_engine.already_set` | 3 | 0 | 0 · [programs-all/00193.wlfz](programs-all/00193.wlfz) |
| `wp_security_context_v1.set_sandbox_engine.set` | 24 | 0 | 0 · [generated/security-context/control-deferred-validation-proxy-retirement.wlfz](generated/security-context/control-deferred-validation-proxy-retirement.wlfz) |
| `wp_single_pixel_buffer_manager_v1.bind.manager` | 88 | 0 | 0 · [generated/color-representation/control-live-child-after-manager.wlfz](generated/color-representation/control-live-child-after-manager.wlfz) |
| `wp_single_pixel_buffer_manager_v1.create_u32_rgba_buffer.create` | 74 | 0 | 0 · [generated/color-representation/control-live-child-after-manager.wlfz](generated/color-representation/control-live-child-after-manager.wlfz) |
| `wp_single_pixel_buffer_manager_v1.destroy.keep_buffers` | 17 | 0 | 0 · [generated/color-representation/control-live-child-after-manager.wlfz](generated/color-representation/control-live-child-after-manager.wlfz) |
| `wp_tearing_control_manager_v1.destroy.keep_children` | 4 | 0 | 0 · [generated/tearing-control/gap-presentation-policy.wlfz](generated/tearing-control/gap-presentation-policy.wlfz) |
| `wp_tearing_control_manager_v1.get_tearing_control.associate` | 25 | 0 | 0 · [generated/tearing-control/gap-presentation-policy.wlfz](generated/tearing-control/gap-presentation-policy.wlfz) |
| `wp_tearing_control_manager_v1.get_tearing_control.tearing_control_exists` | 2 | 0 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_tearing_control_v1.destroy.inert` | 1 | 0 | 0 · [generated/tearing-control/wp_tearing_control_v1.destroy.inert.wlfz](generated/tearing-control/wp_tearing_control_v1.destroy.inert.wlfz) |
| `wp_tearing_control_v1.destroy.reset_pending` | 9 | 0 | 0 · [generated/tearing-control/gap-presentation-policy.wlfz](generated/tearing-control/gap-presentation-policy.wlfz) |
| `wp_tearing_control_v1.set_presentation_hint.inert` | 0 | 0 | 0 |
| `wp_tearing_control_v1.set_presentation_hint.pending` | 16 | 0 | 0 · [generated/tearing-control/gap-presentation-policy.wlfz](generated/tearing-control/gap-presentation-policy.wlfz) |
| `wp_tearing_control_v1.set_presentation_hint.unknown_hint` | 0 | 0 | 0 |
| `wp_viewport.commit.apply` | 150 | 0 | 0 · [generated/export-dmabuf/gap-descriptor-index-layout.wlfz](generated/export-dmabuf/gap-descriptor-index-layout.wlfz) |
| `wp_viewport.commit.bad_size` | 1 | 2 | 0 · [targeted/surface-timing/viewport-fractional-source.wlfz](targeted/surface-timing/viewport-fractional-source.wlfz) |
| `wp_viewport.commit.out_of_buffer` | 4 | 0 | 0 · [programs-all/02791.wlfz](programs-all/02791.wlfz) |
| `wp_viewport.destroy.remove_on_commit` | 25 | 0 | 0 · [generated/export-dmabuf/gap-descriptor-index-layout.wlfz](generated/export-dmabuf/gap-descriptor-index-layout.wlfz) |
| `wp_viewport.set.no_surface` | 1 | 1 | 0 · [targeted/surface-timing/viewport-destroyed-surface.wlfz](targeted/surface-timing/viewport-destroyed-surface.wlfz) |
| `wp_viewport.set_destination.bad_value` | 2 | 1 | 0 · [programs-all/02240.wlfz](programs-all/02240.wlfz) |
| `wp_viewport.set_destination.pending` | 114 | 0 | 0 · [generated/export-dmabuf/gap-descriptor-index-layout.wlfz](generated/export-dmabuf/gap-descriptor-index-layout.wlfz) |
| `wp_viewport.set_destination.unset` | 51 | 0 | 0 · [generated/viewporter/fractional-edge-with-destination.wlfz](generated/viewporter/fractional-edge-with-destination.wlfz) |
| `wp_viewport.set_source.bad_value` | 11 | 0 | 0 · [programs-all/00598.wlfz](programs-all/00598.wlfz) |
| `wp_viewport.set_source.pending` | 63 | 0 | 0 · [generated/viewporter/control-attached-buffer-geometry.wlfz](generated/viewporter/control-attached-buffer-geometry.wlfz) |
| `wp_viewport.set_source.unset` | 37 | 0 | 0 · [generated/viewporter/fractional-edge-with-destination.wlfz](generated/viewporter/fractional-edge-with-destination.wlfz) |
| `wp_viewporter.destroy.retire` | 17 | 0 | 0 · [generated/export-dmabuf/gap-descriptor-index-layout.wlfz](generated/export-dmabuf/gap-descriptor-index-layout.wlfz) |
| `wp_viewporter.get_viewport.create` | 171 | 0 | 0 · [generated/export-dmabuf/gap-descriptor-index-layout.wlfz](generated/export-dmabuf/gap-descriptor-index-layout.wlfz) |
| `wp_viewporter.get_viewport.viewport_exists` | 5 | 0 | 0 · [programs-all/01331.wlfz](programs-all/01331.wlfz) |
| `xdg_activation_token_v1.commit.after_commit` | 19 | 0 | 0 · [generated/xdg-activation/xdg_activation_token_v1.commit.after_commit.wlfz](generated/xdg-activation/xdg_activation_token_v1.commit.after_commit.wlfz) |
| `xdg_activation_token_v1.commit.issue_request` | 37 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_token_v1.destroy.retire_resource` | 25 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_token_v1.done.issue` | 48 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_token_v1.error.already_used` | 24 | 0 | 0 · [generated/xdg-activation/xdg_activation_token_v1.commit.after_commit.wlfz](generated/xdg-activation/xdg_activation_token_v1.commit.after_commit.wlfz) |
| `xdg_activation_token_v1.set_app_id.after_commit` | 1 | 0 | 0 · [generated/xdg-activation/xdg_activation_token_v1.set_app_id.after_commit.wlfz](generated/xdg-activation/xdg_activation_token_v1.set_app_id.after_commit.wlfz) |
| `xdg_activation_token_v1.set_app_id.configure` | 38 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_token_v1.set_serial.after_commit` | 2 | 0 | 0 · [generated/xdg-activation/xdg_activation_token_v1.set_serial.after_commit.wlfz](generated/xdg-activation/xdg_activation_token_v1.set_serial.after_commit.wlfz) |
| `xdg_activation_token_v1.set_serial.configure` | 24 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_token_v1.set_surface.after_commit` | 2 | 0 | 0 · [generated/xdg-activation/xdg_activation_token_v1.set_surface.after_commit.wlfz](generated/xdg-activation/xdg_activation_token_v1.set_surface.after_commit.wlfz) |
| `xdg_activation_token_v1.set_surface.configure` | 33 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_v1.activate.compositor_choice` | 51 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_v1.destroy.retire_manager` | 23 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_activation_v1.get_activation_token.create` | 60 | 0 | 0 · [generated/xdg-activation/observed-serial-transfer.wlfz](generated/xdg-activation/observed-serial-transfer.wlfz) |
| `xdg_popup.grab.denied` | 3 | 0 | 0 · [generated/xdg-shell/gap-grab-again.wlfz](generated/xdg-shell/gap-grab-again.wlfz) |
| `xdg_popup.grab.parent_never_grabbed` | 0 | 0 | 0 |
| `xdg_positioner.set_anchor.undefined_value` | 0 | 0 | 0 |
| `xdg_positioner.set_anchor_rect.invalid_input` | 8 | 0 | 0 · [generated/xdg-shell/positioner-negative-anchor-height.wlfz](generated/xdg-shell/positioner-negative-anchor-height.wlfz) |
| `xdg_positioner.set_constraint_adjustment.undefined_bits` | 0 | 0 | 0 |
| `xdg_positioner.set_gravity.invalid_input` | 5 | 0 | 0 · [programs-all/00817.wlfz](programs-all/00817.wlfz) |
| `xdg_positioner.set_size.invalid_input` | 6 | 0 | 1 · [generated/xdg-shell/positioner-zero-height.wlfz](generated/xdg-shell/positioner-zero-height.wlfz) |
| `xdg_surface.ack_configure.consume_serials` | 1826 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `xdg_surface.ack_configure.invalid_serial` | 0 | 0 | 0 |
| `xdg_surface.attach.unconfigured_buffer` | 13 | 3 | 0 · [programs-all/00793.wlfz](programs-all/00793.wlfz) |
| `xdg_surface.commit.empty_window_geometry` | 0 | 1 | 0 |
| `xdg_surface.commit.initial_configure` | 2319 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `xdg_surface.destroy.defunct_role_object` | 0 | 0 | 4 |
| `xdg_surface.get_popup.already_constructed` | 0 | 2 | 0 |
| `xdg_surface.get_popup.assign_role` | 109 | 0 | 0 · [generated/layer-shell/zwlr_layer_surface_v1.get_popup.invalid_parent.wlfz](generated/layer-shell/zwlr_layer_surface_v1.get_popup.invalid_parent.wlfz) |
| `xdg_surface.get_popup.invalid_positioner` | 8 | 2 | 0 · [generated/xdg-shell/popup-incomplete-positioner.wlfz](generated/xdg-shell/popup-incomplete-positioner.wlfz) |
| `xdg_surface.get_popup.role` | 2 | 2 | 0 · [generated/xdg-shell/popup-incompatible-role.wlfz](generated/xdg-shell/popup-incompatible-role.wlfz) |
| `xdg_surface.get_toplevel.already_constructed` | 0 | 1 | 0 |
| `xdg_surface.get_toplevel.assign_role` | 2376 | 0 | 0 · [generated/alpha-modifier/control-opacity-on-xrgb.wlfz](generated/alpha-modifier/control-opacity-on-xrgb.wlfz) |
| `xdg_surface.get_toplevel.role` | 1 | 1 | 0 · [generated/xdg-shell/xdg_surface.get_toplevel.role.wlfz](generated/xdg-shell/xdg_surface.get_toplevel.role.wlfz) |
| `xdg_surface.set_window_geometry.invalid_size` | 11 | 0 | 1 · [generated/xdg-shell/xdg-invalid-geometry.wlfz](generated/xdg-shell/xdg-invalid-geometry.wlfz) |
| `xdg_surface.set_window_geometry.pending` | 7 | 0 | 0 · [programs-all/00000.wlfz](programs-all/00000.wlfz) |
| `xdg_toplevel.resize.invalid_resize_edge` | 0 | 0 | 0 |
| `xdg_toplevel.set_max_size.below_minimum` | 4 | 0 | 0 · [programs-all/03335.wlfz](programs-all/03335.wlfz) |
| `xdg_toplevel.set_max_size.negative` | 4 | 1 | 0 · [programs-all/01775.wlfz](programs-all/01775.wlfz) |
| `xdg_toplevel.set_max_size.pending` | 19 | 0 | 0 · [programs-all/00075.wlfz](programs-all/00075.wlfz) |
| `xdg_toplevel.set_min_size.above_maximum` | 1 | 0 | 0 · [targeted/xdg-size/minimum-conflict.wlfz](targeted/xdg-size/minimum-conflict.wlfz) |
| `xdg_toplevel.set_min_size.negative` | 1 | 0 | 0 · [targeted/xdg-size/negative-minimum.wlfz](targeted/xdg-size/negative-minimum.wlfz) |
| `xdg_toplevel.set_min_size.pending` | 22 | 0 | 0 · [programs-all/00172.wlfz](programs-all/00172.wlfz) |
| `xdg_toplevel.unmap.discard_limits` | 33 | 0 | 0 · [generated/idle-inhibit/control-unmap-xdg.wlfz](generated/idle-inhibit/control-unmap-xdg.wlfz) |
| `xdg_toplevel_tag_manager_v1.bind.manager` | 41 | 0 | 0 · [generated/toplevel-tag/gap-duplicate-tags.wlfz](generated/toplevel-tag/gap-duplicate-tags.wlfz) |
| `xdg_toplevel_tag_manager_v1.destroy.keep_metadata` | 6 | 0 | 0 · [generated/toplevel-tag/gap-duplicate-tags.wlfz](generated/toplevel-tag/gap-duplicate-tags.wlfz) |
| `xdg_toplevel_tag_manager_v1.set.invalid_toplevel` | 0 | 0 | 0 |
| `xdg_toplevel_tag_manager_v1.set_toplevel_description.set` | 5 | 0 | 0 · [generated/toplevel-tag/gap-empty-metadata.wlfz](generated/toplevel-tag/gap-empty-metadata.wlfz) |
| `xdg_toplevel_tag_manager_v1.set_toplevel_tag.set` | 18 | 0 | 0 · [generated/toplevel-tag/gap-duplicate-tags.wlfz](generated/toplevel-tag/gap-duplicate-tags.wlfz) |
| `xdg_wm_base.create_positioner.create` | 232 | 0 | 0 · [generated/layer-shell/zwlr_layer_surface_v1.get_popup.invalid_parent.wlfz](generated/layer-shell/zwlr_layer_surface_v1.get_popup.invalid_parent.wlfz) |
| `xdg_wm_base.destroy.defunct_surfaces` | 0 | 0 | 2 |
| `xdg_wm_base.get_xdg_surface.buffered_surface` | 19 | 4 | 0 · [programs-all/00416.wlfz](programs-all/00416.wlfz) |
| `xdg_wm_base.get_xdg_surface.role` | 38 | 0 | 0 · [programs-all/00141.wlfz](programs-all/00141.wlfz) |
| `zwlr_export_dmabuf_frame_v1.cancel.before_ready` | 22 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `zwlr_export_dmabuf_frame_v1.cancel.remember_permanent_failure` | 5 | 0 | 0 · [generated/export-dmabuf/gap-permanent-source-identity.wlfz](generated/export-dmabuf/gap-permanent-source-identity.wlfz) |
| `zwlr_export_dmabuf_frame_v1.destroy.retire_frame` | 23 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `zwlr_export_dmabuf_frame_v1.frame.describe` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.frame.object_count` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.object.transfer` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.ready.readable` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_frame_v1.ready.valid_timestamp` | 0 | 0 | 0 |
| `zwlr_export_dmabuf_manager_v1.bind.manager` | 51 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `zwlr_export_dmabuf_manager_v1.capture_output.create_frame` | 25 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `zwlr_export_dmabuf_manager_v1.destroy.preserve_frames` | 6 | 0 | 0 · [generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz](generated/export-dmabuf/control-cancel-after-manager-destroy.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.activate.policy` | 18 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.app_id.stage` | 47 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.close.policy` | 5 | 0 | 0 · [programs-all/01060.wlfz](programs-all/01060.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.closed.ignore_request` | 8 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.set_rectangle.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.set_rectangle.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.closed.make_inert` | 15 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.destroy.handle` | 3 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.done.publish` | 47 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.output_enter.add` | 22 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.output_leave.remove` | 1 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.parent.stage` | 27 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_fullscreen.policy` | 13 | 0 | 0 · [programs-all/01060.wlfz](programs-all/01060.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_maximized.policy` | 17 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_minimized.policy` | 7 | 0 | 0 · [programs-all/01642.wlfz](programs-all/01642.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_rectangle.remove` | 1 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.set_rectangle.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.set_rectangle.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_rectangle.replace` | 4 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.set_rectangle.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.set_rectangle.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.set_rectangle.unspecified_dimensions` | 0 | 0 | 0 |
| `zwlr_foreign_toplevel_handle_v1.state.stage` | 47 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.title.stage` | 47 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.unset_fullscreen.policy` | 12 | 0 | 0 · [programs-all/01060.wlfz](programs-all/01060.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.unset_maximized.policy` | 17 | 0 | 0 · [programs-all/00926.wlfz](programs-all/00926.wlfz) |
| `zwlr_foreign_toplevel_handle_v1.unset_minimized.policy` | 5 | 0 | 0 · [programs-all/01642.wlfz](programs-all/01642.wlfz) |
| `zwlr_foreign_toplevel_manager_v1.finished.end_notifications` | 24 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_manager_v1.stop.notifications` | 19 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_foreign_toplevel_manager_v1.stop.repeated` | 0 | 0 | 0 |
| `zwlr_foreign_toplevel_manager_v1.toplevel.introduce` | 47 | 0 | 0 · [generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz](generated/foreign-toplevel/zwlr_foreign_toplevel_handle_v1.output_leave.remove.wlfz) |
| `zwlr_gamma_control_manager_v1.destroy.preserve_controls` | 5 | 0 | 0 · [generated/gamma-control/control-manager-retirement-retains-ownership.wlfz](generated/gamma-control/control-manager-retirement-retains-ownership.wlfz) |
| `zwlr_gamma_control_manager_v1.get_gamma_control.acquire` | 34 | 0 | 0 · [generated/gamma-control/control-manager-retirement-retains-ownership.wlfz](generated/gamma-control/control-manager-retirement-retains-ownership.wlfz) |
| `zwlr_gamma_control_manager_v1.get_gamma_control.decline` | 13 | 0 | 0 · [generated/gamma-control/control-manager-retirement-retains-ownership.wlfz](generated/gamma-control/control-manager-retirement-retains-ownership.wlfz) |
| `zwlr_gamma_control_v1.destroy.inactive` | 3 | 0 | 0 · [generated/gamma-control/control-manager-retirement-retains-ownership.wlfz](generated/gamma-control/control-manager-retirement-retains-ownership.wlfz) |
| `zwlr_gamma_control_v1.destroy.restore` | 3 | 0 | 0 · [generated/gamma-control/control-manager-retirement-retains-ownership.wlfz](generated/gamma-control/control-manager-retirement-retains-ownership.wlfz) |
| `zwlr_gamma_control_v1.failed.release` | 31 | 0 | 0 · [generated/gamma-control/control-manager-retirement-retains-ownership.wlfz](generated/gamma-control/control-manager-retirement-retains-ownership.wlfz) |
| `zwlr_gamma_control_v1.gamma_size.advertise` | 38 | 0 | 0 · [generated/gamma-control/control-manager-retirement-retains-ownership.wlfz](generated/gamma-control/control-manager-retirement-retains-ownership.wlfz) |
| `zwlr_gamma_control_v1.set_gamma.failed` | 16 | 0 | 0 · [generated/gamma-control/control-ramp-sized-descriptor.wlfz](generated/gamma-control/control-ramp-sized-descriptor.wlfz) |
| `zwlr_gamma_control_v1.set_gamma.inactive` | 0 | 0 | 0 |
| `zwlr_gamma_control_v1.set_gamma.invalid_gamma` | 9 | 0 | 0 · [programs-all/01346.wlfz](programs-all/01346.wlfz) |
| `zwlr_gamma_control_v1.set_gamma.submit` | 19 | 0 | 0 · [generated/gamma-control/control-ramp-sized-descriptor.wlfz](generated/gamma-control/control-ramp-sized-descriptor.wlfz) |
| `zwlr_layer_shell_v1.destroy.release_manager` | 36 | 0 | 0 · [generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz](generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz) |
| `zwlr_layer_shell_v1.destroy.since` | 0 | 0 | 0 |
| `zwlr_layer_shell_v1.get_layer_surface.already_constructed` | 0 | 3 | 0 |
| `zwlr_layer_shell_v1.get_layer_surface.assign_role` | 216 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_layer_shell_v1.get_layer_surface.duplicate` | 0 | 5 | 0 |
| `zwlr_layer_shell_v1.get_layer_surface.invalid_layer` | 4 | 6 | 0 · [programs-all/01708.wlfz](programs-all/01708.wlfz) |
| `zwlr_layer_shell_v1.get_layer_surface.role` | 1 | 2 | 0 · [programs-all/00525.wlfz](programs-all/00525.wlfz) |
| `zwlr_layer_surface_v1.ack_configure.duplicate_serial` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.ack_configure.respond` | 154 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_layer_surface_v1.ack_configure.unknown_serial` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.attach.before_ack` | 0 | 1 | 0 |
| `zwlr_layer_surface_v1.attach.before_configure` | 0 | 3 | 0 |
| `zwlr_layer_surface_v1.closed.ignore_changes` | 8 | 0 | 0 · [programs-all/00514.wlfz](programs-all/00514.wlfz) |
| `zwlr_layer_surface_v1.closed.malformed_change` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.closed.unmap` | 26 | 0 | 0 · [generated/layer-shell/gap-closed-malformed-interactivity.wlfz](generated/layer-shell/gap-closed-malformed-interactivity.wlfz) |
| `zwlr_layer_surface_v1.commit.apply_settings` | 154 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_layer_surface_v1.commit.buffer_before_ack` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.commit.initial_configure` | 198 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_layer_surface_v1.commit.invalid_exclusive_edge` | 3 | 1 | 0 · [programs-all/01355.wlfz](programs-all/01355.wlfz) |
| `zwlr_layer_surface_v1.commit.invalid_size` | 9 | 1 | 0 · [programs-all/01361.wlfz](programs-all/01361.wlfz) |
| `zwlr_layer_surface_v1.commit.unmap` | 9 | 0 | 0 · [generated/idle-inhibit/zwp_idle_inhibitor_v1.effect.hidden_surface.wlfz](generated/idle-inhibit/zwp_idle_inhibitor_v1.effect.hidden_surface.wlfz) |
| `zwlr_layer_surface_v1.configure.remember_serial` | 201 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_layer_surface_v1.destroy.release_role_object` | 40 | 0 | 0 · [generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz](generated/cursor-shape/wp_cursor_shape_device_v1.set_shape.ignore_serial.wlfz) |
| `zwlr_layer_surface_v1.get_popup.assign_parent` | 4 | 0 | 0 · [generated/layer-shell/zwlr_layer_surface_v1.get_popup.invalid_parent.wlfz](generated/layer-shell/zwlr_layer_surface_v1.get_popup.invalid_parent.wlfz) |
| `zwlr_layer_surface_v1.get_popup.invalid_parent` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_anchor.invalid_anchor` | 3 | 0 | 0 · [programs-all/01374.wlfz](programs-all/01374.wlfz) |
| `zwlr_layer_surface_v1.set_anchor.invalid_while_closed` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_anchor.pending` | 150 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_layer_surface_v1.set_exclusive_edge.automatic` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_exclusive_edge.bitfield` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_exclusive_edge.pending` | 15 | 0 | 0 · [programs-all/00631.wlfz](programs-all/00631.wlfz) |
| `zwlr_layer_surface_v1.set_exclusive_edge.since` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_exclusive_zone.pending` | 102 | 0 | 0 · [programs-all/00001.wlfz](programs-all/00001.wlfz) |
| `zwlr_layer_surface_v1.set_keyboard_interactivity.invalid_mode` | 2 | 0 | 0 · [programs-all/01374.wlfz](programs-all/01374.wlfz) |
| `zwlr_layer_surface_v1.set_keyboard_interactivity.legacy_mode` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_keyboard_interactivity.pending` | 30 | 0 | 0 · [programs-all/00294.wlfz](programs-all/00294.wlfz) |
| `zwlr_layer_surface_v1.set_layer.invalid_layer` | 0 | 5 | 0 |
| `zwlr_layer_surface_v1.set_layer.pending` | 12 | 0 | 0 · [programs-all/00631.wlfz](programs-all/00631.wlfz) |
| `zwlr_layer_surface_v1.set_layer.since` | 0 | 0 | 0 |
| `zwlr_layer_surface_v1.set_margin.pending` | 15 | 0 | 0 · [programs-all/00861.wlfz](programs-all/00861.wlfz) |
| `zwlr_layer_surface_v1.set_size.pending` | 203 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_output_configuration_head_v1.set.already_set` | 0 | 4 | 0 |
| `zwlr_output_configuration_head_v1.set_adaptive_sync` | 4 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_configuration_head_v1.set_adaptive_sync.invalid_adaptive_sync_state` | 1 | 1 | 0 · [generated/output-management/zwlr_output_configuration_head_v1.set_adaptive_sync.invalid_adaptive_sync_state.wlfz](generated/output-management/zwlr_output_configuration_head_v1.set_adaptive_sync.invalid_adaptive_sync_state.wlfz) |
| `zwlr_output_configuration_head_v1.set_custom_mode` | 5 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_custom_mode.invalid_custom_mode` | 1 | 1 | 0 · [programs-all/02115.wlfz](programs-all/02115.wlfz) |
| `zwlr_output_configuration_head_v1.set_mode` | 4 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_mode.invalid_mode` | 0 | 0 | 0 |
| `zwlr_output_configuration_head_v1.set_position` | 8 | 0 | 0 · [programs-all/00582.wlfz](programs-all/00582.wlfz) |
| `zwlr_output_configuration_head_v1.set_scale` | 6 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_scale.invalid_scale` | 1 | 1 | 0 · [programs-all/03703.wlfz](programs-all/03703.wlfz) |
| `zwlr_output_configuration_head_v1.set_transform` | 5 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_head_v1.set_transform.invalid_transform` | 6 | 1 | 0 · [programs-all/01436.wlfz](programs-all/01436.wlfz) |
| `zwlr_output_configuration_v1.already_used` | 10 | 0 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_configuration_v1.apply` | 8 | 0 | 0 · [programs-all/00827.wlfz](programs-all/00827.wlfz) |
| `zwlr_output_configuration_v1.cancelled` | 14 | 0 | 0 · [generated/output-management/gap-stale-serial-with-omitted-head.wlfz](generated/output-management/gap-stale-serial-with-omitted-head.wlfz) |
| `zwlr_output_configuration_v1.configure_head.already_configured_head` | 1 | 0 | 0 · [programs-all/02107.wlfz](programs-all/02107.wlfz) |
| `zwlr_output_configuration_v1.destroy` | 34 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_configuration_v1.disable_head` | 8 | 0 | 0 · [generated/output-management/zwlr_output_configuration_v1.failed.wlfz](generated/output-management/zwlr_output_configuration_v1.failed.wlfz) |
| `zwlr_output_configuration_v1.enable_head` | 15 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_configuration_v1.failed` | 0 | 0 | 0 |
| `zwlr_output_configuration_v1.submit.cancelled` | 13 | 0 | 0 · [generated/output-management/gap-stale-serial-with-omitted-head.wlfz](generated/output-management/gap-stale-serial-with-omitted-head.wlfz) |
| `zwlr_output_configuration_v1.submit.unconfigured_head` | 11 | 0 | 0 · [programs-all/00460.wlfz](programs-all/00460.wlfz) |
| `zwlr_output_configuration_v1.succeeded` | 12 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_configuration_v1.test` | 8 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_head_v1.finished.inert` | 7 | 0 | 0 · [generated/output-management/gap-finished-head.wlfz](generated/output-management/gap-finished-head.wlfz) |
| `zwlr_output_head_v1.mode` | 145 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_head_v1.property.stage` | 145 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_head_v1.release` | 5 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_manager_v1.after_stop` | 0 | 3 | 0 |
| `zwlr_output_manager_v1.bind` | 137 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_manager_v1.create_configuration` | 75 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_manager_v1.done.publish` | 146 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_manager_v1.finished.retire` | 44 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_manager_v1.head` | 145 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_manager_v1.stop` | 42 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_mode_v1.finished.inert` | 7 | 0 | 0 · [generated/output-management/gap-finished-head.wlfz](generated/output-management/gap-finished-head.wlfz) |
| `zwlr_output_mode_v1.property.stage` | 145 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_mode_v1.release` | 5 | 0 | 0 · [generated/output-management/control-adaptive-sync-support.wlfz](generated/output-management/control-adaptive-sync-support.wlfz) |
| `zwlr_output_power_manager_v1.destroy.keeps_controls` | 6 | 0 | 0 · [generated/output-power/control-survives-manager.wlfz](generated/output-power/control-survives-manager.wlfz) |
| `zwlr_output_power_manager_v1.get_output_power.authorized` | 27 | 0 | 0 · [generated/output-power/control-survives-manager.wlfz](generated/output-power/control-survives-manager.wlfz) |
| `zwlr_output_power_manager_v1.get_output_power.unavailable` | 14 | 0 | 0 · [generated/output-power/gap-same-client-duplicate-control.wlfz](generated/output-power/gap-same-client-duplicate-control.wlfz) |
| `zwlr_output_power_v1.destroy.control` | 7 | 0 | 0 · [generated/output-power/control-survives-manager.wlfz](generated/output-power/control-survives-manager.wlfz) |
| `zwlr_output_power_v1.failed.invalidates` | 19 | 0 | 0 · [generated/output-power/gap-registry-removal-notice-order.wlfz](generated/output-power/gap-registry-removal-notice-order.wlfz) |
| `zwlr_output_power_v1.mode.initial` | 26 | 0 | 0 · [generated/output-power/control-survives-manager.wlfz](generated/output-power/control-survives-manager.wlfz) |
| `zwlr_output_power_v1.mode.update` | 9 | 0 | 0 · [generated/output-power/control-survives-manager.wlfz](generated/output-power/control-survives-manager.wlfz) |
| `zwlr_output_power_v1.set_mode.invalid_mode` | 2 | 0 | 0 · [programs-all/02376.wlfz](programs-all/02376.wlfz) |
| `zwlr_output_power_v1.set_mode.invalidated` | 18 | 0 | 0 · [generated/output-power/zwlr_output_power_v1.set_mode.output_disappeared.wlfz](generated/output-power/zwlr_output_power_v1.set_mode.output_disappeared.wlfz) |
| `zwlr_output_power_v1.set_mode.output_disappeared` | 1 | 0 | 0 · [generated/output-power/zwlr_output_power_v1.set_mode.output_disappeared.wlfz](generated/output-power/zwlr_output_power_v1.set_mode.output_disappeared.wlfz) |
| `zwlr_output_power_v1.set_mode.supported` | 17 | 0 | 0 · [programs-all/00742.wlfz](programs-all/00742.wlfz) |
| `zwlr_output_power_v1.set_mode.unsupported` | 14 | 0 | 0 · [programs-all/00757.wlfz](programs-all/00757.wlfz) |
| `zwlr_screencopy_frame_v1.buffer.shm_layout` | 98 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_frame_v1.buffer_done.complete_offers` | 70 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_frame_v1.copy.after_failure` | 0 | 0 | 0 |
| `zwlr_screencopy_frame_v1.copy.already_used` | 2 | 1 | 0 · [programs-all/01853.wlfz](programs-all/01853.wlfz) |
| `zwlr_screencopy_frame_v1.copy.before_offers_complete` | 0 | 0 | 0 |
| `zwlr_screencopy_frame_v1.copy.invalid_buffer` | 2 | 1 | 0 · [programs-all/00949.wlfz](programs-all/00949.wlfz) |
| `zwlr_screencopy_frame_v1.copy.submit` | 30 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_frame_v1.copy_with_damage.submit` | 41 | 0 | 0 · [generated/screencopy/gap-damage-flags-order.wlfz](generated/screencopy/gap-damage-flags-order.wlfz) |
| `zwlr_screencopy_frame_v1.damage.damage_copy` | 36 | 0 | 0 · [generated/screencopy/gap-damage-flags-order.wlfz](generated/screencopy/gap-damage-flags-order.wlfz) |
| `zwlr_screencopy_frame_v1.destroy.retire_frame` | 31 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_frame_v1.failed.terminate` | 57 | 0 | 0 · [generated/screencopy/clip-positive-region.wlfz](generated/screencopy/clip-positive-region.wlfz) |
| `zwlr_screencopy_frame_v1.flags.before_ready` | 48 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_frame_v1.linux_dmabuf.dmabuf_layout` | 0 | 0 | 0 |
| `zwlr_screencopy_frame_v1.ready.success` | 48 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_manager_v1.bind.manager` | 111 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_manager_v1.capture_output.create_frame` | 75 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_screencopy_manager_v1.capture_output_region.create_frame` | 48 | 0 | 0 · [generated/screencopy/clip-positive-region.wlfz](generated/screencopy/clip-positive-region.wlfz) |
| `zwlr_screencopy_manager_v1.destroy.preserve_frames` | 5 | 0 | 0 · [generated/screencopy/capture-after-manager-release.wlfz](generated/screencopy/capture-after-manager-release.wlfz) |
| `zwlr_virtual_pointer_manager_v1.bind.version` | 427 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `zwlr_virtual_pointer_manager_v1.create_virtual_pointer.suggest_seat` | 385 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.since_version_2` | 0 | 0 | 0 |
| `zwlr_virtual_pointer_manager_v1.create_virtual_pointer_with_output.suggest_mapping` | 21 | 0 | 0 · [generated/virtual-pointer/gap-requested-output-routing.wlfz](generated/virtual-pointer/gap-requested-output-routing.wlfz) |
| `zwlr_virtual_pointer_manager_v1.destroy.retire_manager` | 54 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `zwlr_virtual_pointer_v1.axis.invalid_enum` | 9 | 0 | 0 · [programs-all/00684.wlfz](programs-all/00684.wlfz) |
| `zwlr_virtual_pointer_v1.axis.scroll` | 3 | 0 | 0 · [programs-all/00684.wlfz](programs-all/00684.wlfz) |
| `zwlr_virtual_pointer_v1.axis_discrete.record` | 8 | 0 | 0 · [generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz](generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz) |
| `zwlr_virtual_pointer_v1.axis_source.invalid_enum` | 6 | 0 | 0 · [programs-all/01645.wlfz](programs-all/01645.wlfz) |
| `zwlr_virtual_pointer_v1.axis_source.record` | 9 | 0 | 0 · [generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz](generated/seat/wl_pointer.axis_discrete.one_per_axis.wlfz) |
| `zwlr_virtual_pointer_v1.axis_stop.record` | 9 | 0 | 0 · [programs-all/00092.wlfz](programs-all/00092.wlfz) |
| `zwlr_virtual_pointer_v1.button.press_or_release` | 105 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `zwlr_virtual_pointer_v1.destroy.retire_pointer` | 55 | 0 | 0 · [generated/cursor-shape/control-source-proxy-teardown.wlfz](generated/cursor-shape/control-source-proxy-teardown.wlfz) |
| `zwlr_virtual_pointer_v1.frame.close_group` | 204 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_virtual_pointer_v1.motion.relative` | 109 | 0 | 0 · [generated/data-device/ask-finish-preferred-action.wlfz](generated/data-device/ask-finish-preferred-action.wlfz) |
| `zwlr_virtual_pointer_v1.motion_absolute.in_range` | 198 | 0 | 0 · [generated/cursor-shape/gap-invalid-and-stale.wlfz](generated/cursor-shape/gap-invalid-and-stale.wlfz) |
| `zwlr_virtual_pointer_v1.motion_absolute.out_of_range` | 0 | 0 | 0 |
| `zwp_confined_pointer_v1.confined.activate` | 14 | 0 | 0 · [generated/pointer-constraints/control-oneshot-confine-refocus.wlfz](generated/pointer-constraints/control-oneshot-confine-refocus.wlfz) |
| `zwp_confined_pointer_v1.destroy.retire` | 7 | 0 | 0 · [generated/pointer-constraints/control-oneshot-confine-refocus.wlfz](generated/pointer-constraints/control-oneshot-confine-refocus.wlfz) |
| `zwp_confined_pointer_v1.set_region.queue` | 3 | 0 | 0 · [programs-all/01989.wlfz](programs-all/01989.wlfz) |
| `zwp_confined_pointer_v1.unconfined.deactivate` | 6 | 0 | 0 · [generated/pointer-constraints/control-oneshot-confine-refocus.wlfz](generated/pointer-constraints/control-oneshot-confine-refocus.wlfz) |
| `zwp_idle_inhibit_manager_v1.bind.manager` | 120 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `zwp_idle_inhibit_manager_v1.create_inhibitor.associate` | 81 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `zwp_idle_inhibit_manager_v1.destroy.retire_manager` | 40 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `zwp_idle_inhibitor_v1.destroy.remove_effect` | 53 | 0 | 0 · [generated/idle-inhibit/control-preexisting-idle-visible.wlfz](generated/idle-inhibit/control-preexisting-idle-visible.wlfz) |
| `zwp_idle_inhibitor_v1.effect.destroyed_surface` | 1 | 0 | 0 · [generated/idle-inhibit/zwp_idle_inhibitor_v1.effect.destroyed_surface.wlfz](generated/idle-inhibit/zwp_idle_inhibitor_v1.effect.destroyed_surface.wlfz) |
| `zwp_idle_inhibitor_v1.effect.hidden_surface` | 0 | 0 | 0 |
| `zwp_idle_inhibitor_v1.effect.honor_visible_surface` | 0 | 0 | 0 |
| `zwp_idle_inhibitor_v1.effect.preexisting_idle_cycle` | 0 | 0 | 0 |
| `zwp_input_method_keyboard_grab_v2.release.remove_grab` | 3 | 0 | 0 · [generated/text-input/keyboard-grab-release.wlfz](generated/text-input/keyboard-grab-release.wlfz) |
| `zwp_input_method_manager_v2.destroy.keep_children` | 5 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_input_method_manager_v2.get_input_method.associate` | 106 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_input_method_manager_v2.get_input_method.unavailable` | 9 | 0 | 0 · [programs-all/01015.wlfz](programs-all/01015.wlfz) |
| `zwp_input_method_v2.commit.apply_state` | 12 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_input_method_v2.commit.stale_serial` | 0 | 0 | 0 |
| `zwp_input_method_v2.commit_string.invalid_length` | 0 | 0 | 0 |
| `zwp_input_method_v2.commit_string.pending` | 8 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_input_method_v2.delete_surrounding_text.pending` | 4 | 0 | 0 · [programs-all/00625.wlfz](programs-all/00625.wlfz) |
| `zwp_input_method_v2.destroy.retire_children` | 7 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_input_method_v2.get_input_popup_surface.assign_role` | 54 | 0 | 0 · [generated/text-input/popup-child-first.wlfz](generated/text-input/popup-child-first.wlfz) |
| `zwp_input_method_v2.get_input_popup_surface.role` | 0 | 0 | 0 |
| `zwp_input_method_v2.grab_keyboard.construct` | 28 | 0 | 0 · [generated/text-input/keyboard-grab-release.wlfz](generated/text-input/keyboard-grab-release.wlfz) |
| `zwp_input_method_v2.grab_keyboard.existing_grab` | 0 | 0 | 0 |
| `zwp_input_method_v2.set_preedit_string.invalid_range` | 0 | 0 | 0 |
| `zwp_input_method_v2.set_preedit_string.pending` | 3 | 0 | 0 · [programs-all/00625.wlfz](programs-all/00625.wlfz) |
| `zwp_input_method_v2.unavailable.ignore_requests` | 4 | 0 | 0 · [programs-all/01278.wlfz](programs-all/01278.wlfz) |
| `zwp_input_popup_surface_v2.destroy.retire_role_object` | 4 | 0 | 0 · [generated/text-input/popup-child-first.wlfz](generated/text-input/popup-child-first.wlfz) |
| `zwp_keyboard_shortcuts_inhibit_manager_v1.destroy.retire_manager` | 43 | 0 | 0 · [generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz](generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz) |
| `zwp_keyboard_shortcuts_inhibit_manager_v1.inhibit_shortcuts.already_inhibited` | 11 | 0 | 0 · [programs-all/00035.wlfz](programs-all/00035.wlfz) |
| `zwp_keyboard_shortcuts_inhibit_manager_v1.inhibit_shortcuts.associate` | 105 | 0 | 0 · [generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz](generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz) |
| `zwp_keyboard_shortcuts_inhibitor_v1.active.grant` | 107 | 0 | 0 · [generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz](generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz) |
| `zwp_keyboard_shortcuts_inhibitor_v1.destroy.detach` | 51 | 0 | 0 · [generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz](generated/keyboard-shortcuts-inhibit/control-child-retirement-notice.wlfz) |
| `zwp_keyboard_shortcuts_inhibitor_v1.inactive.withdraw` | 15 | 0 | 0 · [generated/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices.wlfz](generated/keyboard-shortcuts-inhibit/control-focus-and-authorization-notices.wlfz) |
| `zwp_locked_pointer_v1.destroy.retire` | 24 | 0 | 0 · [generated/pointer-constraints/control-constraint-after-pointer-capability-loss.wlfz](generated/pointer-constraints/control-constraint-after-pointer-capability-loss.wlfz) |
| `zwp_locked_pointer_v1.locked.activate` | 12 | 0 | 0 · [generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz](generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz) |
| `zwp_locked_pointer_v1.locked.blocks_motion` | 0 | 0 | 0 |
| `zwp_locked_pointer_v1.set_cursor_position_hint.queue` | 12 | 0 | 0 · [generated/pointer-constraints/control-manager-destroy-keeps-child.wlfz](generated/pointer-constraints/control-manager-destroy-keeps-child.wlfz) |
| `zwp_locked_pointer_v1.set_region.queue` | 4 | 0 | 0 · [generated/pointer-constraints/control-region-snapshot-outlives-proxy.wlfz](generated/pointer-constraints/control-region-snapshot-outlives-proxy.wlfz) |
| `zwp_locked_pointer_v1.surface_destroy.retire_waiting` | 1 | 0 | 0 · [generated/pointer-constraints/zwp_locked_pointer_v1.surface_destroy.retire_waiting.wlfz](generated/pointer-constraints/zwp_locked_pointer_v1.surface_destroy.retire_waiting.wlfz) |
| `zwp_locked_pointer_v1.unlocked.deactivate` | 5 | 0 | 0 · [programs-all/00727.wlfz](programs-all/00727.wlfz) |
| `zwp_pointer_constraints_v1.confine_pointer.request` | 26 | 0 | 0 · [generated/pointer-constraints/control-oneshot-confine-refocus.wlfz](generated/pointer-constraints/control-oneshot-confine-refocus.wlfz) |
| `zwp_pointer_constraints_v1.create.already_constrained` | 3 | 0 | 0 · [programs-all/00509.wlfz](programs-all/00509.wlfz) |
| `zwp_pointer_constraints_v1.create.duplicate_after_unconfined` | 0 | 0 | 0 |
| `zwp_pointer_constraints_v1.create.unavailable_pointer_duplicate` | 0 | 0 | 0 |
| `zwp_pointer_constraints_v1.create.unknown_lifetime` | 0 | 0 | 0 |
| `zwp_pointer_constraints_v1.destroy.retire` | 24 | 0 | 0 · [generated/pointer-constraints/control-constraint-after-pointer-capability-loss.wlfz](generated/pointer-constraints/control-constraint-after-pointer-capability-loss.wlfz) |
| `zwp_pointer_constraints_v1.lock_pointer.request` | 40 | 0 | 0 · [generated/pointer-constraints/control-constraint-after-pointer-capability-loss.wlfz](generated/pointer-constraints/control-constraint-after-pointer-capability-loss.wlfz) |
| `zwp_pointer_constraints_v1.surface_commit.apply_pending` | 5 | 0 | 0 · [generated/pointer-constraints/control-manager-destroy-keeps-child.wlfz](generated/pointer-constraints/control-manager-destroy-keeps-child.wlfz) |
| `zwp_pointer_constraints_v1.update.ended_constraint` | 0 | 0 | 0 |
| `zwp_pointer_gesture_hold_v1.begin.start` | 5 | 0 | 0 · [generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz](generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz) |
| `zwp_pointer_gesture_hold_v1.destroy.retire` | 4 | 0 | 0 · [generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz](generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz) |
| `zwp_pointer_gesture_hold_v1.end.finish` | 4 | 0 | 0 · [generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz](generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz) |
| `zwp_pointer_gesture_pinch_v1.begin.start` | 7 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gesture_pinch_v1.destroy.retire` | 5 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gesture_pinch_v1.end.finish` | 6 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gesture_pinch_v1.update.active` | 7 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gesture_swipe_v1.begin.start` | 8 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gesture_swipe_v1.destroy.retire` | 7 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gesture_swipe_v1.end.finish` | 6 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gesture_swipe_v1.update.active` | 5 | 0 | 0 · [generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz](generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz) |
| `zwp_pointer_gestures_v1.bind.manager` | 63 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gestures_v1.get_hold_gesture.create` | 28 | 0 | 0 · [generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz](generated/pointer-gestures/gestures-swipe-pinch-hold.wlfz) |
| `zwp_pointer_gestures_v1.get_pinch_gesture.create` | 34 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gestures_v1.get_swipe_gesture.create` | 36 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_pointer_gestures_v1.release.retain_children` | 9 | 0 | 0 · [generated/pointer-gestures/control-new-kind-after-end.wlfz](generated/pointer-gestures/control-new-kind-after-end.wlfz) |
| `zwp_primary_selection_device_manager_v1.bind.manager` | 69 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_manager_v1.create_source.create` | 28 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_manager_v1.destroy.retire` | 7 | 0 | 0 · [generated/primary-selection/gap-transfer-serial.wlfz](generated/primary-selection/gap-transfer-serial.wlfz) |
| `zwp_primary_selection_device_manager_v1.get_device.create` | 33 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_v1.data_offer.announce` | 15 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_v1.destroy.retire` | 7 | 0 | 0 · [generated/primary-selection/gap-transfer-serial.wlfz](generated/primary-selection/gap-transfer-serial.wlfz) |
| `zwp_primary_selection_device_v1.selection.activate` | 15 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_v1.selection.focus_lost` | 3 | 0 | 0 · [generated/primary-selection/zwp_primary_selection_device_v1.selection.focus_lost.wlfz](generated/primary-selection/zwp_primary_selection_device_v1.selection.focus_lost.wlfz) |
| `zwp_primary_selection_device_v1.selection.null` | 15 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_v1.set_selection.clear` | 7 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_v1.set_selection.no_change` | 18 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_v1.set_selection.press_witness` | 9 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_device_v1.set_selection.replace` | 18 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_offer_v1.destroy.retire` | 6 | 0 | 0 · [generated/primary-selection/gap-transfer-serial.wlfz](generated/primary-selection/gap-transfer-serial.wlfz) |
| `zwp_primary_selection_offer_v1.offer.announce_mime` | 13 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_offer_v1.receive.inactive` | 0 | 0 | 0 |
| `zwp_primary_selection_offer_v1.receive.mime` | 4 | 0 | 0 · [generated/primary-selection/gap-transfer-serial.wlfz](generated/primary-selection/gap-transfer-serial.wlfz) |
| `zwp_primary_selection_offer_v1.receive.unadvertised` | 0 | 0 | 0 |
| `zwp_primary_selection_source_v1.cancelled.invalid` | 0 | 0 | 0 |
| `zwp_primary_selection_source_v1.cancelled.retire_contents` | 5 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_source_v1.destroy.retire` | 7 | 0 | 0 · [generated/primary-selection/gap-transfer-serial.wlfz](generated/primary-selection/gap-transfer-serial.wlfz) |
| `zwp_primary_selection_source_v1.offer.mime` | 21 | 0 | 0 · [generated/primary-selection/gap-cancelled-source.wlfz](generated/primary-selection/gap-cancelled-source.wlfz) |
| `zwp_primary_selection_source_v1.send.transfer` | 4 | 0 | 0 · [generated/primary-selection/gap-transfer-serial.wlfz](generated/primary-selection/gap-transfer-serial.wlfz) |
| `zwp_relative_pointer_manager_v1.bind.manager` | 47 | 0 | 0 · [generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz](generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz) |
| `zwp_relative_pointer_manager_v1.destroy.retire` | 6 | 0 | 0 · [generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz](generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz) |
| `zwp_relative_pointer_manager_v1.get_relative_pointer.create` | 5 | 0 | 0 · [generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz](generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz) |
| `zwp_relative_pointer_v1.destroy.retire` | 5 | 0 | 0 · [generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz](generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz) |
| `zwp_relative_pointer_v1.relative_motion.seat_focus` | 3 | 0 | 0 · [generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz](generated/pointer-constraints/zwp_locked_pointer_v1.locked.blocks_motion.wlfz) |
| `zwp_tablet_manager_v2.bind` | 245 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_manager_v2.destroy.retire` | 18 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_manager_v2.get_tablet_seat.create` | 213 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_pad_dial_v2.destroy.retire` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.event/delta.record_value` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.event/frame.close_frame` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.set_feedback.current` | 0 | 0 | 0 |
| `zwp_tablet_pad_dial_v2.set_feedback.stale` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.destroy.retire` | 2 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_group_v2.event/buttons.advertise_membership` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_group_v2.event/dial.initial_axis` | 0 | 0 | 0 |
| `zwp_tablet_pad_group_v2.event/done.complete` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_group_v2.event/mode_switch.activate` | 7 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_group_v2.event/modes.initial_count` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_group_v2.event/ring.initial_axis` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_group_v2.event/strip.initial_axis` | 109 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_ring_v2.destroy.retire` | 2 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_ring_v2.event/angle.record_value` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_ring_v2.event/source.close_frame` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_ring_v2.event/source.start_frame` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_ring_v2.event/stop.end_interaction` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_ring_v2.set_feedback.current` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_ring_v2.set_feedback.stale` | 2 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_strip_v2.destroy.retire` | 2 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_strip_v2.event/position.record_value` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_strip_v2.event/source.close_frame` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_strip_v2.event/source.start_frame` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_strip_v2.event/stop.end_interaction` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_strip_v2.set_feedback.current` | 1 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_strip_v2.set_feedback.stale` | 3 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_v2.description.complete` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_v2.destroy.retire` | 3 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_v2.event/button.state` | 3 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_v2.event/buttons.initial_count` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_v2.event/enter.focus` | 7 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_v2.event/group.initial_group` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_v2.event/leave.unfocus` | 3 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_pad_v2.event/path.initial_path` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_v2.event/removed.retire_device` | 11 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_pad_v2.set_feedback.optional_display` | 4 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_seat_v2.destroy.retire` | 22 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_seat_v2.event/pad_added.allocate` | 110 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_seat_v2.event/tablet_added.allocate` | 163 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_seat_v2.event/tool_added.allocate` | 67 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.description.frame` | 36 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.destroy.retire` | 5 | 0 | 0 · [generated/tablet-v2/pad-focus-axes-mode.wlfz](generated/tablet-v2/pad-focus-axes-mode.wlfz) |
| `zwp_tablet_tool_v2.event/button.record_state` | 1 | 0 | 0 · [generated/tablet-v2/tool-contact-axes.wlfz](generated/tablet-v2/tool-contact-axes.wlfz) |
| `zwp_tablet_tool_v2.event/capability.one_per_capability` | 67 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/capability.use_distance` | 1 | 0 | 0 · [generated/tablet-v2/tool-contact-axes.wlfz](generated/tablet-v2/tool-contact-axes.wlfz) |
| `zwp_tablet_tool_v2.event/capability.use_pressure` | 1 | 0 | 0 · [generated/tablet-v2/tool-contact-axes.wlfz](generated/tablet-v2/tool-contact-axes.wlfz) |
| `zwp_tablet_tool_v2.event/capability.use_rotation` | 1 | 0 | 0 · [generated/tablet-v2/tool-axes-airbrush-lens.wlfz](generated/tablet-v2/tool-axes-airbrush-lens.wlfz) |
| `zwp_tablet_tool_v2.event/capability.use_slider` | 1 | 0 | 0 · [generated/tablet-v2/tool-axes-airbrush-lens.wlfz](generated/tablet-v2/tool-axes-airbrush-lens.wlfz) |
| `zwp_tablet_tool_v2.event/capability.use_tilt` | 1 | 0 | 0 · [generated/tablet-v2/tool-contact-axes.wlfz](generated/tablet-v2/tool-contact-axes.wlfz) |
| `zwp_tablet_tool_v2.event/capability.use_wheel` | 1 | 0 | 0 · [generated/tablet-v2/tool-axes-airbrush-lens.wlfz](generated/tablet-v2/tool-axes-airbrush-lens.wlfz) |
| `zwp_tablet_tool_v2.event/done.complete` | 67 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/down.contact` | 16 | 0 | 0 · [generated/tablet-v2/tool-contact-axes.wlfz](generated/tablet-v2/tool-contact-axes.wlfz) |
| `zwp_tablet_tool_v2.event/hardware_id_wacom.hardware_id` | 67 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/hardware_serial.hardware_serial` | 51 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/motion.coordinates` | 36 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/proximity_in.focus` | 36 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/proximity_out.unfocus` | 30 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/removed.proximity_out_first` | 21 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/type.tool_type` | 67 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.event/up.end_contact` | 15 | 0 | 0 · [generated/tablet-v2/tool-contact-axes.wlfz](generated/tablet-v2/tool-contact-axes.wlfz) |
| `zwp_tablet_tool_v2.set_cursor.inactive` | 12 | 0 | 0 · [generated/tablet-v2/tool-cursor-hotspot.wlfz](generated/tablet-v2/tool-cursor-hotspot.wlfz) |
| `zwp_tablet_tool_v2.set_cursor.replace` | 22 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_tool_v2.set_cursor.role` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.set_cursor.serial_source` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.set_cursor.shared_cursor` | 0 | 0 | 0 |
| `zwp_tablet_tool_v2.wl_surface.attach.defer_hotspot` | 6 | 0 | 0 · [generated/tablet-v2/tool-cursor-hotspot.wlfz](generated/tablet-v2/tool-cursor-hotspot.wlfz) |
| `zwp_tablet_tool_v2.wl_surface.commit.apply_hotspot` | 6 | 0 | 0 · [generated/tablet-v2/tool-cursor-hotspot.wlfz](generated/tablet-v2/tool-cursor-hotspot.wlfz) |
| `zwp_tablet_v2.destroy.retire` | 9 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_tablet_v2.event/bustype.initial_description` | 0 | 0 | 0 |
| `zwp_tablet_v2.event/done.complete` | 163 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_v2.event/id.initial_description` | 163 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_v2.event/name.initial_description` | 163 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_v2.event/path.initial_description` | 163 | 0 | 0 · [generated/tablet-v2/gap-cursor-serial-role.wlfz](generated/tablet-v2/gap-cursor-serial-role.wlfz) |
| `zwp_tablet_v2.event/removed.retire_device` | 27 | 0 | 0 · [generated/tablet-v2/gap-pad-removal-dials.wlfz](generated/tablet-v2/gap-pad-removal-dials.wlfz) |
| `zwp_text_input_manager_v3.destroy.retire_manager` | 2 | 0 | 0 · [generated/text-input/focus-edit-disable.wlfz](generated/text-input/focus-edit-disable.wlfz) |
| `zwp_text_input_manager_v3.get_text_input.construct` | 130 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_text_input_v3.commit.apply_state` | 82 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_text_input_v3.destroy.clear_enabled` | 2 | 0 | 0 · [generated/text-input/focus-edit-disable.wlfz](generated/text-input/focus-edit-disable.wlfz) |
| `zwp_text_input_v3.disable.pending` | 3 | 0 | 0 · [generated/text-input/focus-edit-disable.wlfz](generated/text-input/focus-edit-disable.wlfz) |
| `zwp_text_input_v3.enable.already_enabled` | 2 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_text_input_v3.enable.pending` | 58 | 0 | 0 · [generated/text-input/competing-enable-separate-method.wlfz](generated/text-input/competing-enable-separate-method.wlfz) |
| `zwp_text_input_v3.hide_input_panel.hint` | 0 | 0 | 0 |
| `zwp_text_input_v3.leave.ignore_requests` | 30 | 0 | 0 · [programs-all/00116.wlfz](programs-all/00116.wlfz) |
| `zwp_text_input_v3.set_available_actions.invalid_action` | 0 | 0 | 0 |
| `zwp_text_input_v3.set_available_actions.pending` | 0 | 0 | 0 |
| `zwp_text_input_v3.set_content_type.pending` | 10 | 0 | 0 · [generated/text-input/focus-edit-disable.wlfz](generated/text-input/focus-edit-disable.wlfz) |
| `zwp_text_input_v3.set_cursor_rectangle.pending` | 48 | 0 | 0 · [generated/text-input/focus-edit-disable.wlfz](generated/text-input/focus-edit-disable.wlfz) |
| `zwp_text_input_v3.set_surrounding_text.invalid_range` | 0 | 0 | 0 |
| `zwp_text_input_v3.set_surrounding_text.pending` | 11 | 0 | 0 · [generated/text-input/focus-edit-disable.wlfz](generated/text-input/focus-edit-disable.wlfz) |
| `zwp_text_input_v3.set_text_change_cause.pending` | 8 | 0 | 0 · [programs-all/00515.wlfz](programs-all/00515.wlfz) |
| `zwp_text_input_v3.show_input_panel.hint` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_manager_v1.bind.manager` | 328 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.create` | 294 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `zwp_virtual_keyboard_manager_v1.create_virtual_keyboard.unauthorized` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_v1.destroy.retire` | 26 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `zwp_virtual_keyboard_v1.key.accept` | 105 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `zwp_virtual_keyboard_v1.key.no_keymap` | 2 | 1 | 0 · [programs-all/01387.wlfz](programs-all/01387.wlfz) |
| `zwp_virtual_keyboard_v1.key.unresolved_state` | 0 | 1 | 0 |
| `zwp_virtual_keyboard_v1.keymap.install` | 266 | 0 | 0 · [generated/data-device/clipboard-clear-version-two.wlfz](generated/data-device/clipboard-clear-version-two.wlfz) |
| `zwp_virtual_keyboard_v1.keymap.invalid_keymap_format` | 8 | 0 | 0 · [programs-all/00438.wlfz](programs-all/00438.wlfz) |
| `zwp_virtual_keyboard_v1.keymap.no_keymap_format` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_v1.keymap.unverified_file` | 0 | 0 | 0 |
| `zwp_virtual_keyboard_v1.modifiers.no_keymap` | 2 | 0 | 0 · [programs-all/00537.wlfz](programs-all/00537.wlfz) |
| `zwp_virtual_keyboard_v1.modifiers.update` | 25 | 0 | 0 · [generated/virtual-keyboard/seat-proxy-release-and-keymap-replacement.wlfz](generated/virtual-keyboard/seat-proxy-release-and-keymap-replacement.wlfz) |
| `zxdg_decoration_manager_v1.destroy.retire_manager` | 10 | 0 | 0 · [generated/decoration/control-xdg-buffered-v2.wlfz](generated/decoration/control-xdg-buffered-v2.wlfz) |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.already_constructed` | 0 | 0 | 0 |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.buffered_v1` | 0 | 1 | 0 |
| `zxdg_decoration_manager_v1.get_toplevel_decoration.create` | 165 | 0 | 0 · [generated/decoration/control-xdg-buffered-v2.wlfz](generated/decoration/control-xdg-buffered-v2.wlfz) |
| `zxdg_exported_v1.destroy.retire` | 9 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz](generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz) |
| `zxdg_exported_v1.handle.receive` | 44 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz](generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz) |
| `zxdg_exported_v2.destroy.retire` | 31 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_exported_v2.handle.receive` | 57 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_exporter_v1.destroy.retire` | 12 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz](generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz) |
| `zxdg_exporter_v1.export.create` | 44 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz](generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz) |
| `zxdg_exporter_v1.export.invalid_surface` | 0 | 0 | 0 |
| `zxdg_exporter_v1.export.retired_role` | 0 | 0 | 0 |
| `zxdg_exporter_v2.destroy.retire` | 3 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_exporter_v2.export_toplevel.create` | 57 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_exporter_v2.export_toplevel.invalid_surface` | 1 | 0 | 0 · [programs-all/01276.wlfz](programs-all/01276.wlfz) |
| `zxdg_exporter_v2.export_toplevel.retired_role` | 0 | 0 | 0 |
| `zxdg_imported_v1.destroy.retire` | 2 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz](generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz) |
| `zxdg_imported_v1.destroyed.invalidate` | 46 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz](generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz) |
| `zxdg_imported_v1.set_parent_of.assign` | 2 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz](generated/xdg-foreign/zxdg_imported_v1.set_parent_of.assign.wlfz) |
| `zxdg_imported_v1.set_parent_of.cycle` | 0 | 0 | 0 |
| `zxdg_imported_v1.set_parent_of.invalid_surface` | 0 | 0 | 0 |
| `zxdg_imported_v1.set_parent_of.retired_role` | 0 | 0 | 0 |
| `zxdg_imported_v1.set_parent_of.unavailable` | 0 | 0 | 0 |
| `zxdg_imported_v2.destroy.retire` | 3 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_imported_v2.destroyed.invalidate` | 44 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_imported_v2.set_parent_of.assign` | 11 | 0 | 0 · [generated/xdg-foreign/gap-v2-live-parent-chain.wlfz](generated/xdg-foreign/gap-v2-live-parent-chain.wlfz) |
| `zxdg_imported_v2.set_parent_of.cycle` | 0 | 0 | 0 |
| `zxdg_imported_v2.set_parent_of.invalid_surface` | 1 | 0 | 0 · [programs-all/01333.wlfz](programs-all/01333.wlfz) |
| `zxdg_imported_v2.set_parent_of.retired_role` | 0 | 0 | 0 |
| `zxdg_imported_v2.set_parent_of.unavailable` | 0 | 0 | 0 |
| `zxdg_importer_v1.destroy.retire` | 3 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz](generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz) |
| `zxdg_importer_v1.import.create` | 39 | 0 | 0 · [generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz](generated/xdg-foreign/zxdg_imported_v1.destroy.retire.wlfz) |
| `zxdg_importer_v2.destroy.retire` | 4 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_importer_v2.import_toplevel.create` | 37 | 0 | 0 · [generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz](generated/xdg-foreign/control-v2-repeat-export-and-import.wlfz) |
| `zxdg_output_manager_v1.bind.create` | 33 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_manager_v1.destroy.retire` | 7 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_manager_v1.get_xdg_output.create` | 16 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_v1.description.stage` | 12 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_v1.destroy.retire` | 15 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_v1.done.accept_deprecated` | 0 | 0 | 0 |
| `zxdg_output_v1.done.publish_legacy` | 9 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_v1.logical_position.stage` | 16 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_v1.logical_size.stage` | 16 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_v1.name.stage_once` | 12 | 0 | 0 · [generated/output/control-legacy-done.wlfz](generated/output/control-legacy-done.wlfz) |
| `zxdg_output_v1.wl_output_done.publish` | 5 | 0 | 0 · [generated/output/control-manager-destruction-keeps-child.wlfz](generated/output/control-manager-destruction-keeps-child.wlfz) |
| `zxdg_toplevel_decoration_v1.before_configure.unconfigured_buffer` | 0 | 0 | 0 |
| `zxdg_toplevel_decoration_v1.destroy.defer_client_mode` | 19 | 0 | 0 · [generated/decoration/control-xdg-buffered-v2.wlfz](generated/decoration/control-xdg-buffered-v2.wlfz) |
| `zxdg_toplevel_decoration_v1.parent_destroy.orphaned` | 7 | 0 | 0 · [programs-all/01264.wlfz](programs-all/01264.wlfz) |
| `zxdg_toplevel_decoration_v1.set_mode.invalid_mode` | 0 | 0 | 0 |
| `zxdg_toplevel_decoration_v1.set_mode.prefer_mode` | 155 | 0 | 0 · [generated/decoration/gap-xdg-kde-coexistence.wlfz](generated/decoration/gap-xdg-kde-coexistence.wlfz) |
| `zxdg_toplevel_decoration_v1.set_mode.repeated_mode` | 0 | 0 | 0 |
| `zxdg_toplevel_decoration_v1.unset_mode.clear_preference` | 7 | 0 | 0 · [generated/decoration/zxdg_toplevel_decoration_v1.unset_mode.clear_preference.wlfz](generated/decoration/zxdg_toplevel_decoration_v1.unset_mode.clear_preference.wlfz) |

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
| `ext_session_lock_surface_v1:1` | 4 | 0 · [programs-all/01482.wlfz](programs-all/01482.wlfz) |
| `ext_session_lock_surface_v1:2` | 5 | 0 · [programs-all/00655.wlfz](programs-all/00655.wlfz) |
| `ext_session_lock_surface_v1:3` | 2 | 0 · [programs-all/03854.wlfz](programs-all/03854.wlfz) |
| `ext_session_lock_v1:0` | 0 | 8 |
| `ext_session_lock_v1:1` | 0 | 0 |
| `ext_session_lock_v1:2` | 1 | 0 · [targeted/session-lock/subsurface-role-conflict.wlfz](targeted/session-lock/subsurface-role-conflict.wlfz) |
| `ext_session_lock_v1:3` | 4 | 0 · [programs-all/00528.wlfz](programs-all/00528.wlfz) |
| `ext_session_lock_v1:4` | 1 | 0 · [programs-all/03753.wlfz](programs-all/03753.wlfz) |
| `wl_data_device:0` | 0 | 0 |
| `wl_data_device:1` | 0 | 0 |
| `wl_data_offer:0` | 2 | 0 · [programs-all/02914.wlfz](programs-all/02914.wlfz) |
| `wl_data_offer:1` | 1 | 0 · [generated/data-device/wl_data_offer.set_actions.invalid_action_mask.wlfz](generated/data-device/wl_data_offer.set_actions.invalid_action_mask.wlfz) |
| `wl_data_offer:2` | 1 | 0 · [generated/data-device/wl_data_offer.set_actions.invalid_action.wlfz](generated/data-device/wl_data_offer.set_actions.invalid_action.wlfz) |
| `wl_data_offer:3` | 1 | 0 · [targeted/data-device/selection-set-actions.wlfz](targeted/data-device/selection-set-actions.wlfz) |
| `wl_data_source:0` | 5 | 0 · [programs-all/02449.wlfz](programs-all/02449.wlfz) |
| `wl_data_source:1` | 0 | 0 |
| `wl_display:0` | 4 | 0 · [programs-all/00896.wlfz](programs-all/00896.wlfz) |
| `wl_display:1` | 0 | 0 |
| `wl_display:2` | 0 | 0 |
| `wl_display:3` | 0 | 0 |
| `wl_fixes:0` | 0 | 0 |
| `wl_pointer:0` | 0 | 0 |
| `wl_seat:0` | 198 | 0 · [programs-all/00008.wlfz](programs-all/00008.wlfz) |
| `wl_shm:0` | 0 | 0 |
| `wl_shm:1` | 33 | 0 · [programs-all/00005.wlfz](programs-all/00005.wlfz) |
| `wl_shm:2` | 11 | 0 · [programs-all/00519.wlfz](programs-all/00519.wlfz) |
| `wl_shm_pool:0` | 0 | 0 |
| `wl_shm_pool:1` | 0 | 0 |
| `wl_subcompositor:0` | 6 | 0 · [generated/subsurface/wl_subcompositor.get_subsurface.live_role.wlfz](generated/subsurface/wl_subcompositor.get_subsurface.live_role.wlfz) |
| `wl_subcompositor:1` | 6 | 0 · [generated/subsurface/wl_subcompositor.get_subsurface.invalid_parent.wlfz](generated/subsurface/wl_subcompositor.get_subsurface.invalid_parent.wlfz) |
| `wl_subsurface:0` | 14 | 0 · [programs-all/00610.wlfz](programs-all/00610.wlfz) |
| `wl_surface:0` | 92 | 1 · [generated/core/scale-invalid.wlfz](generated/core/scale-invalid.wlfz) |
| `wl_surface:1` | 7 | 0 · [generated/core/transform-invalid.wlfz](generated/core/transform-invalid.wlfz) |
| `wl_surface:2` | 4 | 0 · [programs-all/00668.wlfz](programs-all/00668.wlfz) |
| `wl_surface:3` | 26 | 0 · [generated/core/attach-invalid-offset.wlfz](generated/core/attach-invalid-offset.wlfz) |
| `wl_surface:4` | 0 | 9 |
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
| `wp_security_context_v1:1` | 13 | 0 · [generated/security-context/control-first-instance-setter-after-commit.wlfz](generated/security-context/control-first-instance-setter-after-commit.wlfz) |
| `wp_security_context_v1:2` | 8 | 2 · [generated/security-context/wp_security_context_v1.set_instance_id.already_set.wlfz](generated/security-context/wp_security_context_v1.set_instance_id.already_set.wlfz) |
| `wp_security_context_v1:3` | 0 | 0 |
| `wp_tearing_control_manager_v1:0` | 2 | 0 · [programs-all/01232.wlfz](programs-all/01232.wlfz) |
| `wp_viewport:0` | 13 | 0 · [programs-all/00598.wlfz](programs-all/00598.wlfz) |
| `wp_viewport:1` | 1 | 0 · [targeted/surface-timing/viewport-fractional-source.wlfz](targeted/surface-timing/viewport-fractional-source.wlfz) |
| `wp_viewport:2` | 4 | 0 · [programs-all/02791.wlfz](programs-all/02791.wlfz) |
| `wp_viewport:3` | 1 | 0 · [targeted/surface-timing/viewport-destroyed-surface.wlfz](targeted/surface-timing/viewport-destroyed-surface.wlfz) |
| `wp_viewporter:0` | 5 | 0 · [programs-all/01331.wlfz](programs-all/01331.wlfz) |
| `xdg_activation_token_v1:0` | 24 | 0 · [generated/xdg-activation/xdg_activation_token_v1.commit.after_commit.wlfz](generated/xdg-activation/xdg_activation_token_v1.commit.after_commit.wlfz) |
| `xdg_popup:0` | 1 | 0 · [targeted/late-grab.wlfz](targeted/late-grab.wlfz) |
| `xdg_positioner:0` | 16 | 1 · [generated/xdg-shell/positioner-negative-anchor-height.wlfz](generated/xdg-shell/positioner-negative-anchor-height.wlfz) |
| `xdg_surface:1` | 22 | 0 · [generated/xdg-shell/xdg-not-constructed.wlfz](generated/xdg-shell/xdg-not-constructed.wlfz) |
| `xdg_surface:2` | 0 | 0 |
| `xdg_surface:3` | 13 | 6 · [programs-all/00793.wlfz](programs-all/00793.wlfz) |
| `xdg_surface:4` | 0 | 0 |
| `xdg_surface:5` | 11 | 1 · [generated/xdg-shell/xdg-invalid-geometry.wlfz](generated/xdg-shell/xdg-invalid-geometry.wlfz) |
| `xdg_surface:6` | 0 | 4 |
| `xdg_toplevel:0` | 0 | 0 |
| `xdg_toplevel:1` | 0 | 0 |
| `xdg_toplevel:2` | 9 | 0 · [programs-all/01775.wlfz](programs-all/01775.wlfz) |
| `xdg_wm_base:0` | 41 | 0 · [generated/xdg-shell/popup-incompatible-role.wlfz](generated/xdg-shell/popup-incompatible-role.wlfz) |
| `xdg_wm_base:1` | 0 | 2 |
| `xdg_wm_base:2` | 1 | 0 · [targeted/nested-order.wlfz](targeted/nested-order.wlfz) |
| `xdg_wm_base:3` | 0 | 0 |
| `xdg_wm_base:4` | 0 | 0 |
| `xdg_wm_base:5` | 8 | 0 · [generated/xdg-shell/popup-incomplete-positioner.wlfz](generated/xdg-shell/popup-incomplete-positioner.wlfz) |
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
| `zwlr_output_configuration_head_v1:6` | 1 | 0 · [generated/output-management/zwlr_output_configuration_head_v1.set_adaptive_sync.invalid_adaptive_sync_state.wlfz](generated/output-management/zwlr_output_configuration_head_v1.set_adaptive_sync.invalid_adaptive_sync_state.wlfz) |
| `zwlr_output_configuration_v1:1` | 1 | 0 · [programs-all/02107.wlfz](programs-all/02107.wlfz) |
| `zwlr_output_configuration_v1:2` | 11 | 0 · [programs-all/00460.wlfz](programs-all/00460.wlfz) |
| `zwlr_output_configuration_v1:3` | 10 | 0 · [programs-all/00101.wlfz](programs-all/00101.wlfz) |
| `zwlr_output_power_v1:1` | 2 | 0 · [programs-all/02376.wlfz](programs-all/02376.wlfz) |
| `zwlr_screencopy_frame_v1:0` | 2 | 0 · [programs-all/01853.wlfz](programs-all/01853.wlfz) |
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
| `attachPrecedence` | 3 | 0 |
| `baseOnlyDestroy` | 0 | 2 |
| `bufferedBase` | 4 | 0 |
| `constructorPrecedence` | 4 | 0 |
| `cyclicParent` | 0 | 3 |
| `degenerateAnchor` | 0 | 1 |
| `dismissedPopup` | 0 | 1 |
| `grabAgain` | 0 | 1 |
| `grabNotTop` | 0 | 1 |
| `invalidAnchorValue` | 0 | 3 |
| `invalidGrabSerial` | 0 | 1 |
| `missingParent` | 0 | 9 |
| `noParentGrab` | 0 | 0 |
| `nullParentGrab` | 0 | 3 |
| `parentEnds` | 0 | 1 |
| `popupReconfigure` | 0 | 1 |
| `repositionUnmapped` | 0 | 1 |
| `rolelessParent` | 0 | 5 |
| `secondBase` | 0 | 6 |
| `unknownConstraintBits` | 0 | 9 |
| `unmappedParent` | 0 | 1 |

## Other named request gaps

This catalog includes literal gap IDs and resolver labels. Some resolvers
accept only one fault. The protocol gap reports document further open
request and event interpretations.

| Gap | Programs with a matched error | Programs with a named stop |
| --- | ---: | ---: |
| `colorRepresentation.chromaOnRgb` | 0 | 2 |
| `colorRepresentation.commitOverlap` | 0 | 0 |
| `colorRepresentation.inertAndUnsupported` | 3 | 0 |
| `colorRepresentation.inertWithUnknownSupport` | 4 | 0 |
| `colorRepresentation.pixelFormatEvidence` | 0 | 0 |
| `colorRepresentation.pixelFormatRecipient` | 0 | 0 |
| `colorRepresentation.subsurfaceCommitState` | 0 | 1 |
| `colorRepresentation.unobservedCapabilities` | 0 | 0 |
| `colorRepresentation.unsupportedBindVersion` | 0 | 0 |
| `colorRepresentation.zeroBindVersion` | 0 | 1 |
| `contentType.unlistedType` | 0 | 1 |
| `contentType.unsupportedBindVersion` | 6 | 0 |
| `contentType.zeroBindVersion` | 0 | 0 |
| `core.eventWithoutLiveRecipient` | 0 | 0 |
| `core.incompatibleRole` | 0 | 0 |
| `core.requestConstraintOverlap` | 1 | 0 |
| `core.roleReserved` | 0 | 1 |
| `core.sharedRuleOwnershipOverlap` | 0 | 0 |
| `cursorShape.focusUnobserved` | 0 | 0 |
| `cursorShape.inactiveConstructorSource` | 0 | 1 |
| `cursorShape.invalidAndStale` | 0 | 1 |
| `cursorShape.invalidConstructorArguments` | 0 | 0 |
| `cursorShape.latestSerialUnobserved` | 0 | 0 |
| `cursorShape.sourceActivityUnknown` | 0 | 1 |
| `cursorShape.unsupportedBindVersion` | 0 | 1 |
| `dataControl.inactiveOffer` | 0 | 1 |
| `dataControl.offerAfterPrimary` | 0 | 2 |
| `dataControl.offerOnInvalidSource` | 0 | 0 |
| `dataControl.receiveClauseOverlap` | 0 | 0 |
| `dataControl.requestAfterFinished` | 0 | 1 |
| `dataControl.selectionClauseOverlap` | 0 | 0 |
| `dataControl.selectionSourceUnproven` | 0 | 0 |
| `dataControl.sourceClauseOverlap` | 0 | 0 |
| `dataControl.usedSourceBeforeEnum` | 2 | 0 |
| `dataDevice.afterFinish` | 0 | 0 |
| `dataDevice.askActionMismatch` | 0 | 0 |
| `dataDevice.cancelledSource` | 0 | 1 |
| `dataDevice.dragRoleAndGrab` | 0 | 1 |
| `dataDevice.expiredOffer` | 0 | 2 |
| `dataDevice.invalidGrab` | 0 | 0 |
| `dataDevice.offerPurpose` | 0 | 0 |
| `dataDevice.overlappingDrag` | 0 | 1 |
| `dataDevice.selectionWithActions` | 0 | 0 |
| `dataDevice.sourceActionsTiming` | 3 | 0 |
| `dataDevice.unobservedGrab` | 0 | 8 |
| `dataDevice.unofferedMime` | 0 | 1 |
| `dataDevice.usedSource` | 0 | 3 |
| `decoration.` | 0 | 0 |
| `decoration.bufferedV1ConstructorRecipient` | 1 | 0 |
| `decoration.duplicateKdeDecoration` | 0 | 5 |
| `decoration.invalidKdeMode` | 0 | 2 |
| `decoration.kdeDeadSurface` | 0 | 1 |
| `decoration.repeatXdgMode` | 0 | 6 |
| `fixes.ackBeforeObservedRemoval` | 0 | 0 |
| `fixes.unsupportedBindVersion` | 9 | 0 |
| `foreignToplevel.invalidRectangleDefinition` | 0 | 3 |
| `foreignToplevel.rectangleOverlap` | 0 | 0 |
| `foreignToplevel.stopRepeated` | 0 | 10 |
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
| `imageCopyCapture.frameAfterStop` | 0 | 1 |
| `imageCopyCapture.removedOutputTiming` | 0 | 4 |
| `imageCopyCapture.unknownPointer` | 0 | 0 |
| `imageCopyCapture.unknownToplevel` | 0 | 0 |
| `keyboardShortcutsInhibit.constructorOverlap` | 0 | 0 |
| `layerShell.` | 0 | 0 |
| `layerShell.attachPrecedence` | 2 | 0 |
| `layerShell.automaticExclusiveEdge` | 0 | 2 |
| `layerShell.bufferBeforeAck` | 0 | 2 |
| `layerShell.bufferBeforeConfigure` | 2 | 0 |
| `layerShell.commitPrecedence` | 1 | 0 |
| `layerShell.constructorPrecedence` | 8 | 0 |
| `layerShell.duplicateConfigureSerial` | 0 | 2 |
| `layerShell.duplicateLayerResource` | 0 | 16 |
| `layerShell.exclusiveEdgeBitfield` | 0 | 3 |
| `layerShell.invalidAnchorAfterClosed` | 0 | 1 |
| `layerShell.invalidPopupParent` | 0 | 1 |
| `layerShell.invalidSetLayer` | 5 | 0 |
| `layerShell.legacyKeyboardMode` | 0 | 2 |
| `layerShell.malformedChangeAfterClosed` | 0 | 6 |
| `layerShell.popupLinkUnavailable` | 0 | 0 |
| `layerShell.unknownConfigureSerial` | 0 | 4 |
| `multipleConstructorErrors` | 5 | 0 |
| `output.constructorAfterRemoval` | 0 | 1 |
| `output.unknownBindVersion` | 0 | 1 |
| `output.unknownManagerVersion` | 0 | 0 |
| `outputManagement.childAfterSubmit` | 0 | 1 |
| `outputManagement.finishedMode` | 0 | 1 |
| `outputManagement.headOutsideManager` | 0 | 2 |
| `outputManagement.releasedHeadPresence` | 0 | 1 |
| `outputManagement.requestAfterStop` | 3 | 0 |
| `outputManagement.setterErrorOrder` | 4 | 0 |
| `outputManagement.unobservedEpoch` | 0 | 2 |
| `outputPower.unspecifiedSetMode` | 0 | 0 |
| `pointerConstraints.duplicateAfterPersistentUnconfined` | 0 | 1 |
| `pointerConstraints.duplicateUnknownLifetime` | 0 | 1 |
| `pointerConstraints.duplicateWithoutPointerCapability` | 0 | 3 |
| `pointerConstraints.missingPointerSeat` | 0 | 0 |
| `pointerConstraints.missingRegionRevision` | 0 | 0 |
| `pointerConstraints.overlappingDuplicateGaps` | 0 | 1 |
| `pointerConstraints.unknownLifetime` | 0 | 1 |
| `pointerConstraints.updateAfterConstraintEnded` | 0 | 1 |
| `primarySelection.cancelledSource` | 0 | 2 |
| `primarySelection.inactiveAndUnadvertised` | 0 | 1 |
| `primarySelection.inactiveOffer` | 0 | 1 |
| `primarySelection.unadvertisedMime` | 0 | 1 |
| `primarySelection.unsupportedBindVersion` | 0 | 0 |
| `relativePointer.invalidConstructorArguments` | 0 | 0 |
| `relativePointer.unknownSeat` | 0 | 0 |
| `relativePointer.unsupportedBindVersion` | 0 | 0 |
| `screencopy.copyAfterUnusedFailure` | 0 | 1 |
| `screencopy.copyBeforeOffersComplete` | 0 | 3 |
| `screencopy.copyFaultPrecedence` | 1 | 0 |
| `screencopy.unavailableCopyChoice` | 0 | 0 |
| `seat.cursorRoleAndSerial` | 0 | 3 |
| `seat.ignoredConstructorAfterRemoval` | 0 | 4 |
| `securityContext.originEvidenceConflict` | 0 | 0 |
| `securityContext.unsupportedVersion` | 0 | 2 |
| `sessionLock.ackAfterDefunct` | 0 | 1 |
| `sessionLock.commitAfterDefunct` | 0 | 1 |
| `sessionLock.commitPrecedence` | 1 | 0 |
| `sessionLock.constructAfterDefunct` | 0 | 12 |
| `sessionLock.constructorPrecedence` | 0 | 0 |
| `sessionLock.retirementPrecedence` | 0 | 0 |
| `sessionLock.unknownDimensions` | 0 | 4 |
| `sessionLock.unobservedSerial` | 0 | 10 |
| `shm.bufferExtentUnresolved` | 39 | 0 |
| `shm.bufferFaultPrecedence` | 0 | 0 |
| `shm.destroyedPendingBuffer` | 0 | 0 |
| `shm.legacyPoolError` | 163 | 0 |
| `shm.nonGrowingResize` | 0 | 3 |
| `shm.overlappingRows` | 0 | 1 |
| `shm.poolFaultPrecedence` | 34 | 0 |
| `shm.resizeExtentUnknown` | 0 | 0 |
| `shm.resizeFaultPrecedence` | 0 | 0 |
| `singlePixelBuffer.unsupportedBindVersion` | 0 | 4 |
| `tearingControl.inertHint` | 0 | 0 |
| `tearingControl.inertUnknownHint` | 0 | 0 |
| `tearingControl.unknownHint` | 0 | 14 |
| `textInput.actionWhileUnfocused` | 0 | 0 |
| `textInput.duplicateKeyboardGrab` | 0 | 3 |
| `textInput.invalidText` | 0 | 9 |
| `textInput.staleMethodCommit` | 0 | 1 |
| `toplevelTag.setterClausePartition` | 0 | 0 |
| `toplevelTag.versionEvidence` | 0 | 3 |
| `transientSeat.authorizationOverlap` | 0 | 0 |
| `transientSeat.unknownManagerVersion` | 0 | 1 |
| `viewporter.bufferGeometry` | 0 | 1 |
| `viewporter.commitPrecedence` | 0 | 0 |
| `viewporter.commitUncertainPrecedence` | 2 | 0 |
| `viewporter.constructor` | 0 | 0 |
| `viewporter.destinationPrecedence` | 1 | 0 |
| `viewporter.sourcePrecedence` | 0 | 0 |
| `viewporter.subsurfaceApplication` | 0 | 2 |
| `virtualKeyboard.invalidConstructorArguments` | 0 | 0 |
| `virtualKeyboard.keyState` | 0 | 2 |
| `virtualKeyboard.keyStateAndMissingMap` | 1 | 0 |
| `virtualKeyboard.keymapContents` | 0 | 19 |
| `virtualKeyboard.noKeymapFormat` | 0 | 11 |
| `virtualKeyboard.unsupportedBindVersion` | 0 | 1 |
| `virtualPointer.absoluteOutOfRange` | 0 | 10 |
| `virtualPointer.axisClauseOverlap` | 0 | 0 |
| `virtualPointer.constructorErrorOverlap` | 0 | 0 |
| `virtualPointer.invalidButtonState` | 0 | 2 |
| `virtualPointer.invalidConstructorArguments` | 0 | 0 |
| `virtualPointer.opaqueBinding` | 0 | 0 |
| `virtualPointer.unknownManagerVersion` | 0 | 0 |
| `virtualPointer.unknownPointer` | 0 | 0 |
| `virtualPointer.unsupportedManagerVersion` | 10 | 0 |
| `wl_surface.attach.overlap` | 0 | 0 |
| `wl_surface.destroy.overlap` | 0 | 0 |
| `wl_surface.set_buffer_scale.overlap` | 0 | 0 |
| `wl_surface.set_buffer_transform.overlap` | 0 | 0 |
| `workspace.commandDestination` | 0 | 5 |
| `xdgActivation.repeatCommit` | 0 | 0 |
| `xdgActivation.set_app_idAfterCommit` | 0 | 0 |
| `xdgActivation.set_serialAfterCommit` | 0 | 0 |
| `xdgActivation.set_surfaceAfterCommit` | 0 | 0 |
| `xdgForeign.cyclicParent` | 0 | 2 |
| `xdgForeign.parentAfterInvalidation` | 0 | 2 |
| `xdgForeign.parentPrecedence` | 0 | 5 |
| `xdgForeign.retiredChildRole` | 0 | 2 |
| `xdgForeign.retiredExportRole` | 0 | 2 |
| `xdgForeign.v1ExportErrorUnspecified` | 0 | 2 |
| `xdgForeign.v1ExportSurfaceMeaning` | 0 | 1 |
| `xdgForeign.v1ParentErrorUnspecified` | 0 | 1 |
| `xdgSize.commitOverlap` | 1 | 0 |
| `xdgSize.edgeOverlap` | 0 | 0 |
| `xdgSize.invalidAtUnmap` | 0 | 0 |
| `xdgSize.oneNegativeMinimum` | 0 | 1 |
| `xdgSize.popupBounds` | 0 | 0 |
| `xdgSize.resizeInput` | 0 | 23 |
| `xdgSize.unknownBounds` | 1 | 8 |
