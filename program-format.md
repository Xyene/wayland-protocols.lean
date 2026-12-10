# Wayland test-client program format

## Semantics worth knowing

1. **rawreq new_ids are dense, not from 0x00f00000.** libwayland-server
   rejects any client id above the next free one (`wl_map_reserve_new`),
   so a 0x00f00000 id is always a protocol error. When the new object's
   interface is known (the typed `new_id` slot of that opcode, or an
   explicit `new:NAME:IFACE:VER`), the id comes from `wl_proxy_create()`.
   That takes the next dense id without sending anything, and it gives the
   object a real proxy, so its events are dispatched and recorded and
   `req` can use it. Only new_ids whose interface is unknown use
   0x00f00000+ (such objects are `skip:no_proxy` in `req`).
2. **Implicit syncs.** libwayland-server drops requests it has not read yet
   when a client hangs up. To keep results deterministic, `disconnect`
   and the end of every program do a bounded `wl_display.sync` on each
   live client. The bound is 2 s, or 250 ms for clients that are `tainted`
   by `raw`. Protocol errors caught by the final sync get
   `op_index == ops_total`.
3. **`h:closed` sends the fd slot with no fd attached.** The kernel rejects
   a closed fd number in SCM_RIGHTS with EBADF, so the server sees a
   message that is missing its fd. In `req` it is `skip:closed_fd`.
4. **Exit 5 means "compositor hang", not just "slow program".**
   - If a `roundtrip` gets no reply within 2 s, or within 300 ms on a
     client `tainted` by `raw`, the client opens a fresh connection and
     sends a sync with a 500 ms budget.
     - If the compositor answers, only this client's stream is stuck (for
       example after a truncated `raw`). The client is ended
       (`client_dead`, error "stuck") and the op is `skip:rt_timeout`.
     - Otherwise a tainted client waits out the rest of the 2 s.
   - When the 5 s program budget runs out, the client probes the same way
     with a 1 s budget.
     - If the compositor answers, the result has `"timeout": true` and
       `"compositor_responsive": true`, the exit code is 0, and later
       programs still run.
     - Only a probe that gets no reply gives exit 5, which also stops the
       run. A hang therefore exits at about 6 s.
     - A SIGALRM watchdog at 7 s is the backstop.
   - Statuses in `skipped` always carry the `skip:` prefix, including
     `skip:client_dead` and `skip:conn_dead`.
4b. **The binary has a DT_RPATH to the system library directory**, so it
   always uses the system libwayland-client and libxkbcommon, even when it
5. **`i:` and `u:` are interchangeable** for int/uint args in `req`. Both
   are 32-bit on the wire, so libwayland cannot fail on the mix. Every
   other type mismatch is `skip:argtype`.
6. **Parse errors don't stop a multi-program run.** A program that fails
   to parse gets a result line with `"parse_error": "line N: ..."`,
   `ops_executed` 0, and `ops_total` set to the number of ops parsed
   before the error. Later programs still run, and the exit code is 2 unless
   a 3, 4 or 5 happens. More than 4096 ops is a parse error.
7. **`--checkpoint` pauses each program before it hangs up.** After the
   final sync, with every window still mapped, the client writes
   `wlfz-checkpoint` and a newline to stdout and waits for any input on
   stdin (or EOF, at most 30 s; the wait isn't counted against the 5 s
   budget). The engine and `repro.py --state-checks` read the
   compositor's state there. A program that timed out or failed to
   connect gets no checkpoint.

Additions (all backwards compatible):

- **Implicit names.** Each client's display and registry are named
  `cN_display` (id 1) and `cN_registry`. Example:
  `req c0_registry.bind u:$ev:c0_registry.global.0 new:o:wl_output:4`.
- **Live registry.** global and global_remove events keep the registry
  list current, so `bind cN X IFACE@K` sees globals added later (for
  example after a `ctl` command that adds an output).
- **`$ev!:NAME.EVENT.IDX`** works like `$ev`, but each recorded event
  value can be used once. If the event hasn't arrived again since the
  last op that used it, or has never arrived, the op is `skip:stale` and
  is not sent. Use it for `ack_configure` so that duplicated ops do not
  ack the same serial twice.
