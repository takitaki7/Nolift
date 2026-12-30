import SwiftUI
import UIKit

struct GameSurface: UIViewRepresentable {
    let game: Game
    func makeUIView(context: Context) -> GameView { GameView(game: game) }
    func updateUIView(_ view: GameView, context: Context) {}
    static func dismantleUIView(_ view: GameView, coordinator: ()) { view.stop() }
}

/// ゲームの画面。指を受けとり、1コマごとに形を描きなおす。
final class GameView: UIView {
    private let game: Game
    private var link: CADisplayLink?
    private var lastTime = 0.0
    private var touch: UITouch?
    private var shake = 0.0

    private let stage = CALayer()
    private let ghost = CAShapeLayer(), crosses = CAShapeLayer(), goal = CAShapeLayer()
    private let walls = CAShapeLayer(), bars = CAShapeLayer(), dots = CAShapeLayer()
    private let line = CAShapeLayer(), pen = CAShapeLayer(), burst = CAShapeLayer(), wipe = CAShapeLayer()
    private let track = CALayer(), fill = CALayer()
    private let number = UILabel(), goalLabel = UILabel()

    init(game: Game) {
        self.game = game
        super.init(frame: .zero)
        isMultipleTouchEnabled = false
        backgroundColor = .black
        clipsToBounds = true
        isAccessibilityElement = true
        accessibilityIdentifier = "pad"
        accessibilityLabel = "Nolift"
        accessibilityTraits = .allowsDirectInteraction
        layer.addSublayer(stage)
        for shape in [ghost, crosses, goal, walls, bars, dots, line, pen, burst] {
            shape.fillColor = nil
            shape.lineCap = .round
            shape.lineJoin = .round
            stage.addSublayer(shape)
        }
        ghost.lineWidth = 5
        ghost.opacity = 0.3
        crosses.lineWidth = 4
        crosses.opacity = 0.6
        bars.lineWidth = 22
        dots.lineWidth = 4
        line.lineWidth = 8
        pen.lineWidth = 5
        goalLabel.font = .systemFont(ofSize: 26, weight: .bold)
        goalLabel.textAlignment = .center
        addSubview(goalLabel)
        number.font = .monospacedDigitSystemFont(ofSize: 17, weight: .bold)
        addSubview(number)
        layer.addSublayer(track)
        layer.addSublayer(fill)
        track.cornerRadius = 3
        fill.cornerRadius = 3
        wipe.fillColor = UIColor.white.cgColor
        layer.addSublayer(wipe)
    }

