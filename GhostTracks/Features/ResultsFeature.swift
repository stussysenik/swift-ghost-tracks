import ComposableArchitecture
import Foundation

@Reducer
struct ResultsFeature {
    @ObservableState
    struct State: Equatable {
        var candidates: [RouteCandidate]
        var selectedID: RouteCandidate.ID?
        /// Snapped-route polylines, fetched lazily per candidate and cached.
        var routes: [RouteCandidate.ID: [GeoPoint]] = [:]

        var selected: RouteCandidate? {
            candidates.first { $0.id == selectedID } ?? candidates.first
        }

        var selectedRoute: [GeoPoint]? {
            selected.flatMap { routes[$0.id] }
        }
    }

    enum Action {
        case onAppear
        case candidateTapped(RouteCandidate.ID)
        case exportTapped(RouteCandidate.ID)
        case routeLoaded(RouteCandidate.ID, [GeoPoint])
    }

    @Dependency(\.apiClient) var apiClient
    @Dependency(\.openURL) var openURL

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case .onAppear:
                guard let id = state.selected?.id else { return .none }
                return loadRoute(id, cached: state.routes)

            case let .candidateTapped(id):
                state.selectedID = id
                return loadRoute(id, cached: state.routes)

            case let .routeLoaded(id, route):
                state.routes[id] = route
                return .none

            case let .exportTapped(id):
                return .run { _ in
                    await openURL(apiClient.gpxURL(id))
                }
            }
        }
    }

    /// Fetch the route polyline for `id` unless it's already cached. The map
    /// preview is best-effort: on failure the view keeps its start-marker
    /// fallback, so errors are swallowed rather than surfaced.
    private func loadRoute(
        _ id: RouteCandidate.ID,
        cached: [RouteCandidate.ID: [GeoPoint]]
    ) -> Effect<Action> {
        guard cached[id] == nil else { return .none }
        return .run { send in
            let route = try await apiClient.routePreview(id)
            await send(.routeLoaded(id, route))
        } catch: { _, _ in }
    }
}
