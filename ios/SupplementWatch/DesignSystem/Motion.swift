import SwiftUI

/// Central animation tokens. Respects Reduce Motion via `Motion.adaptive(_:reduceMotion:)`.
enum Motion {
    /// Doherty: perceived response should feel under ~400ms.
    static let responseFast: Double = 0.32
    static let responseMedium: Double = 0.45
    static let staggerStep: Double = 0.06

    static let springSnappy = Animation.spring(response: responseFast, dampingFraction: 0.82)
    static let springSoft = Animation.spring(response: responseMedium, dampingFraction: 0.86)
    static let springRubber = Animation.interactiveSpring(response: 0.55, dampingFraction: 0.65, blendDuration: 0.2)

    static func adaptive(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }

    static func duration(_ seconds: Double, reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : seconds
    }
}

private struct ReduceMotionKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var reduceMotionEnabled: Bool {
        get { self[ReduceMotionKey.self] }
        set { self[ReduceMotionKey.self] = newValue }
    }
}

struct ReduceMotionReader: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    func body(content: Content) -> some View {
        content.environment(\.reduceMotionEnabled, systemReduceMotion)
    }
}

extension View {
    func readReduceMotion() -> some View {
        modifier(ReduceMotionReader())
    }
}