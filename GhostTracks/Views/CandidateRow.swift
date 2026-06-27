import SwiftUI

// A single candidate row with a staggered draw-in and a spring-popped selection
// check — the small-scale counterpart to GSAP's `stagger` on a list.
//
// The entrance (`offset` + `opacity` + `blur`) plays once per cell via a
// one-shot `@State`, delayed by row index so the list cascades in rather than
// snapping as a block. The check is always laid out in a fixed trailing slot and
// only scales/fades on selection, so toggling it never reflows the row.
struct CandidateRow: View {
    let candidate: RouteCandidate
    let index: Int
    let isSelected: Bool

    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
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
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.tint)
                .scaleEffect(isSelected ? 1 : 0.1)
                .opacity(isSelected ? 1 : 0)
                .animation(.pop, value: isSelected)
                .frame(width: 22)   // reserve the slot so selection never reflows
        }
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(.tint.opacity(isSelected ? 0.12 : 0))
                .padding(.vertical, -2)
                .animation(.glide, value: isSelected)
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 14)
        .blur(radius: appeared ? 0 : 4)
        .onAppear {
            guard !appeared else { return }
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.expoOut(0.55).delay(Double(index) * 0.05)) { appeared = true }
            }
        }
    }
}
