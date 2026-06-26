import ComposableArchitecture
import Foundation
import OpenAPIRuntime
import OpenAPIURLSession

// MARK: - API Client (TCA dependency)
//
// The algorithm lives server-side; this client only ships DTOs over HTTP.
// `liveValue` drives the generated OpenAPI `Client` (see GhostTracks/Generated)
// over a URLSession transport, mapping the generated wire types to/from the
// domain model at the boundary. `previewValue`/`testValue` return deterministic
// mock data so the app and SwiftUI previews run before the backend exists.

@DependencyClient
struct GhostTracksAPIClient: Sendable {
    var submitGeneration: @Sendable (_ request: GenerationRequest) async throws -> GenerationJob
    var fetchJob: @Sendable (_ id: String) async throws -> GenerationJob
    /// Snapped-route coordinates for a candidate, ordered start→end, for the map
    /// preview polyline. Drawn from `GET /candidates/{id}/preview`.
    var routePreview: @Sendable (_ candidateID: String) async throws -> [GeoPoint]
    var gpxURL: @Sendable (_ candidateID: String) -> URL = { _ in URL(string: "about:blank")! }
}

extension GhostTracksAPIClient: DependencyKey {
    /// Base URL of the backend. Override per environment.
    static let baseURL = URL(string: "http://localhost:8000")!

    static let liveValue: GhostTracksAPIClient = {
        let client = Client(serverURL: baseURL, transport: URLSessionTransport())

        return GhostTracksAPIClient(
            submitGeneration: { request in
                let output = try await client.create_generation_generations_post(
                    .init(body: .json(request.generated))
                )
                // 202 Accepted → AcceptedJob (id + status). Anything else throws.
                return GenerationJob(try output.accepted.body.json)
            },
            fetchJob: { id in
                let output = try await client.get_generation_generations__job_id__get(
                    .init(path: .init(job_id: id))
                )
                return GenerationJob(try output.ok.body.json)
            },
            routePreview: { candidateID in
                // The /preview body is an opaque GeoJSON object in the contract,
                // so the generated client surfaces it untyped. Decode the route
                // LineString directly rather than digging through a dictionary.
                let url = baseURL
                    .appendingPathComponent("candidates")
                    .appendingPathComponent(candidateID)
                    .appendingPathComponent("preview")
                let (data, response) = try await URLSession.shared.data(from: url)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                    throw URLError(.badServerResponse)
                }
                let collection = try JSONDecoder().decode(GeoJSONFeatureCollection.self, from: data)
                let route = collection.features.first { $0.properties?.role == "route" }
                // GeoJSON coordinates are [lon, lat]; the domain model is [lat, lon].
                return route?.geometry.coordinates.map { GeoPoint(lat: $0[1], lon: $0[0]) } ?? []
            },
            gpxURL: { candidateID in
                baseURL
                    .appendingPathComponent("candidates")
                    .appendingPathComponent(candidateID)
                    .appendingPathComponent("gpx")
            }
        )
    }()

    static let previewValue = GhostTracksAPIClient.mock
    static let testValue = GhostTracksAPIClient.mock
}

// MARK: - GeoJSON preview decoding
//
// The preview endpoint returns a FeatureCollection (route line + target outline).
// Its body is declared as an opaque object in the contract, so these small
// Decodable shapes give the route polyline a type-safe path into the UI.

private struct GeoJSONFeatureCollection: Decodable {
    let features: [GeoJSONFeature]
}

private struct GeoJSONFeature: Decodable {
    let properties: GeoJSONProperties?
    let geometry: GeoJSONLineString
}

private struct GeoJSONProperties: Decodable {
    let role: String?
}

private struct GeoJSONLineString: Decodable {
    let coordinates: [[Double]]   // [lon, lat] pairs
}

extension GhostTracksAPIClient {
    /// Deterministic in-memory stub: returns sample candidates after a short delay.
    static let mock = GhostTracksAPIClient(
        submitGeneration: { _ in
            GenerationJob(id: "job-mock", status: .running, candidates: nil, failureReason: nil)
        },
        fetchJob: { id in
            GenerationJob(
                id: id,
                status: .succeeded,
                candidates: [
                    RouteCandidate(
                        id: "cand-1",
                        distanceMeters: 7_420,
                        shapeErrorMeters: 32,
                        lowFidelity: false,
                        placement: Placement(
                            center: GeoPoint(lat: 37.7749, lon: -122.4194),
                            scale: 1.0,
                            rotationDegrees: 0
                        )
                    ),
                    RouteCandidate(
                        id: "cand-2",
                        distanceMeters: 6_980,
                        shapeErrorMeters: 94,
                        lowFidelity: true,
                        placement: Placement(
                            center: GeoPoint(lat: 37.7858, lon: -122.4364),
                            scale: 0.9,
                            rotationDegrees: 15
                        )
                    )
                ],
                failureReason: nil
            )
        },
        routePreview: { _ in
            [
                GeoPoint(lat: 37.7749, lon: -122.4194),
                GeoPoint(lat: 37.7762, lon: -122.4185),
                GeoPoint(lat: 37.7771, lon: -122.4168),
                GeoPoint(lat: 37.7758, lon: -122.4151)
            ]
        },
        gpxURL: { id in URL(string: "http://localhost:8000/candidates/\(id)/gpx")! }
    )
}

extension DependencyValues {
    var apiClient: GhostTracksAPIClient {
        get { self[GhostTracksAPIClient.self] }
        set { self[GhostTracksAPIClient.self] = newValue }
    }
}
