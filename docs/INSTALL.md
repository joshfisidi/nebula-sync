# Nebula Sync Install (macOS, Gatekeeper-safe)

## Recommended end-user flow (no Terminal after download)

1. Download `NebulaSync.dmg` from release assets.
2. Open DMG and drag **Nebula Sync.app** into **Applications**.
3. Eject DMG.
4. Launch from **Applications** (not from DMG) to avoid App Translocation.
5. If macOS blocks first launch (unsigned build), right-click app in Applications → **Open** → **Open**.

## Why this avoids App Translocation

Launching from Applications after copy ensures stable bundle path and avoids random translocation mount paths.

## Unsigned build note

This environment may not have Apple signing/notarization credentials. Unsigned flow is still supported via right-click Open once.

## Developer packaging

```bash
./Scripts/build_app.sh
./Scripts/create_dmg.sh
```

Optional signing/notarization placeholders:

```bash
./Scripts/sign_app.sh
./Scripts/notarize_dmg.sh
```

If the cert/profile vars are missing, scripts exit with exact required env vars.
