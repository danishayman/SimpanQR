#!/usr/bin/env bash
# Signs a built APK or Play app bundle with the permanent release key.
# Usage: SIGNING_KEY=<base64 PKCS12> SIGNING_PASSWORD=... bash tool/sign.sh app.apk|app.aab
set -euo pipefail
app="$1"
# The public certificate. Changing it stops updates from installing.
cert=338107380a533c806080635bd8ca8155ba82100c87116400c0df21155472984a
: "${SIGNING_KEY:?is not set}" "${SIGNING_PASSWORD:?is not set}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
(umask 077; printf %s "$SIGNING_KEY" | base64 -d > "$work/key.p12")
unset SIGNING_KEY
export SIGNING_PASSWORD
if [[ "$app" == *.aab ]]; then
  # Bundles use jar signing. Drop the development signature first.
  cp "$app" "$work/signed.aab"
  zip -qd "$work/signed.aab" 'META-INF/*.SF' 'META-INF/*.RSA' 'META-INF/*.DSA' 'META-INF/*.EC' 'META-INF/MANIFEST.MF' || test $? = 12
  jarsigner -keystore "$work/key.p12" -storetype PKCS12 -storepass:env SIGNING_PASSWORD \
    -sigalg SHA256withRSA -digestalg SHA-256 "$work/signed.aab" simpanqr > /dev/null
  jarsigner -verify "$work/signed.aab" > "$work/verify.txt"
  grep -q 'jar verified' "$work/verify.txt"
  keytool -printcert -jarfile "$work/signed.aab" > "$work/certs.txt"
  test "$(grep -c 'SHA256:' "$work/certs.txt")" = 1
  grep 'SHA256:' "$work/certs.txt" | tr -d ': \t' | tr 'A-F' 'a-f' | grep -q "$cert"
  cp "$work/signed.aab" "$app"
else
  tools="$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
  signer() { java -jar "$tools/lib/apksigner.jar" "$@"; }
  signer sign --ks "$work/key.p12" --ks-type PKCS12 --ks-key-alias simpanqr \
    --ks-pass env:SIGNING_PASSWORD --out "$work/signed.apk" "$app"
  signer verify --print-certs "$work/signed.apk" > "$work/certs.txt"
  test "$(grep -c 'certificate SHA-256 digest' "$work/certs.txt")" = 1
  grep -q "certificate SHA-256 digest: $cert" "$work/certs.txt"
  cp "$work/signed.apk" "$app"
fi
echo "Signed with the release key: $cert"
