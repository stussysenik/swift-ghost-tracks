#!/usr/bin/env bash
# Regenerate the OpenAPI client from the published contract.
#
# Source of truth: GhostTracks/openapi.json (copied verbatim from the backend's
# published `backend/openapi.json`). Output: GhostTracks/Generated/{Types,Client}.swift.
#
# A preprocessing pass collapses FastAPI's `anyOf: [T, {"type":"null"}]` nullable
# pattern into optional `T`, which swift-openapi-generator (<=1.12) otherwise drops.
set -euo pipefail
cd "$(dirname "$0")/.."

CONTRACT="GhostTracks/openapi.json"
CONFIG="openapi-generator-config.yaml"
OUT="GhostTracks/Generated"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

python3 scripts/preprocess-openapi.py "$CONTRACT" "$TMP/openapi.json"

# Requires swift-openapi-generator on PATH, e.g.:
#   git clone https://github.com/apple/swift-openapi-generator /tmp/sopg
#   swift build --package-path /tmp/sopg -c release --product swift-openapi-generator
#   export PATH="/tmp/sopg/.build/release:$PATH"
swift-openapi-generator generate \
  --config "$CONFIG" \
  --output-directory "$OUT" \
  "$TMP/openapi.json"

echo "Generated $OUT/Types.swift and $OUT/Client.swift"
