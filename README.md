# Ghost Tracks (iOS)

A hand-drawn loop becomes a road-snapped route rendered on MapKit.

**Reviewed 2026-11-27** · 2026-06-26 → 2026-06-27 · 2 commits

- **What it is** — SwiftUI/TCA thin client for a FastAPI route-fitting backend.
- **Focus** — Send a drawing, poll a generation job, render snapped candidates and export GPX.
- **Learning outcome** — Preview a candidate's real road geometry with the camera fitted to its bounds.
- **Innovation** — Wire DTOs are generated from the backend's OpenAPI document, so schema drift surfaces as a compile error rather than a runtime mismatch.
- **Build** — 1-day build, 2 commits

## Screenshots / evidence

No captured visual surface — no simulator screenshot is committed; verification remains a manual GPX check on device.

## Run

```sh
brew install xcodegen
xcodegen generate
open GhostTracks.xcodeproj
make generate-api
```

## Details

- `Near Me` requests a CoreLocation fix; denial renders inline instead of silently defaulting.
- `scripts/generate-api.sh` collapses FastAPI `anyOf: [T, null]` into optional `T` before codegen.
- Auth and cross-device sync are deliberately deferred.
