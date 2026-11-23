#!/usr/bin/env bash
# Build Flutter web untuk Vercel. Output dengan sendirinya masuk ke build/web,
# sesuai "outputDirectory" di vercel.json.
set -euo pipefail

FLUTTER_HOME="${FLUTTER_HOME:-$HOME/flutter-sdk}"
export PATH="$FLUTTER_HOME/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true
export CI=true

flutter pub get

# --no-web-resources-cdn membundel CanvasKit secara lokal (tidak bergantung
# pada CDN gstatic saat runtime). --no-wasm-dry-run menekan warning build.
# --pwa-strategy=none mencegah service worker menyimpan file JS lama di browser,
# supaya setiap deploy langsung memakai kode terbaru tanpa perlu clear cache.
flutter build web --release --pwa-strategy=none --no-web-resources-cdn --no-wasm-dry-run

echo "Selesai. Output ada di build/web:"
du -sh build/web
