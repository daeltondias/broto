#!/usr/bin/env bash
# Usado pelo vercel.json: a imagem de build da Vercel não traz o Flutter.
set -euo pipefail

FLUTTER_VERSION="3.50.4" # manter igual ao .github/workflows/build.yml
FLUTTER_DIR="$PWD/.flutter-sdk"

case "${1:-}" in
  install)
    if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
      rm -rf "$FLUTTER_DIR"
      git clone --depth 1 --branch "$FLUTTER_VERSION" \
        https://github.com/flutter/flutter.git "$FLUTTER_DIR"
    fi
    git config --global --add safe.directory "$FLUTTER_DIR"
    "$FLUTTER_DIR/bin/flutter" config --no-analytics
    "$FLUTTER_DIR/bin/flutter" pub get
    ;;
  build)
    "$FLUTTER_DIR/bin/flutter" build web --release
    ;;
  *)
    echo "uso: $0 install|build" >&2
    exit 1
    ;;
esac
