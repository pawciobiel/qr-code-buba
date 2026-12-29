#!/bin/sh
# Builds the release APKs from the last commit, in the same directory as F-Droid:
# the C++ libraries contain the paths of their sources, and F-Droid must get the
# same files. Usage: go-task apk:publish
#
# BUBA_PATCH=<file> tests changes that are not in a commit yet.
set -eu
cd "$(dirname "$0")/.."

DIR=/tmp/qr-code-buba # The same as in the recipe of F-Droid.
OUT=build/app/outputs/flutter-apk

# Only a directory of this script can be deleted.
if [ -e "$DIR" ] && { [ -L "$DIR" ] || [ ! -O "$DIR" ] || [ ! -f "$DIR/.git/buba-build" ]; }; then
  echo "$DIR exists and is not from this script." >&2
  exit 1
fi
rm -rf "$DIR"
trap 'rm -rf "$DIR"' EXIT
trap 'exit 1' INT TERM
(umask 077 && mkdir "$DIR")
git clone --quiet --no-hardlinks . "$DIR"
touch "$DIR/.git/buba-build"
[ -z "${BUBA_PATCH:-}" ] || git -C "$DIR" apply "$BUBA_PATCH"
if [ -f android/key.properties ]; then
  cp -p android/key.properties android/*.jks "$DIR/android/"
fi

tool/chroot.sh env PUB_CACHE="$DIR/.pub-cache" sh -ec "
  cd $DIR
  flutter pub get --enforce-lockfile
  flutter build apk --release --split-per-abi $*"
mkdir -p "$OUT"
cp "$DIR/$OUT"/app-*-release.apk "$OUT/"
