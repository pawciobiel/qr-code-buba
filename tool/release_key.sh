#!/bin/sh
# Makes the release signing key and android/key.properties. The password stays on
# this computer: neither file is in git. Usage: go-task release:key
set -eu
cd "$(dirname "$0")/.."

KEY=android/buba-release.jks
PROPERTIES=android/key.properties
for file in "$KEY" "$PROPERTIES"; do
  [ ! -e "$file" ] || { echo "$file exists. Nothing is changed." >&2; exit 1; }
done
[ -t 0 ] || { echo "Run this in a terminal: it asks for a password." >&2; exit 1; }

umask 077
PASSWORD_FILE=$(mktemp)
trap 'stty echo; rm -f "$PASSWORD_FILE"' EXIT
trap 'exit 1' INT TERM
stty -echo
printf 'New password (6 characters or more): '; IFS= read -r password; echo
printf 'The same password again: '; IFS= read -r again; echo
stty echo

[ "$password" = "$again" ] || { echo "The passwords are different." >&2; exit 1; }
[ "${#password}" -ge 6 ] || { echo "The password is too short." >&2; exit 1; }
# Other characters have a special meaning in a .properties file.
case $password in
  *[!A-Za-z0-9._@%+=,-]*)
    echo "Use only letters without accents, digits and . _ @ % + = , -" >&2; exit 1 ;;
esac

printf '%s\n' "$password" > "$PASSWORD_FILE"
tool/chroot.sh keytool -genkeypair -keystore "$KEY" -storetype PKCS12 \
  -alias buba -keyalg RSA -keysize 4096 -validity 10000 \
  -dname 'CN=QR Code Buba' -storepass:file "$PASSWORD_FILE"
cat > "$PROPERTIES" <<END
storeFile=buba-release.jks
storePassword=$password
keyAlias=buba
keyPassword=$password
END

echo "Done: $KEY and $PROPERTIES."
echo "Copy both to a safe place now. Without them, no update of the app is possible."
