import SwiftUI
import MapKit
import ComposableArchitecture

struct ResultsView: View {
    @Bindable var store: StoreOf<ResultsFeature>

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let selected = store.selected {
                    Map(initialPosition: .region(region(for: selected, route: store.selectedRoute))) {
                        if let route = store.selectedRoute, route.count > 1 {
                            MapPolyline(coordinates: route.map(coordinate))
                                .stroke(.tint, lineWidth: 4)
                            if let start = route.first {
                                Marker("Start", coordinate: coordinate(start))
                            }
                        } else {
                            Marker(selected.lowFidelity ? "Best partial" : "Route start",
                                   coordinate: coordinate(selected))
                        }
                    }
                    .frame(height: 280)
                    // Re-apply the initial camera when the selected candidate changes.
                    .id(selected.id)
                }

                List(store.candidates) { candidate in
                    row(for: candidate)
                        .contentShape(Rectangle())
                        .onTapGesture { store.send(.candidateTapped(candidate.id)) }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Candidates")
            .navigationBarTitleDisplayMode(.inline)
            .task { store.send(.onAppear) }
            .toolbar {
                if let id = store.selected?.id {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Export GPX") { store.send(.exportTapped(id)) }
                    }
                }
            }
        }
    }

    private func row(for candidate: RouteCandidate) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "%.1f km", candidate.distanceKm))
                    .font(.headline)
                Text("Shape error \(Int(candidate.shapeErrorMeters.rounded())) m"
                     + (candidate.lowFidelity ? " · partial match" : ""))
                    .font(.caption)
                    .foregroundStyle(candidate.lowFidelity ? .orange : .secondary)
            }
            Spacer()
            if candidate.id == store.selected?.id {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint)
            }
        }
        .padding(.vertical, 4)
    }

    private func coordinate(_ candidate: RouteCandidate) -> CLLocationCoordinate2D {
        coordinate(candidate.placement.center)
    }

    private func coordinate(_ point: GeoPoint) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: point.lat, longitude: point.lon)
    }

    /// Fit the camera to the route polyline when it's loaded; otherwise center
    /// on the candidate's placement.
    private func region(for candidate: RouteCandidate, route: [GeoPoint]?) -> MKCoordinateRegion {
        guard let route, route.count > 1 else {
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