    required init?(coder: NSCoder) { fatalError("使わない") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { return stop() }
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(frame(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    private var unit: CGFloat { max(bounds.width, 1) / Run.width }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0 else { return }
        game.resize(bounds.height / unit)
        stage.anchorPoint = .zero
        stage.position = .zero
        stage.bounds = CGRect(origin: .zero, size: bounds.size)
        for shape in stage.sublayers ?? [] { shape.contentsScale = traitCollection.displayScale }
    }

    // MARK: 指

    private func spot(_ touch: UITouch) -> Spot {
        let p = touch.location(in: self)
        return Spot(x: p.x / unit, y: p.y / unit)
    }
    private var lift: Double { game.progress.settings.distance / unit }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard touch == nil, let first = touches.first, game.touchDown(spot(first), lift: lift) else { return }
        touch = first
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch, touches.contains(touch) { game.touchMove(spot(touch), lift: lift) }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { end(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { end(touches) }
    private func end(_ touches: Set<UITouch>) {
        guard let touch, touches.contains(touch) else { return }
        self.touch = nil
        game.touchUp()
    }

    // MARK: 1コマ

    @objc private func frame(_ link: CADisplayLink) {
        let now = link.timestamp, dt = min(max(now - lastTime, 0), 0.034)
        lastTime = now
        let before = game.mode
        let events = game.tick(dt)
        if before == .playing, game.mode == .ending, !game.run.isClear, !game.isCalm { shake = 1 }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        draw(now, dt)
        CATransaction.commit()
        for event in events {
            switch event {
            case .near(let p): pop(game.t("close"), at: p)
            case .dot(let p): pop("\(game.run.got)/3", at: p)
            case .pass: break
            }
        }
    }

    private func draw(_ now: Double, _ dt: Double) {
        let run = game.run, inverted = game.isInverted
        let ink = inverted ? UIColor.black : .white, paper = inverted ? UIColor.white : .black
        if backgroundColor != paper { backgroundColor = paper }
        shake = max(0, shake - dt * 3.4)
        var place = CGAffineTransform(scaleX: unit, y: unit)
        if shake > 0 { place = place.concatenating(CGAffineTransform(translationX: sin(now * 71) * 9 * shake, y: cos(now * 91) * 6 * shake)) }
        stage.setAffineTransform(place)
        func y(_ world: Double) -> Double { run.height - (world - run.scroll) }
        let low = run.scroll - 40, high = run.scroll + run.height + 40

        let solid = CGMutablePath(), round = CGMutablePath(), ring = CGMutablePath(), flag = CGMutablePath()
        for row in run.rows where row.y + 120 > low && row.y - 120 < high {
            for wall in row.walls(at: run.time) {
                switch wall {
                case let .rect(a, b, w, h):
                    guard w > 1 else { continue }
                    let corner = min(11, h / 2, w / 2)
                    solid.addRoundedRect(in: CGRect(x: a, y: y(b + h), width: w, height: h), cornerWidth: corner, cornerHeight: corner)
                case let .bar(a, b, c, d, _):
                    round.move(to: CGPoint(x: a, y: y(b)))
                    round.addLine(to: CGPoint(x: c, y: y(d)))
                }
            }
        }
        for dot in run.dots where !dot.got && dot.y > low && dot.y < high {
            let r = 9 + sin(now * 5.5) * 1.5
            ring.addEllipse(in: CGRect(x: dot.x - r, y: y(dot.y) - r, width: r * 2, height: r * 2))
        }
        let goalY = y(run.goal), showsGoal = goalY > -80 && goalY < run.height + 40
        if showsGoal {
            for i in 0..<13 { for j in 0..<2 where (i + j) % 2 == 1 { flag.addRect(CGRect(x: Double(i) * 30, y: goalY - 30 + Double(j) * 15, width: 30, height: 15)) } }
        }
        walls.path = solid
        walls.fillColor = ink.cgColor
        bars.path = round
        dots.path = ring
        goal.path = flag
        goal.fillColor = ink.cgColor
        goalLabel.isHidden = !showsGoal
        if showsGoal {
            goalLabel.text = game.t("goal")
            goalLabel.textColor = ink
            goalLabel.frame = CGRect(x: 0, y: (goalY - 76) * unit, width: bounds.width, height: 34)
        }

        let path = CGMutablePath()
        path.move(to: CGPoint(x: run.x, y: run.top))
        for p in run.line.reversed() {
            path.addLine(to: CGPoint(x: p.x, y: y(p.y)))
            if p.y < low { break }
        }
        line.path = path
        pen.path = CGPath(ellipseIn: CGRect(x: run.x - 10, y: run.top - 10, width: 20, height: 20), transform: nil)
        pen.fillColor = paper.cgColor

        let playing = game.mode == .playing || (game.mode == .ending && !run.isClear)
        let old = CGMutablePath(), cross = CGMutablePath()
        if playing {
            var on = false
            for p in game.trace {
                guard p.y > low, p.y < high else {
                    on = false
                    continue
                }
                let point = CGPoint(x: p.x, y: y(p.y))
                if on { old.addLine(to: point) } else { old.move(to: point) }
                on = true
            }
            for m in game.marks where m.y > low && m.y < high {
                for s in [-8.0, 8.0] {
                    cross.move(to: CGPoint(x: m.x - 8, y: y(m.y) - s))
                    cross.addLine(to: CGPoint(x: m.x + 8, y: y(m.y) + s))
                }
            }
        }
        ghost.path = old
        crosses.path = cross

        let since = ProcessInfo.processInfo.systemUptime - game.endedAt
        if game.mode == .ending, !run.isClear {
            let p = clamp(since / 0.4, 0, 1), r = 12 + p * 90
            burst.path = CGPath(ellipseIn: CGRect(x: run.x - r, y: run.top - r, width: r * 2, height: r * 2), transform: nil)
            burst.lineWidth = 4 * (1 - p) + 0.1
        } else {
            burst.path = nil
        }
        if game.mode == .ending, run.isClear {
            let p = game.isCalm ? 1 : clamp(since / 0.42, 0, 1), r = p * p * (run.height + Run.width) * unit
            wipe.path = CGPath(ellipseIn: CGRect(x: run.x * unit - r, y: run.top * unit - r, width: r * 2, height: r * 2), transform: nil)
        } else {
            wipe.path = nil
        }
        for shape in [ghost, crosses, bars, dots, line, pen, burst] { shape.strokeColor = ink.cgColor }

        number.isHidden = !playing
        track.isHidden = !playing
        fill.isHidden = !playing
        if playing {
            let top = safeAreaInsets.top + 10, left: CGFloat = 24 + 34
            number.text = "\(run.stage)"
            number.textColor = ink
            number.frame = CGRect(x: 24, y: top, width: 30, height: 22)
            let width = bounds.width - left - 24
            track.frame = CGRect(x: left, y: top + 8, width: width, height: 6)
            track.backgroundColor = ink.withAlphaComponent(0.25).cgColor
            fill.frame = CGRect(x: left, y: top + 8, width: max(6, width * run.progress), height: 6)
            fill.backgroundColor = ink.cgColor
        }
    }

    private func pop(_ text: String, at p: Spot) {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 19, weight: .bold)
        label.textColor = game.isInverted ? .black : .white
        label.sizeToFit()
        let half = label.bounds.width / 2 + 12, run = game.run
        label.center = CGPoint(x: min(max(p.x * unit, half), bounds.width - half), y: (run.height - (p.y - run.scroll)) * unit - 34)
        addSubview(label)
        UIView.animate(withDuration: 0.8, delay: 0, options: .curveEaseOut) {
            label.center.y -= self.game.isCalm ? 0 : 26
            label.alpha = 0
        } completion: { _ in label.removeFromSuperview() }
    }
}
