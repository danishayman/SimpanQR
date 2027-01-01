#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
base="$(mktemp -d)"
flutter create --no-pub --org my.simpan --project-name simpanqr --platforms=android,ios "$base/simpanqr"
for os in android ios; do
  mkdir -p "$os"
  rsync -a --ignore-existing "$base/simpanqr/$os/" "$os/"
done
# The first draws the sliding cards of the Android 16 widget. The second sells Premium.
gradle=android/app/build.gradle.kts
for library in androidx.compose.remote:remote-creation-core:1.0.0-alpha26 com.android.billingclient:billing:8.3.0; do
  grep -q "$library" "$gradle" || printf '\ndependencies {\n    implementation("%s")\n}\n' "$library" >> "$gradle"
done
flutter pub get
if [[ "$(uname)" == Darwin ]]; then
  ruby tool/ios.rb
fi
