#!/bin/sh
# Publishes the version from pubspec.yaml on GitHub, with signed APKs.
# Without "publish" it only does the checks. Usage: go-task release
set -eu
cd "$(dirname "$0")/.."
fail() { echo "$1" >&2; exit 1; }

VERSION=$(sed -n 's/^version: *\([0-9.]*\)+.*/\1/p' pubspec.yaml)
CODE=$(sed -n 's/^version: *[0-9.]*+\([0-9]*\).*/\1/p' pubspec.yaml)
TAG=v$VERSION
NOTES=fastlane/metadata/android/en-US/changelogs/$CODE.txt
APK=build/app/outputs/flutter-apk

[ -n "$VERSION" ] && [ -n "$CODE" ] || fail "No version in pubspec.yaml."
[ -f "$NOTES" ] || fail "No release notes: $NOTES"
[ -f android/key.properties ] || fail "No release key. Run: go-task release:key"
gh auth status >/dev/null 2>&1 || fail "Not logged in to GitHub. Run: gh auth login"
[ -z "$(git status --porcelain)" ] || fail "Some changes are not in a commit."
git fetch --quiet origin master
COMMIT=$(git rev-parse HEAD)
[ "$COMMIT" = "$(git rev-parse origin/master)" ] || fail "HEAD is not the same as origin/master."
[ -z "$(git ls-remote --tags origin "refs/tags/$TAG")" ] || fail "$TAG exists on GitHub."
[ "${1:-}" = publish ] || exit 0

OUT=build/release/$TAG
rm -rf "$OUT"
mkdir -p "$OUT"
for abi in arm64-v8a armeabi-v7a x86_64; do
  file=$OUT/qr-code-buba-$VERSION-$abi.apk
  cp "$APK/app-$abi-release.apk" "$file"
  signer=$(tool/chroot.sh sh -c \
    '"$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -n 1)/apksigner" verify --print-certs "$1"' \
    sh "$file") || fail "The signature of $file is not correct."
  case $signer in
    *"CN=QR Code Buba"*) ;;
    *) fail "$file does not have the release key." ;;
  esac
done
(cd "$OUT" && sha256sum ./*.apk > SHA256SUMS)

gh release create "$TAG" --repo pawciobiel/qr-code-buba --target "$COMMIT" \
  --title "QR Code Buba $VERSION" --notes-file "$NOTES" --latest \
  "$OUT"/*.apk "$OUT/SHA256SUMS"
