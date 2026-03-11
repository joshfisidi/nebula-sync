#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

APP_NAME="Nebula Sync"
DIST_DIR="$ROOT_DIR/dist"
APP_PATH="$DIST_DIR/$APP_NAME.app"
DMG_PATH="$DIST_DIR/NebulaSync.dmg"

if [[ ! -d "$APP_PATH" ]]; then
  echo "App bundle missing at $APP_PATH"
  echo "Run ./Scripts/build_app.sh first"
  exit 1
fi

rm -f "$DMG_PATH"

hdiutil create \
  -volname "Nebula Sync" \
  -srcfolder "$APP_PATH" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "Created DMG: $DMG_PATH"