- **`cN_IFACE_K` aliases** for server-created objects are always unique
  per client, unlike `IFACE_K`, whose first creator wins.
- **`u:$keymap_size`**: the size in bytes, including the trailing NUL, of
  the `h:keymap` keymap, the xkbcommon evdev/pc105/us keymap.
- **`h:listen_sock`**: a listening AF_UNIX socket on an autobound
  abstract address, for `wp_security_context_manager_v1.create_listener`.
- **`connect cN sec`**: connect to the last `h:listen_sock` instead of
  the compositor's socket, as a sandboxed client of a security context
  does (only after the context's `commit` does the compositor accept on
  it). `skip:sec_no_listener` if the program made none, `skip:sec_refused`
  if the connection fails; the globals come with a 300 ms sync.
- **`name NAME o:$ev:OBJ.EVENT.IDX`**: also name the object in that event
  arg NAME (e.g. the `wl_data_offer` of `wl_data_device.enter`, or the
  tool of `zwp_tablet_seat_v2.tool_added`), so later ops can use it
  without knowing its server-assigned alias. `skip:unresolved` if the
  event hasn't arrived or its object is gone.
- **`sendsize cN BYTES`** (0 to 1 MiB): from now on, the `send` events
  of client N's data sources (`wl_data_source`, primary selection, wlr and
  ext data control) get BYTES of text written into their fd, without
  blocking while the client syncs and dispatches, before it is closed (0,
  the default: closed at once, empty). The read end of every `h:pipe_w`
  (`receive`) is drained to EOF the same way. The result then has
  `data`: `{sent, received}` byte counts.
- **`h:pipe_w_slow`**: an `h:pipe_w` whose read end is not read until a
  **`drain`** op (no arguments), as a client that pastes only once it
  has painted: the writer (a source, or Xwayland for an X11 owner) finds
  the pipe full. `drain` reads every such pipe from then on.
- **`xfercheck`** (no arguments, anywhere in the program): check the
  program's data transfers. Each X11 selection owner's text (`x11 selown
  ... data=N`, N of 32 or more) starts with a 32-byte header naming the
  owner and N, so a reader knows what it should get. Before the client
  hangs up, readers and owners keep going for 300 ms (up to 1.5 s while
  an owner went away less than 1 s ago); after its connections are
  closed, it gives the compositor 1 s. The result gets `xfer`: `pipes`
  (receive pipes), `faults`, the counts `short`, `noeof`, `fd_held`
  (`fd_held_send` of them sources' send pipes), and `xwin` (the count
  of 10x10 X windows at 0,0, the size Xwayland bridges use for their
  transfer windows, at the first `x11 connect` and at the end; -1: not
  counted). The faults:
  - `short`: a reader got EOF before all of its owner's text, while
    that owner still owned the selection (as the X server says) and
    answered in full (no `stall=`/`exit=`, not gone, no window of its
    connection destroyed);
  - `noeof`: a reader had no EOF 1 s after its owner's connection
    closed while it owned the selection; a reader that got nothing
    counts only once every owner of the program is gone, and none lost
    the selection while the compositor still waited for its answer;
  - `fd_leak_recv`, `fd_leak_send`: once the program's connections
    were closed, the compositor (the peer of the Wayland socket) still
    had one of their receive pipes, or of their sources' send pipes,
    open (`/proc/PID/fd`);
  - `xwin_leak`: the X server then had more 10x10 transfer windows than
    at the start (not checked after `killserver` or `killwm`).
  A program that ran for more than 3.5 s, or timed out, is not checked
  (`skipped` in `xfer`), nor one with more pipes or owners (16 `selown`
  to windows) than the checks follow (`full`), nor, for `fd_leak_*` and
  `xwin_leak`, one where an owner lost the selection (gave it up,
  another client took it, or its window was destroyed while its client
  lived on) without finishing a request of the compositor's
  (`orphaned`): nothing in the X protocol ends such a request.
- **`wl_fixes`** (`protocols/fallback-wl-fixes.xml`, for system
  wayland.xml files older than 1.24): `destroy_registry` also destroys
  the client's proxy of that registry, so a later `bind` on it is
  `skip:dead`.
- **`o:$ev:NAME.EVENT.IDX`**: resolves an object or new_id event arg to the
  live object with that id.
