import Foundation

// MARK: - Ghost Tracks domain model + generated-contract adapters
//
// The wire DTOs are NO LONGER hand-written. They are generated from the
// backend's published OpenAPI document (`GhostTracks/openapi.json`) by
// apple/swift-openapi-generator into `GhostTracks/Generated/{Types,Client}.swift`
// (regenerate with `make generate-api`). Those generated `Components.Schemas.*`
// types are the single source of truth for the wire format.
//
// This file keeps small, ergonomic *domain* types for the SwiftUI/TCA layer
// (camelCase, `Identifiable`, computed helpers, UI-facing enums) and provides
// thin adapters that convert to/from the generated types at the API boundary.
// If the schema drifts, the generated types change and these adapters fail to
// compile — which is exactly the safety we want.

// MARK: Domain types (UI / TCA layer)

enum GenerationMode: String, Sendable, CaseIterable, Equatable {
    case anywhere   // Mode 1 — fit anywhere in a region
    case nearMe     // Mode 2 — fit to streets near the user

    var title: String {
        switch self {
        case .anywhere: return "Anywhere"
        case .nearMe:   return "Near Me"
        }
    }
}

struct StrokePoint: Sendable, Equatable {
    var x: Double
    var y: Double
}

struct DrawingInput: Sendable, Equatable {
    var strokes: [[StrokePoint]]
}

struct GeoPoint: Sendable, Equatable {
    var lat: Double
    var lon: Double
}

struct GenerationConstraints: Sendable, Equatable {
    var minDistanceMeters: Double
    var maxDistanceMeters: Double
    var region: String?         // city, for Mode 1
    var location: GeoPoint?     // required for Mode 2
    var radiusMeters: Double?   // required for Mode 2
}

struct GenerationRequest: Sendable, Equatable {
    var drawing: DrawingInput
    var mode: GenerationMode
    var constraints: GenerationConstraints
}

enum JobStatus: String, Sendable, Equatable {
    case pending, running, succeeded, failed
}

struct Placement: Sendable, Equatable {
    var center: GeoPoint
    var scale: Double
    var rotationDegrees: Double   // contract carries radians; converted here
}

struct RouteCandidate: Sendable, Equatable, Identifiable {
    var id: String
    var distanceMeters: Double
    /// Discrete Fréchet error in meters; lower is a closer trace of the drawing.
    var shapeErrorMeters: Double
    var lowFidelity: Bool
    var placement: Placement

    var distanceKm: Double { distanceMeters / 1000 }
}

struct GenerationJob: Sendable, Equatable, Identifiable {
    var id: String
    var status: JobStatus
    var candidates: [RouteCandidate]?
    var failureReason: String?
}

// MARK: Domain → generated (request encoding)

extension GenerationMode {
    var generated: Components.Schemas.Mode {
        switch self {
        case .anywhere: return .anywhere
        case .nearMe:   return .near_me
        }
    }
}

extension DrawingInput {
    var generated: Components.Schemas.Drawing {
        Components.Schemas.Drawing(
            kind: .strokes,
            path: nil,
            strokes: strokes.map { $0.map { Components.Schemas.Point(x: $0.x, y: $0.y) } }
        )
    }
}

extension GenerationConstraints {
    var generated: Components.Schemas.Constraints {
        Components.Schemas.Constraints(
            distance_max_m: maxDistanceMeters,
            distance_min_m: minDistanceMeters,
            radius_m: radiusMeters,
            region: region,
            user_lat: location?.lat,
            user_lon: location?.lon
        )
    }
}

extension GenerationRequest {
    var generated: Components.Schemas.GenerationRequest {
        Components.Schemas.GenerationRequest(
            constraints: constraints.generated,
            drawing: drawing.generated,
            mode: mode.generated
        )
    }
}

// MARK: Generated → domain (response decoding)

extension JobStatus {
    init(_ generated: Components.Schemas.JobStatus) {
        switch generated {
        case .pending:   self = .pending
        case .running:   self = .running
        case .succeeded: self = .succeeded
        case .failed:    self = .failed
        }
    }
}

extension Placement {
    init(_ generated: Components.Schemas.Placement) {
        self.init(
            center: GeoPoint(lat: generated.center_lat, lon: generated.center_lon),
            scale: generated.scale_m,
            rotationDegrees: generated.rotation_rad * 180 / .pi
        )
    }
}

extension RouteCandidate {
    init(_ generated: Components.Schemas.CandidateSummary) {
        self.init(
            id: generated.id,
            distanceMeters: generated.distance_m,
            shapeErrorMeters: generated.shape_error_m,
            lowFidelity: generated.low_fidelity,
            placement: Placement(generated.placement)
        )
    }
}

extension GenerationJob {
    init(_ generated: Components.Schemas.GenerationJob) {
        self.init(
            id: generated.id,
            status: JobStatus(generated.status),
            candidates: generated.candidates?.map(RouteCandidate.init),
            failureReason: generated.reason
        )
    }

    /// POST /generations returns the lighter `AcceptedJob` (id + status only).
    init(_ accepted: Components.Schemas.AcceptedJob) {
        self.init(
            id: accepted.id,
            status: JobStatus(accepted.status),
            candidates: nil,
            failureReason: nil
        )
    }
}
