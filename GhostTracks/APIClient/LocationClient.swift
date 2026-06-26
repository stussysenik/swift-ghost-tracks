import ComposableArchitecture
import CoreLocation
import Foundation

// MARK: - Location Client (TCA dependency)
//
// One-shot device location for Mode 2 ("Near Me"). The drawing/route IP stays
// server-side; this only supplies the user coordinate the backend fits streets
// around. `liveValue` bridges CLLocationManager's delegate callbacks to async;
// `previewValue`/`testValue` return a deterministic SF coordinate so previews
// and tests run without prompting for real authorization.

@DependencyClient
struct LocationClient: Sendable {
    /// Requests when-in-use authorization if needed, then resolves a single fix.
    /// Throws `Failure.denied` when the user has declined location access.
    var requestLocation: @Sendable () async throws -> GeoPoint
}

extension LocationClient {
    enum Failure: Error, LocalizedError {
        case denied
        case unavailable(String)

        var errorDescription: String? {
            switch self {
            case .denied:
                return "Location access is off. Enable it in Settings to use Near Me."
            case let .unavailable(message):
                return message
            }
        }
    }
}

extension LocationClient: DependencyKey {
    static let liveValue = LocationClient(
        requestLocation: {
            let proxy = await LocationProxy()
            return try await proxy.requestLocation()
        }
    )

    static let previewValue = LocationClient(
        requestLocation: { GeoPoint(lat: 37.7749, lon: -122.4194) }
    )

    static let testValue = previewValue
}

extension DependencyValues {
    var locationClient: LocationClient {
        get { self[LocationClient.self] }
        set { self[LocationClient.self] = newValue }
    }
}

// MARK: - CLLocationManager → async bridge

/// Bridges the delegate-based CLLocationManager to a single async call.
/// `@MainActor` keeps the manager and its delegate callbacks on a run loop and
/// serializes access to the stored continuation.
@MainActor
private final class LocationProxy: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<GeoPoint, Error>?

    func requestLocation() async throws -> GeoPoint {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            manager.delegate = self
            resolve(for: manager.authorizationStatus)
        }
    }

    // The manager is created on the main actor, so Core Location delivers these
    // callbacks on main; `assumeIsolated` lets the nonisolated witnesses (required
    // by the delegate protocol) safely reach main-isolated state. Swift-6 clean.
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        MainActor.assumeIsolated {
            // Ignore the .notDetermined callback that fires before the user answers.
            if manager.authorizationStatus != .notDetermined {
                resolve(for: manager.authorizationStatus)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        MainActor.assumeIsolated {
            finish(.success(GeoPoint(lat: location.coordinate.latitude,
                                     lon: location.coordinate.longitude)))
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        MainActor.assumeIsolated {
            finish(.failure(LocationClient.Failure.unavailable(error.localizedDescription)))
        }
    }

    private func resolve(for status: CLAuthorizationStatus) {
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            finish(.failure(LocationClient.Failure.denied))
        @unknown default:
            finish(.failure(LocationClient.Failure.denied))
        }
    }

    private func finish(_ result: Result<GeoPoint, Error>) {
        guard let continuation else { return }
        self.continuation = nil
        continuation.resume(with: result)
    }
}
