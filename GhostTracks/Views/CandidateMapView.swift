import SwiftUI
import MapKit

// The candidate map. While a route is first shown it draws itself on via
// `RouteRevealCanvas`; once `isRevealed`, it hands off to a static, camera-synced
// native `MapPolyline` so the steady state carries no per-frame cost.
//
// `MapReader` supplies the `MapProxy` the overlay needs to project geo
// coordinates into the map's local space every frame.
struct CandidateMapView: View {
    let candidate: RouteCandidate
    let route: [GeoPoint]?
    let isRevealed: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var hasRoute: Bool { (route?.count ?? 0) > 1 }
    private var showsStaticPolyline: Bool { hasRoute && (isRevealed || reduceMotion) }
    private var showsReveal: Bool { hasRoute && !isRevealed && !reduceMotion }

    var body: some View {
        MapReader { proxy in
            Map(initialPosition: .region(region)) {
                if let route, hasRoute {
                    if showsStaticPolyline {
                        MapPolyline(coordinates: route.map(coordinate))
                            .stroke(.tint, lineWidth: 4)
                    }
                    if let start = route.first {
                        Marker("Start", coordinate: coordinate(start))
                    }
                } else {
                    Marker(candidate.lowFidelity ? "Best partial" : "Route start",
                           coordinate: coordinate(candidate))
                }
            }
            .overlay {
                if let route, showsReveal {
                    RouteRevealCanvas(coordinates: route.map(coordinate), proxy: proxy)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private func coordinate(_ candidate: RouteCandidate) -> CLLocationCoordinate2D {
        coordinate(candidate.placement.center)
    }

    private func coordinate(_ point: GeoPoint) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: point.lat, longitude: point.lon)
    }

    /// Fit the camera to the route polyline when it's loaded; otherwise center
    /// on the candidate's placement.
    private var region: MKCoordinateRegion {
        guard let route, hasRoute else {
            return MKCoordinateRegion(
                center: coordinate(candidate),
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            )
        }

        let lats = route.map(\.lat)
        let lons = route.map(\.lon)
        let minLat = lats.min()!, maxLat = lats.max()!
        let minLon = lons.min()!, maxLon = lons.max()!
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2,
                                           longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(latitudeDelta: max((maxLat - minLat) * 1.4, 0.01),
                                   longitudeDelta: max((maxLon - minLon) * 1.4, 0.01))
        )
    }
}
