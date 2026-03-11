#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_PATH="$ROOT_DIR/dist/Nebula Sync.app"

: "${NEBULA_CODESIGN_IDENTITY:?Set NEBULA_CODESIGN_IDENTITY (Developer ID Application: ...)}"

if [[ ! -d "$APP_PATH" ]]; then
  echo "Missing app bundle: $APP_PATH"
  echo "Run ./Scripts/build_app.sh first"
  exit 1
fi

codesign --force --timestamp --options runtime --sign "$NEBULA_CODESIGN_IDENTITY" "$APP_PATH"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"
spctl --assess --type execute --verbose=4 "$APP_PATH" || true

echo "Signed app: $APP_PATH"