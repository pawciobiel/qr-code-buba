#!/bin/sh
# Collects the files for Google Play in build/play. Google Play does not accept
# pictures with transparency (except the icon). Usage: go-task play
set -eu
cd "$(dirname "$0")/.."

VERSION=$(sed -n 's/^version: *\([0-9.]*\)+.*/\1/p' pubspec.yaml)
META=fastlane/metadata/android
OUT=build/play
AAB=$OUT/qr-code-buba-$VERSION.aab

mkdir -p "$OUT"
rm -rf "$OUT"/*.aab "$OUT"/*.png "$OUT"/screenshots-*
cp build/app/outputs/bundle/release/app-release.aab "$AAB"
tool/chroot.sh jarsigner -verify -verbose:summary -certs "$AAB" | grep -q 'CN=QR Code Buba' ||
  { echo "$AAB does not have the release key." >&2; exit 1; }

opaque() { ffmpeg -v error -y -i "$1" -pix_fmt rgb24 "$2"; }
cp "$META/en-US/images/icon.png" "$OUT/icon.png"
opaque "$META/en-US/images/featureGraphic.png" "$OUT/feature-graphic.png"
for language in en-US pl-PL; do
  mkdir -p "$OUT/screenshots-$language"
  for file in "$META/$language/images/phoneScreenshots"/*.png; do
    opaque "$file" "$OUT/screenshots-$language/$(basename "$file")"
  done
done
ls -lhR "$OUT"
