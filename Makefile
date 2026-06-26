# Ghost Tracks iOS client

.PHONY: project generate-api

# Regenerate the Xcode project from project.yml.
project:
	xcodegen generate

# Regenerate the OpenAPI client (Types.swift + Client.swift) from the contract.
# Run this whenever GhostTracks/openapi.json changes.
generate-api:
	./scripts/generate-api.sh
