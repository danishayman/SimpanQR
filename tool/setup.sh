#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
base="$(mktemp -d)"
flutter create --no-pub --org my.simpan --project-name simpanqr --platforms=android,ios "$base/simpanqr"
for os in android ios; do
  mkdir -p "$os"
  rsync -a --ignore-existing "$base/simpanqr/$os/" "$os/"
done
# Draws the sliding cards of the Android 16 widget.
gradle=android/app/build.gradle.kts
grep -q remote-creation-core "$gradle" || printf '\ndependencies {\n    implementation("androidx.compose.remote:remote-creation-core:1.0.0-alpha26")\n}\n' >> "$gradle"
flutter pub get
if [[ "$(uname)" == Darwin ]]; then
  ruby tool/ios.rb
fi
