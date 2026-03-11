#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DMG_PATH="$ROOT_DIR/dist/NebulaSync.dmg"

: "${NEBULA_NOTARY_KEYCHAIN_PROFILE:?Set NEBULA_NOTARY_KEYCHAIN_PROFILE for notarytool}"

if [[ ! -f "$DMG_PATH" ]]; then
  echo "Missing DMG: $DMG_PATH"
  echo "Run ./Scripts/create_dmg.sh first"
  exit 1
fi

xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NEBULA_NOTARY_KEYCHAIN_PROFILE" --wait
xcrun stapler staple "$DMG_PATH"

echo "Notarized + stapled: $DMG_PATH"