# Nebula Sync

First working macOS menu bar prototype for **Nebula Sync**.

## What it does

- Menu bar app (accessory app, no dock icon)
- Menu items:
  - **Select Folder…**
  - **Start / Stop**
  - **Launch at Login (placeholder toggle)**
  - **Quit**
- Status text in menu bar: `Nebula: Idle` or `Nebula: Running`
- Local bridge HTTP API on `127.0.0.1:8787` with simple bearer token auth
- Deterministic folder indexing tree snapshot with required excludes

## Local bridge API

Auth header required on all endpoints:

```http
Authorization: Bearer <token>
```

Default token: `nebula-dev-token` (override with env `NEBULA_SYNC_TOKEN`).

### Endpoints

- `GET /bridge/handshake` (no auth; returns token + endpoint map for one-click web connect)
- `GET /health`
- `GET /source/current`
- `GET /source/list?root=/absolute/path`
- `POST /source/select` with JSON body: `{ "path": "/absolute/path" }`
- `GET /graph/snapshot`

### Quick curl test

```bash
TOKEN="nebula-dev-token"
BASE="http://127.0.0.1:8787"

curl -s -H "Authorization: Bearer $TOKEN" "$BASE/health"
curl -s -H "Authorization: Bearer $TOKEN" "$BASE/source/current"
curl -s -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"path":"/Users/josh/.openclaw/workspace"}' "$BASE/source/select"
curl -s -H "Authorization: Bearer $TOKEN" "$BASE/graph/snapshot"
```

## Deterministic indexing + excludes

Excluded folders:

- `node_modules`
- `.pnpm-store`
- `.next`
- `dist`
- `build`
- `.cache`
- `.turbo`
- `.parcel-cache`
- `coverage`
- `.git`

Traversal behavior:

- hidden files skipped
- siblings sorted by `localizedStandardCompare`
- output path is root-relative (`.` for root)

## Browser / web app interoperability notes

Because the bridge is local HTTP + JSON, browser apps can integrate via `fetch` (typically from a companion extension/native host or trusted local page context):

```js
const token = "nebula-dev-token";
const base = "http://127.0.0.1:8787";

const health = await fetch(`${base}/health`, {
  headers: { Authorization: `Bearer ${token}` }
}).then(r => r.json());
```

Notes:

- This prototype does **not** yet add CORS headers. For direct browser-page usage, add CORS middleware in `HTTPServer.swift`.
- Keep token in local secure storage for production.
- For production bridge hardening, add token rotation and stricter request validation.

## Build + run

```bash
swift build
swift run NebulaSync
```

## Install notes (Gatekeeper + app translocation-safe)

See `docs/INSTALL.md` for end-user install steps.

## Build artifact / DMG

Scripts:

- `Scripts/build_app.sh` → builds release binary and wraps into `dist/Nebula Sync.app`
- `Scripts/create_dmg.sh` → creates `dist/NebulaSync.dmg`

Run:

```bash
./Scripts/build_app.sh
./Scripts/create_dmg.sh
```

## Queue docs

See `docs/queue/` for task queue and progress log.

## GitHub release (v0.1.0)

```bash
git tag v0.1.0
git push origin main --tags
gh release create v0.1.0 dist/NebulaSync.dmg \
  --title "Nebula Sync v0.1.0" \
  --notes "Initial Nebula Sync menu-bar bridge release."
```

## Current blockers

- Launch-at-login is currently placeholder UI toggle only (no SMAppService wiring yet).
