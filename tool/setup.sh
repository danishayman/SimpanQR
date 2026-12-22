#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
base="$(mktemp -d)"
flutter create --no-pub --org my.simpan --project-name simpanqr --platforms=android,ios "$base/simpanqr"
for os in android ios; do
  mkdir -p "$os"
  rsync -a --ignore-existing "$base/simpanqr/$os/" "$os/"
done
flutter pub get
if [[ "$(uname)" == Darwin ]]; then
  ruby tool/widget.rb
fi
