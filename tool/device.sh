#!/bin/sh
# Makes sure that there is a device to run on. Usage: tool/device.sh <avd>
#
# Uses a connected phone or a running emulator. Without them, starts the
# emulator in the background and waits until Android is ready. The emulator
# stays on after the app stops, so the next run is fast.
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
AVD=$1
LOG=$HERE/../build/emulator.log

adb() { "$HERE/chroot.sh" adb "$@"; }
connected() { adb devices | grep -q '[[:space:]]device$'; }
# Also while the start script still prepares the window.
running() { pgrep -f "(qemu-system.* -avd|emulator\.sh) $AVD( |\$)" >/dev/null; }

connected && exit 0

if ! running; then
  echo "No device. Starting the emulator (log: build/emulator.log)..."
  mkdir -p "$(dirname "$LOG")"
  # A new session: Ctrl+C in `flutter run` must not stop the emulator.
  setsid "$HERE/emulator.sh" "$AVD" >"$LOG" 2>&1 </dev/null &
  starter=$!
else
  starter=
fi

echo "Waiting for Android (1-2 minutes)..."
tries=0
until connected && [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do
  tries=$((tries + 1))
  if [ -n "$starter" ] && ! kill -0 "$starter" 2>/dev/null; then
    echo "The emulator stopped:" >&2
    tail -n 15 "$LOG" >&2
    exit 1
  fi
  [ $tries -lt 100 ] || { echo "The emulator did not start in time. See build/emulator.log" >&2; exit 1; }
  sleep 3
done
echo "Ready."
