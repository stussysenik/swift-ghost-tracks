import SwiftUI

// The hero call-to-action. A prominent tinted capsule that springs under the
// finger and sweeps a shimmer while a route is generating.
//
// Built as a `ButtonStyle` (not a bespoke view) so it stays a real Button —
// keeping focus, accessibility, and the `.disabled` chain intact. The press
// scale uses a lightly-damped spring (`.pop`) for a tactile, GSAP-like recoil;
// the value-driven `.animation(_:value:)` means only the press toggle animates,
// never an ambient state change.
struct GenerateButtonStyle: ButtonStyle {
    /// Drives the in-flight shimmer.
    var isWorking: Bool

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.bold())
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(.white)
            .background {
                Capsule().fill(.tint)
            }
            .shimmer(active: isWorking)
            .opacity(isEnabled ? 1 : 0.5)
            // Press recoil; a touch of dimming reads as physical depression.
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.pop, value: configuration.isPressed)
            .contentShape(Capsule())
    }
}
