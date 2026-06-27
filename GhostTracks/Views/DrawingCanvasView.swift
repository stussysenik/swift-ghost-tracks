import SwiftUI
import ComposableArchitecture

struct DrawingCanvasView: View {
    let store: StoreOf<DrawingFeature>

    var body: some View {
        Canvas { context, _ in
            // A soft glow gives the strokes their "ghost track" luminance. The
            // filter is applied once to a sub-layer so every stroke composites
            // through a single GPU blur pass rather than blurring per stroke.
            context.drawLayer { layer in
                layer.addFilter(.shadow(color: .accentColor.opacity(0.45), radius: 6))
                for stroke in store.strokes {
                    stroke.path.map { layer.stroke($0, with: .color(.accentColor), style: lineStyle) }
                }
                store.currentStroke.path.map {
                    layer.stroke($0, with: .color(.accentColor), style: lineStyle)
                }
            }

            // A bright pen-tip at the live stroke's leading edge.
            if let tip = store.currentStroke.last {
                let dot = CGRect(x: tip.x - 4, y: tip.y - 4, width: 8, height: 8)
                context.fill(Path(ellipseIn: dot), with: .color(.accentColor))
            }
        }
        .background(Color(.secondarySystemBackground))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let point = StrokePoint(x: value.location.x, y: value.location.y)
                    if store.currentStroke.isEmpty {
                        store.send(.strokeBegan(point))
                    } else {
                        store.send(.strokeMoved(point))
                    }
                }
                .onEnded { _ in store.send(.strokeEnded) }
        )
    }

    private var lineStyle: StrokeStyle {
        StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
    }
}

private extension Array where Element == StrokePoint {
    /// Builds a drawable path; nil for strokes too short to render.
    var path: Path? {
        guard count > 1 else { return nil }
        var path = Path()
        path.move(to: CGPoint(x: self[0].x, y: self[0].y))
        for point in dropFirst() {
            path.addLine(to: CGPoint(x: point.x, y: point.y))
        }
        return path
    }
}