- **`rawreq cN#ID OPCODE ...`**: targets a raw object id on client N.
- **`wait`** values above 100 are clamped to 100.
- **Extra result keys**, which can be ignored:
  - `parse_error`: string or null.
  - `client_dead`: `[{client, op_index, error}]` for libwayland or socket
    failures that are not a `wl_display.error`.
  - `ctl_failed`: op indices of `ctl` commands the compositor reported
    as failed.
  - `target`: the target the client was built for (see below).
  - `tainted`: clients that used `raw`.
  - `lock_leaks`: input events (`wl_keyboard.enter`, `wl_pointer.motion`,
    `wl_pointer.button`, ...) a connection got while another one's
    `ext_session_lock_v1` was locked, one entry per event name (for keys
    and buttons, presses only: a release can end a press made before).
    Counted from the `locked` event, and only on connections that
    finished a sync started after it, so that events sent before the
    lock don't count. A `ctl` command run while locked first syncs the
    other connections; an `unlock_and_destroy` first syncs them all, to
    read what they got. Counting stops at any `unlock_and_destroy`, at
    `finished`, at a `lock` request that may replace an abandoned lock
    (until its `locked`), and for good at the first `raw` or `rawreq`.
  - `enum_accepted`: `[{iface, request, arg, value, version, op_index}]`
    for requests sent on a non-inert object and untainted connection with
    an enum or bitfield argument invalid for the bound version (entries
    checked against `since`, unknown bits for bitfields) where the client
    survived the next roundtrip without being disconnected. Requests
    whose specification permits ignoring or clamping invalid values
    (or pre-enum legacy boolean versions such as
    `zwlr_layer_surface_v1.set_keyboard_interactivity` v1..v3) are
    allowlisted (`WLFZ_ENUM_NO_ALLOWLIST=1` disables the allowlist for
    sweeps).
  - `compositor_responsive`: null unless `timeout`; see deviation 4.
- **Index convention.** `op_index` and the indices in `skipped` and
  `degraded` are 0-based over op lines. Blank and comment lines are not
  counted.

## Exit codes / skip reasons

- **Exit codes**:
  - 0: ok (protocol errors are normal);
  - 2: parse error in some program;
  - 3: connect failed (the program stops and no further programs run);
  - 4: internal error (out of memory, result file);
  - 5: timeout (the same rule applies).
- **skip reasons**:
  - names and state: `unknown_name`, `no_client`, `already_connected`,
    `conn_dead` (a protocol error ended the connection, or it was
    disconnected), `client_dead` (libwayland or socket failure), `dead`,
    `dead_arg`, `no_proxy`, `cross_client`;
  - interfaces and globals: `unknown_iface`, `no_global`;
  - request validation: `no_request`, `since`, `argc`, `argtype`, `null`,
    `iface`, `raw_id`, `unresolved`, `stale`;
  - limits: `obj_limit`, `too_big`, `too_many_fds`, `shm_limit`;
  - fds: `closed_fd`, `fd_error`, `no_keymap`;
  - roundtrip: `rt_timeout`;
  - ctl: `ctl_denied` (policy), `ctl_timeout`, `ctl_error`, and reasons
    a target adds (`ctl_unsupported` for the none target);
  - x11: `x11_*`, see "X11 ops".

## Examples (examples/*.wlfz, all checked by test.sh)

A target's own examples (`targets/<name>/examples/`, with a `checks.py`)
run too.

| file | shows |
|---|---|
| xdg_toplevel_shm | correct toplevel, shm buffer, `$ev` configure ack, frame callback |
| rawreq_use_after_destroy | destroy, then `req` → `skip:dead`, then `rawreq` on the stale id → `wl_display.error` |
| raw_garbage | garbage header → invalid_object; truncated bytes + disconnect; a third client unaffected |
| bind_version_violation | `bind` clamps, `bind!` → wl_registry error |
| invalid_request | each typed skip reason + an `ack_configure` bad serial → protocol error |
| two_client_data_device | c0 data-control selection, c1 `wl_data_offer_0` from `$new`, pipe receive |
| all_kinds | every arg kind and fd kind, `$serial` `$ev` `$new` `$keymap_size`, 4 clients |
| rawreq_wrong_types | array-for-string, embedded NUL, bad opcode, version-gated request on the wire |

