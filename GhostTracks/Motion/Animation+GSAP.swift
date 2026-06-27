import SwiftUI

// GSAP-inspired easing curves for SwiftUI.
//
// GSAP's "power"/"expo"/"circ"/"back" eases are cubic béziers, which map
// directly onto `Animation.timingCurve(_:_:_:_:duration:)`. The control points
// below are the canonical Penner/CSS approximations of those curves, so motion
// authored against GSAP intuition lands the same way here. Springs cover the
// physical, overshooting feel that béziers can't (`elastic`, settle-to-rest).
//
// Durations default to GSAP's house style (~0.5s ease, snappy springs) and are
// overridable per call site. Prefer the `*Out` variants for entrances and
// reveals — decelerating into rest reads as the most "alive".
extension Animation {
    /// quad — gentle, the lightest deceleration. GSAP `power1.out`.
    static func power1Out(_ duration: TimeInterval = 0.5) -> Animation {
        .timingCurve(0.25, 0.46, 0.45, 0.94, duration: duration)
    }

    /// cubic — the workhorse ease. GSAP `power2.out`.
    static func power2Out(_ duration: TimeInterval = 0.5) -> Animation {
        .timingCurve(0.215, 0.61, 0.355, 1, duration: duration)
    }

    /// cubic in-out — symmetric accelerate/decelerate. GSAP `power2.inOut`.
    static func power2InOut(_ duration: TimeInterval = 0.5) -> Animation {
        .timingCurve(0.645, 0.045, 0.355, 1, duration: duration)
    }

    /// quart — stronger tail. GSAP `power3.out`.
    static func power3Out(_ duration: TimeInterval = 0.6) -> Animation {
        .timingCurve(0.165, 0.84, 0.44, 1, duration: duration)
    }

    /// quint — long, luxurious deceleration. GSAP `power4.out`.
    static func power4Out(_ duration: TimeInterval = 0.7) -> Animation {
        .timingCurve(0.23, 1, 0.32, 1, duration: duration)
    }

    /// expo — near-instant start, very long settle. GSAP `expo.out`.
    /// The signature "draw-on" feel for reveals.
    static func expoOut(_ duration: TimeInterval = 0.9) -> Animation {
        .timingCurve(0.19, 1, 0.22, 1, duration: duration)
    }

    /// circ — eases along a circular arc; punchy yet smooth. GSAP `circ.out`.
    static func circOut(_ duration: TimeInterval = 0.6) -> Animation {
        .timingCurve(0.075, 0.82, 0.165, 1, duration: duration)
    }

    /// back — overshoots past the target then settles. GSAP `back.out`.
    /// The control points encode the overshoot (c1y > 1).
    static func backOut(_ duration: TimeInterval = 0.45) -> Animation {
        .timingCurve(0.175, 0.885, 0.32, 1.275, duration: duration)
    }
}

// Spring presets tuned for a tactile, physical feel — the part of GSAP's
// vocabulary (elastic / settle) that lives in the spring domain on Apple
// platforms, where springs are interruptible and velocity-preserving.
extension Animation {
    /// Quick, lightly-damped pop. Good for press states and badges.
    static let pop = Animation.spring(response: 0.34, dampingFraction: 0.62)

    /// Loose, bouncy settle with visible overshoot. GSAP `elastic`-adjacent.
    static let elasticSettle = Animation.spring(response: 0.55, dampingFraction: 0.55)

    /// Critically-damped glide — fast, no overshoot. For layout/selection.
    static let glide = Animation.spring(response: 0.4, dampingFraction: 1)
}
