import SwiftUI

/// 線を1本描いた紙。
struct Paper: View {
    let points: [Point]
    var fraction: Double = 1
    var weight: CGFloat = 10
    var inverted = false
    var showsPen = true
    var penRadius: CGFloat = 11
    var corner: CGFloat = 30

    var body: some View {
        let ink: Color = inverted ? .white : .black
        let paper: Color = inverted ? .black : .white
        Canvas { context, size in
            guard let line = Line.path(points, fraction: fraction, in: size) else { return }
            if points.count > 1 {
                context.stroke(Path(line.path), with: .color(ink),
                               style: StrokeStyle(lineWidth: weight * line.scale, lineCap: .round, lineJoin: .round))
            }
            if showsPen {
                let r = penRadius * line.scale
                let pen = Path(ellipseIn: CGRect(x: line.tip.x - r, y: line.tip.y - r, width: r * 2, height: r * 2))
                context.fill(pen, with: .color(paper))
                context.stroke(pen, with: .color(ink), lineWidth: 5 * line.scale)
            }
        }
        .background(paper)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay {
            if inverted { RoundedRectangle(cornerRadius: corner, style: .continuous).strokeBorder(.white, lineWidth: 2) }
        }
    }
}

/// 描いた速さで、線がのびていく様子を見せる。
struct Replay: View {
    let points: [Point]
    let duration: Double
    var weight: CGFloat = 10
    var inverted = false
    /// 値が変わると最初から見せる。
    var trigger = 0
    var onFinish: () -> Void = {}

    @State private var began = Date()
    @State private var finished = false

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: finished)) { timeline in
            let passed = timeline.date.timeIntervalSince(began) / max(duration, 0.1)
            Paper(points: points, fraction: finished ? 1 : min(max(passed, 0), 1), weight: weight, inverted: inverted)
        }
        .task(id: trigger) {
            began = Date()
            finished = false
            try? await Task.sleep(for: .seconds(duration + 0.05))
            guard !Task.isCancelled else { return }
            finished = true
            onFinish()
        }
    }
}

/// 指の動きを、まとめ送りされた分までもれなく拾う。
struct TouchPad: UIViewRepresentable {
    var onBegin: (CGPoint) -> Void
    var onMove: ([CGPoint]) -> Void
    var onEnd: () -> Void

    func makeUIView(context: Context) -> PadView {
        let view = PadView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        view.isAccessibilityElement = true
        view.accessibilityTraits = .allowsDirectInteraction
        view.accessibilityIdentifier = "pad"
        return view
    }

    func updateUIView(_ view: PadView, context: Context) {
        view.onBegin = onBegin
        view.onMove = onMove
        view.onEnd = onEnd
    }

    final class PadView: UIView {
        var onBegin: (CGPoint) -> Void = { _ in }
        var onMove: ([CGPoint]) -> Void = { _ in }
        var onEnd: () -> Void = {}

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            if let touch = touches.first { onBegin(touch.location(in: self)) }
        }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let touch = touches.first else { return }
            let all = event?.coalescedTouches(for: touch) ?? [touch]
            onMove(all.map { $0.location(in: self) })
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { onEnd() }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { onEnd() }
    }
}

/// 共有メニュー。SwiftUIの .sheet に入れると中身が出ないことがあるので、いちばん手前の画面から直接出す。
enum ShareMenu {
    @MainActor
    static func show(_ items: [Any]) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        guard var top = scene?.keyWindow?.rootViewController else { return }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        guard !(top is UIActivityViewController) else { return }
        let menu = UIActivityViewController(activityItems: items, applicationActivities: nil)
        menu.popoverPresentationController?.sourceView = top.view
        menu.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY, width: 0, height: 0)
        top.present(menu, animated: true)
    }
}
