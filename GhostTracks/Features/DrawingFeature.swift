import ComposableArchitecture
import Foundation

@Reducer
struct DrawingFeature {
    @ObservableState
    struct State: Equatable {
        var strokes: [[StrokePoint]] = []
        var currentStroke: [StrokePoint] = []

        var isEmpty: Bool { strokes.isEmpty && currentStroke.count < 2 }

        /// Completed strokes plus the in-progress one, as the API drawing input.
        var drawingInput: DrawingInput {
            var all = strokes
            if currentStroke.count >= 2 { all.append(currentStroke) }
            return DrawingInput(strokes: all)
        }
    }

    enum Action {
        case strokeBegan(StrokePoint)
        case strokeMoved(StrokePoint)
        case strokeEnded
        case clearTapped
    }

    var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .strokeBegan(point):
                state.currentStroke = [point]
                return .none

            case let .strokeMoved(point):
                state.currentStroke.append(point)
                return .none

            case .strokeEnded:
                if state.currentStroke.count >= 2 {
                    state.strokes.append(state.currentStroke)
                }
                state.currentStroke = []
                return .none

            case .clearTapped:
                state.strokes = []
                state.currentStroke = []
                return .none
            }
        }
    }
}
