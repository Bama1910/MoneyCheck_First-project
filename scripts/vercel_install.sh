#!/usr/bin/env bash
# Install Flutter SDK di build environment Vercel.
# Vercel tidak menyediakan Flutter secara default, jadi kita clone SDK
# versi tetap (sesuai Flutter yang dipakai proyek ini: 3.50.0).
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.0}"
FLUTTER_HOME="${FLUTTER_HOME:-$HOME/flutter-sdk}"

# Flutter menolak berjalan pada git directory yang dianggap "unsafe" di CI.
git config --global --add safe.directory '*'

if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  echo "Installing Flutter $FLUTTER_VERSION ..."
  git clone --depth 1 --branch "$FLUTTER_VERSION" \
    https://github.com/flutter/flutter.git "$FLUTTER_HOME"
else
  echo "Flutter SDK sudah ada di $FLUTTER_HOME, lewati install."
fi

export PATH="$FLUTTER_HOME/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true
export CI=true

flutter --version
flutter config --disable-analytics --enable-web
flutter precache --web
