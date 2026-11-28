import SwiftUI

struct SuccessPulseModifier: ViewModifier {
    @Binding var trigger: Bool
    @Environment(\.reduceMotionEnabled) private var reduceMotion

    @State private var scale: CGFloat = 1
    @State private var glow: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .shadow(color: Theme.brandTeal.opacity(glow * 0.35), radius: 12 * glow)
            .onChange(of: trigger) { _, fired in
                guard fired else { return }
                if reduceMotion {
                    Haptics.success()
                    trigger = false
                    return
                }
                Haptics.success()
                withAnimation(Motion.springSnappy) {
                    scale = 1.04
                    glow = 1
                }
                withAnimation(Motion.springSoft.delay(0.12)) {
                    scale = 1
                    glow = 0
                }
                trigger = false
            }
    }
}

extension View {
    func successPulse(trigger: Binding<Bool>) -> some View {
        modifier(SuccessPulseModifier(trigger: trigger))
    }
}

struct MaskRevealModifier: ViewModifier {
    let isVisible: Bool
    @Environment(\.reduceMotionEnabled) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .mask {
                GeometryReader { geo in
                    Rectangle()
                        .frame(height: isVisible ? geo.size.height : 0)
                        .frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .opacity(isVisible ? 1 : reduceMotion ? 0 : 0.01)
            .animation(reduceMotion ? nil : Motion.springSoft, value: isVisible)
    }
}

extension View {
    func maskReveal(isVisible: Bool) -> some View {
        modifier(MaskRevealModifier(isVisible: isVisible))
    }
}

struct ZoomSourceBackground: ViewModifier {
    let id: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                    .fill(Theme.cardBackground.opacity(0.001))
                    .matchedGeometryEffect(id: id, in: namespace)
            }
    }
}

extension View {
    func zoomSource(id: String, namespace: Namespace.ID) -> some View {
        modifier(ZoomSourceBackground(id: id, namespace: namespace))
    }
}

struct PrimaryActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.rowTitle)
            .frame(maxWidth: .infinity)
            .frame(minHeight: Theme.minTouchTarget)
            .background(Theme.brandTeal)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(Motion.springSnappy, value: configuration.isPressed)
    }
}

extension View {
    @ViewBuilder
    func detailZoomTransition(sourceID: String?, namespace: Namespace.ID?) -> some View {
        if #available(iOS 18.0, *), let sourceID, let namespace {
            self.navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            self
        }
    }
}

struct SecondaryActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.bodySecondary.weight(.semibold))
            .frame(maxWidth: .infinity)
            .frame(minHeight: Theme.minTouchTarget)
            .background(Theme.subtleFill)
            .foregroundStyle(Theme.brandTeal)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cardCornerRadius))
    }
}