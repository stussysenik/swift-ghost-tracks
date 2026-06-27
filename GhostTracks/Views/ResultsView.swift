import SwiftUI
import ComposableArchitecture

struct ResultsView: View {
    @Bindable var store: StoreOf<ResultsFeature>

    /// Candidates whose draw-on reveal has finished; these render the static
    /// native polyline instead of the per-frame `Canvas` overlay.
    @State private var revealed: Set<RouteCandidate.ID> = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let selected = store.selected {
                    CandidateMapView(candidate: selected,
                                     route: store.selectedRoute,
                                     isRevealed: revealed.contains(selected.id))
                        .frame(height: 280)
                        // Re-apply the initial camera when the selection changes.
                        .id(selected.id)
                        .task(id: revealKey(for: selected)) {
                            await runReveal(for: selected)
                        }
                }

                List(Array(store.candidates.enumerated()), id: \.element.id) { index, candidate in
                    CandidateRow(candidate: candidate,
                                 index: index,
                                 isSelected: candidate.id == store.selected?.id)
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

    /// Keys the reveal `task` on both the selection *and* whether its route has
    /// loaded — the polyline arrives asynchronously, so the draw-on must start
    /// when geometry appears, not merely when the candidate changes.
    private func revealKey(for candidate: RouteCandidate) -> String {
        "\(candidate.id):\((store.selectedRoute?.count ?? 0) > 1)"
    }

    /// Hold the candidate in its draw-on state for the reveal window, then mark
    /// it revealed so the static native polyline takes over (and the per-frame
    /// `Canvas` tears down). Cancellation on re-selection is swallowed by `try?`.
    private func runReveal(for candidate: RouteCandidate) async {
        guard (store.selectedRoute?.count ?? 0) > 1, !revealed.contains(candidate.id) else { return }
        if reduceMotion {
            revealed.insert(candidate.id)
            return
        }
        try? await Task.sleep(for: .seconds(1.3))   // RouteRevealCanvas duration + a beat
        withAnimation(.power1Out(0.3)) { _ = revealed.insert(candidate.id) }
    }
}
