import ComposableArchitecture
import Foundation

@Reducer
struct AppFeature {
    @ObservableState
    struct State: Equatable {
        var drawing = DrawingFeature.State()
        var mode: GenerationMode = .anywhere
        var minKm: Double = 5
        var maxKm: Double = 10
        var region: String = "San Francisco"

        var job: GenerationJob?
        var isWorking = false
        var errorMessage: String?

        @Presents var results: ResultsFeature.State?

        var canGenerate: Bool { !drawing.isEmpty && !isWorking }
    }

    enum Action {
        case drawing(DrawingFeature.Action)
        case modeChanged(GenerationMode)
        case minKmChanged(Double)
        case maxKmChanged(Double)
        case generateTapped
        case generationStarted(GenerationJob)
        case pollTick
        case jobUpdated(GenerationJob)
        case failed(String)
        case results(PresentationAction<ResultsFeature.Action>)
    }

    @Dependency(\.apiClient) var apiClient
    @Dependency(\.locationClient) var locationClient
    @Dependency(\.continuousClock) var clock

    private enum CancelID { case poll }

    var body: some ReducerOf<Self> {
        Scope(state: \.drawing, action: \.drawing) {
            DrawingFeature()
        }

        Reduce { state, action in
            switch action {
            case .drawing:
                return .none

            case let .modeChanged(mode):
                state.mode = mode
                return .none

            case let .minKmChanged(value):
                state.minKm = min(value, state.maxKm)
                return .none

            case let .maxKmChanged(value):
                state.maxKm = max(value, state.minKm)
                return .none

            case .generateTapped:
                guard !state.drawing.isEmpty else {
                    state.errorMessage = "Draw a shape first."
                    return .none
                }
                state.isWorking = true
                state.errorMessage = nil
                state.job = nil

                let drawing = state.drawing.drawingInput
                let mode = state.mode
                let minKm = state.minKm
                let maxKm = state.maxKm
                let region = state.region

                return .run { send in
                    // Mode 2 ("Near Me") needs a real device fix; Mode 1 doesn't.
                    let location = mode == .nearMe ? try await locationClient.requestLocation() : nil

                    let request = GenerationRequest(
                        drawing: drawing,
                        mode: mode,
                        constraints: GenerationConstraints(
                            minDistanceMeters: minKm * 1000,
                            maxDistanceMeters: maxKm * 1000,
                            region: mode == .anywhere ? region : nil,
                            location: location,
                            radiusMeters: mode == .nearMe ? 5_000 : nil
                        )
                    )

                    let job = try await apiClient.submitGeneration(request)
                    await send(.generationStarted(job))
                } catch: { error, send in
                    await send(.failed(error.localizedDescription))
                }

            case let .generationStarted(job):
                state.job = job
                return .run { send in
                    for await _ in clock.timer(interval: .seconds(2)) {
                        await send(.pollTick)
                    }
                }
                .cancellable(id: CancelID.poll)

            case .pollTick:
                guard let id = state.job?.id else { return .none }
                return .run { send in
                    let job = try await apiClient.fetchJob(id)
                    await send(.jobUpdated(job))
                } catch: { error, send in
                    await send(.failed(error.localizedDescription))
                }

            case let .jobUpdated(job):
                state.job = job
                switch job.status {
                case .succeeded:
                    state.isWorking = false
                    state.results = ResultsFeature.State(
                        candidates: job.candidates ?? [],
                        selectedID: job.candidates?.first?.id
                    )
                    return .cancel(id: CancelID.poll)
                case .failed:
                    state.isWorking = false
                    state.errorMessage = job.failureReason ?? "Generation failed."
                    return .cancel(id: CancelID.poll)
                case .pending, .running:
                    return .none
                }

            case let .failed(message):
                state.isWorking = false
                state.errorMessage = message
                return .cancel(id: CancelID.poll)

            case .results:
                return .none
            }
        }
        .ifLet(\.$results, action: \.results) {
            ResultsFeature()
        }
    }
}
