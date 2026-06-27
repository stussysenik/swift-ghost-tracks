import SwiftUI

// A continuously-sweeping highlight, used to signal in-flight work.
//
// Driven by `TimelineView(.animation)` so the phase is a pure function of the
// frame clock — no `@State`, no animation bookkeeping to leak. The sweep is a
// gradient *mask* over a solid tint, which the renderer composites on the GPU
// (`compositingGroup` flattens it into one layer so the mask blends in a single
// pass rather than per child). It only runs while `isActive`; when inactive the
// `TimelineView` is gone, so there's zero idle cost.
struct Shimmer: ViewModifier {
    var isActive: Bool
    var period: TimeInterval = 1.1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if isActive && !reduceMotion {
            content.overlay {
                TimelineView(.animation) { timeline in
                    let phase = sweepPhase(at: timeline.date)
                    content
                        .compositingGroup()
                        .mask {
                            GeometryReader { proxy in
                                LinearGradient(
                                    colors: [.clear, .white, .clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                                .frame(width: proxy.size.width * 0.4)
                                // Travel the full width plus its own length so the
                                // band enters and exits cleanly off both edges.
                                .offset(x: -proxy.size.width * 0.4
                                        + phase * proxy.size.width * 1.4)
                            }
                        }
                        .blendMode(.plusLighter)
                }
                .allowsHitTesting(false)
            }
        } else {
            content
        }
    }

    /// Eased 0→1 sweep position, repeating every `period`. The ease (a smooth
    /// in-out) keeps the band from snapping at the loop boundary.
    private func sweepPhase(at date: Date) -> CGFloat {
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
        // smoothstep for an organic, non-linear travel.
        return CGFloat(t * t * (3 - 2 * t))
    }
}

extension View {
    /// Sweeps a soft highlight across the view while `active` is true.
    func shimmer(active: Bool, period: TimeInterval = 1.1) -> some View {
        modifier(Shimmer(isActive: active, period: period))
    }
}
