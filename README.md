# swift-ghost-tracks

iOS client for **Ghost Tracks** — draw a shape, get a runnable route that traces it on real streets.

This is a **thin client**. The route-fitting engine (the IP) lives server-side in the
FastAPI backend; this app only sends drawings and renders the road-snapped candidates it
gets back. Architecture and the API contract are specified in
`nuxt-ghost-tracks/openspec/changes/bootstrap-ghost-tracks-mvp/`.

## Stack
- Swift / SwiftUI, iOS 17+
- The Composable Architecture (TCA)
- MapKit for route preview
- Project generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Architecture
```
AppFeature ── composes ──▶ DrawingFeature        (canvas → strokes)
     │
     ├── submit / poll generation job ──▶ GhostTracksAPIClient (TCA dependency)
     │                                         │
     └── presents ──▶ ResultsFeature ──────────┘  (candidate list + MapKit preview, GPX export)
```

## Getting started
```bash
brew install xcodegen          # if not installed
xcodegen generate              # produces GhostTracks.xcodeproj
open GhostTracks.xcodeproj     # build & run on an iOS 17 simulator
```

## Backend contract (generated)
The wire DTOs are **generated from the backend's published OpenAPI document**, not
hand-written. `GhostTracks/openapi.json` is the contract (copied verbatim from the
backend's `backend/openapi.json`); [apple/swift-openapi-generator](https://github.com/apple/swift-openapi-generator)
turns it into `GhostTracks/Generated/{Types,Client}.swift` — the single source of truth
for the wire format. `GhostTracks/Models/Contracts.swift` now holds only the SwiftUI/TCA
domain model plus **thin adapters** that convert to/from the generated types at the API
boundary, so any schema drift surfaces as a compile error.

`GhostTracksAPIClient.liveValue` drives the generated `Client` over a URLSession transport
(`http://localhost:8000`); previews/tests use `GhostTracksAPIClient.mock`.

Regenerate after the contract changes:
```bash
make generate-api   # preprocesses openapi.json, then runs swift-openapi-generator
```
The generation pipeline (`scripts/generate-api.sh` + `openapi-generator-config.yaml`)
collapses FastAPI's `anyOf: [T, null]` nullable pattern into optional `T` before codegen,
which swift-openapi-generator (≤1.12) would otherwise drop. The generator runs offline, so
only `swift-openapi-runtime` and `swift-openapi-urlsession` are build-time dependencies.

## Status
The thin client is feature-complete against the FastAPI contract:
- **Near Me** mode requests a real device fix via `LocationClient` (a CoreLocation
  TCA dependency); denial surfaces as an inline error rather than a silent default.
- The selected candidate's snapped route is drawn as a `MapPolyline` (fetched from
  `GET /candidates/{id}/preview`), with the camera fit to the route bounds and a
  start-marker fallback while the geometry loads.

The remaining open item is **on-device verification** (spec task 9.1): export a
candidate's GPX, load it into a navigation app, and confirm the physical GPS trace
draws the shape. That's a manual check, not a code change.

## Not yet built (deferred by design)
Auth, accounts, and cross-device sync of saved routes. These would live in a
persistence/auth layer *beside* the FastAPI engine (e.g. Convex or Postgres+auth),
not inside it — the route-fitting IP stays server-side in Python regardless.
