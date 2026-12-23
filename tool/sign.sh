#!/usr/bin/env bash
# Signs a built APK with the permanent release key, so updates install in place.
# Usage: SIGNING_KEY=<base64 PKCS12> SIGNING_PASSWORD=... bash tool/sign.sh app.apk
set -euo pipefail
apk="$1"
# The public certificate. Changing it stops updates from installing.
cert=338107380a533c806080635bd8ca8155ba82100c87116400c0df21155472984a
: "${SIGNING_KEY:?is not set}" "${SIGNING_PASSWORD:?is not set}"
tools="$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
(umask 077; printf %s "$SIGNING_KEY" | base64 -d > "$work/key.p12")
unset SIGNING_KEY
export SIGNING_PASSWORD
signer() { java -jar "$tools/lib/apksigner.jar" "$@"; }
signer sign --ks "$work/key.p12" --ks-type PKCS12 --ks-key-alias simpanqr \
  --ks-pass env:SIGNING_PASSWORD --out "$work/signed.apk" "$apk"
signer verify --print-certs "$work/signed.apk" > "$work/certs.txt"
test "$(grep -c 'certificate SHA-256 digest' "$work/certs.txt")" = 1
grep -q "certificate SHA-256 digest: $cert" "$work/certs.txt"
cp "$work/signed.apk" "$apk"
echo "Signed with the release key: $cert"
