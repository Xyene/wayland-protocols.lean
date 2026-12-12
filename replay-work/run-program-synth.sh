#!/bin/bash
# run-program-synth.sh PROG.wlfz OUT_DIR — same as the workspace's tools/run-program.sh, but it
# records against builds/master-synth (the same sway and wlroots commits with
# tools/synth-input.patch, so `ctl "synth ..."` creates input devices). SYNTH_BUILD names another
# build directory relative to the workspace root; WORKSPACE_ROOT overrides the root, which is
# otherwise three directories above this script.
set -eu
root=${WORKSPACE_ROOT:-$(cd "$(dirname "$0")/../../.." && pwd)}
build=${SYNTH_BUILD:-builds/master-synth}
exec bash <(sed "s#builds/master-plain#$build#g" "$root/tools/run-program.sh") "$@"
