# Nebula Sync Queue - Progress

## 2026-03-11

- Created new repository folder: `nebula-sync`.
- Built first working menu bar app foundation (status + menu actions).
- Added local localhost bridge API with bearer token auth.
- Added deterministic tree snapshot indexer + excludes.
- Added README with browser/web interoperability notes.
- Added packaging scripts for `.app` bundle and `.dmg` artifact.
- Added bridge handshake endpoint (`/bridge/handshake`) + CORS headers for browser integration.
- Added source listing endpoint (`/source/list`) for folder picker UX.
- Added Gatekeeper-safe install guide (`docs/INSTALL.md`).
- Added signing/notarization placeholder scripts (`Scripts/sign_app.sh`, `Scripts/notarize_dmg.sh`).
- Initialized git and created initial commit.

## Known Constraints

- GitHub remote creation/release not performed (credentials/repo target not supplied).
- Launch-at-login currently placeholder toggle only.
