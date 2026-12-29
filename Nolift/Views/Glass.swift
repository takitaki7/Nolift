import SwiftUI

/// iOS 26 では本物の Liquid Glass。それより前は、面の映りこみとふちの光で近づける。
private struct Glass<S: Shape>: ViewModifier {
    let shape: S
    var prominent = false
    var interactive = true

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if prominent {
                content.glassEffect(interactive ? .regular.tint(.white).interactive() : .regular.tint(.white), in: shape)
            } else {
                // 真っ黒の上では透けるものがないので、面の映りこみとふちの光を足す
                content
                    .background(shape.fill(sheen))
                    .glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
                    .overlay(shape.stroke(rim, lineWidth: 1).allowsHitTesting(false))
            }
        } else {
            fallback(content)
        }
        #else
        fallback(content)
        #endif
    }

    private func fallback(_ content: Content) -> some View {
        content
            .background(shape.fill(prominent
                ? LinearGradient(colors: [.white, .white.opacity(0.84)], startPoint: .top, endPoint: .bottom)
                : sheen))
            .overlay(shape.stroke(rim, lineWidth: 1).allowsHitTesting(false))
    }

    private var sheen: LinearGradient {
        LinearGradient(colors: [.white.opacity(0.22), .white.opacity(0.05), .white.opacity(0.12)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var rim: LinearGradient {
        LinearGradient(colors: [.white.opacity(0.75), .white.opacity(0.14), .white.opacity(0.1), .white.opacity(0.5)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension View {
    func glass<S: Shape>(_ shape: S, prominent: Bool = false, interactive: Bool = true) -> some View {
        modifier(Glass(shape: shape, prominent: prominent, interactive: interactive))
    }
}

struct GlassButton: ButtonStyle {
    var prominent = false
    var compact = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? .subheadline.weight(.semibold) : .body.weight(.semibold))
            .foregroundStyle(prominent ? Color.black : Color.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, compact ? 18 : 20)
            .frame(maxWidth: compact ? nil : .infinity, minHeight: compact ? 44 : (prominent ? 60 : 52))
            .contentShape(Capsule())
            .glass(Capsule(), prominent: prominent)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 1.03 : 1)
            .animation(.spring(duration: 0.3, bounce: 0.45), value: configuration.isPressed)
    }
}

/// 押した手ごたえだけを足すスタイル（カードやタイル用）。
struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 1.04 : 1)
            .animation(.spring(duration: 0.3, bounce: 0.45), value: configuration.isPressed)
    }
}

enum Haptics {
    static func start() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func lift() { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
    static func tap() { UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func failure() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}
