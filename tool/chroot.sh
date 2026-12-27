#!/bin/sh
# Runs a command inside the Ubuntu (glibc) chroot, as the current user, in the
# project directory. Usage: tool/chroot.sh flutter test
#
# The Ubuntu base is shared with another project. The Flutter SDK is
# not: this project has its own copy, so an upgrade here cannot break that one.
set -eu

ROOT=${BUBA_CHROOT:-/opt/chroots/ubuntu_lts}
FLUTTER=${BUBA_FLUTTER:-/opt/flutter-3.50.4}
APP=$(cd "$(dirname "$0")/.." && pwd)
ANDROID=${BUBA_ANDROID:-$HOME/Android}
# The lint of the Android Gradle Plugin 9 needs Java 21.
JAVA=/usr/lib/jvm/java-21-openjdk-amd64

bind() {
  mountpoint -q "$ROOT$2" && return 0
  doas mkdir -p "$ROOT$2"
  doas mount --bind "$1" "$ROOT$2"
}

[ -d "$ROOT/usr" ] || { echo "No chroot at $ROOT" >&2; exit 1; }
[ -x "$FLUTTER/bin/flutter" ] || { echo "No Flutter SDK at $FLUTTER" >&2; exit 1; }

mountpoint -q "$ROOT/proc" || doas mount -t proc proc "$ROOT/proc"
mountpoint -q "$ROOT/sys" || doas mount -t sysfs sys "$ROOT/sys"
bind /dev /dev
bind /dev/pts /dev/pts
bind /dev/shm /dev/shm
bind /tmp /tmp
bind "$FLUTTER" "$FLUTTER"
bind "$HOME/.pub-cache" "$HOME/.pub-cache"
bind "$ANDROID" /opt/Android
bind "/run/user/$(id -u)" "/run/user/$(id -u)"
bind "$APP" "$APP"

# The chroot does not follow a change of the network, so its DNS becomes old.
RESOLV=$ROOT/run/systemd/resolve/stub-resolv.conf
cmp -s /etc/resolv.conf "$RESOLV" || doas cp /etc/resolv.conf "$RESOLV"

# The groups of the host give access to USB (plugdev) and KVM.
exec doas chroot "$ROOT" /usr/bin/setpriv \
  --reuid="$(id -u)" --regid="$(id -g)" --groups="$(id -G | tr ' ' ,)" \
  /usr/bin/env -i \
  HOME="$HOME" USER="$(id -un)" TERM="${TERM:-dumb}" LANG=C.UTF-8 \
  PATH="$FLUTTER/bin:$JAVA/bin:/opt/Android/Sdk/platform-tools:/opt/Android/Sdk/emulator:/opt/Android/Sdk/cmdline-tools/latest/bin:/usr/bin:/bin" \
  JAVA_HOME="$JAVA" ANDROID_HOME=/opt/Android/Sdk PUB_CACHE="$HOME/.pub-cache" \
  XDG_RUNTIME_DIR="/run/user/$(id -u)" WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-}" \
  DISPLAY="${DISPLAY:-}" \
  FLUTTER_SUPPRESS_ANALYTICS=true \
  /bin/bash -c 'cd "$0" && exec "$@"' "$APP" "$@"
