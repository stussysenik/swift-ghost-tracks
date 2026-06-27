import SwiftUI
import MapKit

// The signature reveal: the snapped route *draws itself* across the map, the
// way GSAP's DrawSVGPlugin animates a stroke from 0 to full length.
//
// Why a `Canvas` over the map instead of animating a `MapPolyline`: MapKit's
// overlays can't be trimmed, and the camera fits the route on appear — so the
// geometry is moving while we draw. Re-projecting every coordinate through the
// `MapProxy` *inside* a `TimelineView(.animation)` tick means the path is rebuilt
// against the current camera each frame, so the draw-on rides the camera fit
// instead of fighting it. `Canvas` renders on a Metal-backed layer, so this is
// GPU-bound even with a few hundred points.
//
// This view owns only the *reveal* window. Once the draw-on completes, the
// parent swaps in a static `MapPolyline` and tears this down — no perpetual
// per-frame redraw in the steady state.
struct RouteRevealCanvas: View {
    let coordinates: [CLLocationCoordinate2D]
    let proxy: MapProxy
    var duration: TimeInterval = 1.2

    @State private var start: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, _ in
                let points = coordinates.compactMap { proxy.convert($0, to: .local) }
                guard points.count > 1 else { return }

                var full = Path()
                full.move(to: points[0])
                for point in points.dropFirst() { full.addLine(to: point) }

                let progress = progress(at: timeline.date)
                let drawn = full.trimmedPath(from: 0, to: progress)
                context.stroke(
                    drawn,
                    with: .color(.accentColor),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                )

                // A glowing "comet" head at the leading edge while in flight.
                if progress < 1, let head = drawn.currentPoint {
                    let halo = Path(ellipseIn: CGRect(x: head.x - 6, y: head.y - 6, width: 12, height: 12))
                    context.fill(halo, with: .color(.accentColor.opacity(0.35)))
                    let core = Path(ellipseIn: CGRect(x: head.x - 3, y: head.y - 3, width: 6, height: 6))
                    context.fill(core, with: .color(.accentColor))
                }
            }
            .onAppear { if start == nil { start = timeline.date } }
        }
    }

    /// Eased 0→1 draw-on progress. `expo.out` — an almost-instant start with a
    /// long, graceful settle — mirrors `Animation.expoOut` so the manual scalar
    /// here matches the declarative curves elsewhere.
    private func progress(at date: Date) -> CGFloat {
        guard !reduceMotion, let start else { return reduceMotion ? 1 : 0 }
        let t = min(max(date.timeIntervalSince(start) / duration, 0), 1)
        let eased = t == 1 ? 1 : 1 - pow(2, -10 * t)   // easeOutExpo
        return CGFloat(eased)
    }
}
