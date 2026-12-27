#!/bin/sh
# Starts the Android emulator. Usage: tool/emulator.sh <avd> [options]
#
# The window of the emulator needs X11. If the desktop has no working Xwayland,
# this script starts one in its own window, and stops it at the end.
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
AVD=$1
shift

window=yes
for option in "$@"; do
  [ "$option" != -no-window ] || window=no
done

if [ $window = yes ] && ! { [ -n "${DISPLAY:-}" ] && timeout 5 xset q >/dev/null 2>&1; }; then
  log=$(mktemp)
  # A fixed number: -displayfd fails if /tmp/.X11-unix belongs to another user.
  DISPLAY=:${BUBA_DISPLAY:-77}
  export DISPLAY
  Xwayland "$DISPLAY" -geometry "${BUBA_WINDOW:-560x980}" -nolisten tcp 2>"$log" &
  server=$!
  trap 'kill $server 2>/dev/null || true; rm -f "$log"' EXIT
  trap 'exit 130' INT TERM
  tries=0
  until timeout 5 xset q >/dev/null 2>&1; do
    tries=$((tries + 1))
    [ $tries -lt 50 ] && kill -0 $server 2>/dev/null || { cat "$log" >&2; exit 1; }
    sleep 0.2
  done
fi

"$HERE/chroot.sh" emulator -avd "$AVD" -crash-report-mode never -no-metrics \
  -no-snapshot -no-boot-anim -no-audio \
  -gpu swiftshader_indirect -camera-back virtualscene "$@"
