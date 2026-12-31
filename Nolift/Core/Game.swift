import Foundation
import Observation
import UIKit

/// ゲーム全体の流れ。指の動きを受けとり、1回の挑戦（Run）を進める。
@MainActor
@Observable
final class Game {
    enum Mode: Equatable { case title, playing, ending, over, clear }
    struct Result: Equatable {
        var stage = 1
        var lifted = false
        var left = 100
        var misses = 0
        var slowed = false
        var dots = 0
        var line: [[Int]] = []
    }

    private(set) var mode: Mode = .title
    private(set) var result = Result()
    private(set) var progress: Progress
    var showsFinale = false

    @ObservationIgnored private(set) var run: Run
    @ObservationIgnored private(set) var trace: [Spot] = []
    @ObservationIgnored private(set) var marks: [Spot] = []
    @ObservationIgnored private(set) var endedAt = -10.0
    @ObservationIgnored let sound = Sound()
    @ObservationIgnored let haptics = Haptics()
    @ObservationIgnored let ranking = Ranking()
    @ObservationIgnored private let store: ProgressStore
    @ObservationIgnored private var height = 844.0
    @ObservationIgnored private var startedAt = 0.0
    @ObservationIgnored private var finger = Spot(x: 195, y: 520)
    /// 自動テスト用：指を置いているあいだ、線を安全な所へ動かす
    @ObservationIgnored var autopilot = false

    init(store: ProgressStore) {
        self.store = store
        let saved = store.load()
        progress = saved
        run = Run(stage: saved.stage, height: 844)
        apply()
    }

    var t: Texts { Texts(setting: progress.settings.language) }
    var isCalm: Bool { progress.settings.calm ?? UIAccessibility.isReduceMotionEnabled }
    var isInverted: Bool { run.stage % 10 == 0 }
    private var now: Double { ProcessInfo.processInfo.systemUptime }

    var settings: Settings {
        get { progress.settings }
        set {
            progress.settings = newValue
            apply()
            store.save(progress)
        }
    }

    private func apply() {
        sound.set(on: progress.settings.sound)
        haptics.level = progress.settings.haptics
    }

    /// 画面の縦の長さ（横を390とした時）
    func resize(_ value: Double) {
        guard abs(value - height) > 0.5 else { return }
        height = value
        if mode == .title { demo() }
    }

    private func demo() { run = Run(stage: progress.stage, height: height) }

    // MARK: 指

    /// p は横を390とした時の位置。lift は指と線のあいだ
    private func aim(_ p: Spot, lift: Double) {
        let middle = Run.width / 2
        finger = Spot(x: clamp(middle + (p.x - middle) * progress.settings.sensitivity, 8, Run.width - 8),
                      y: clamp(p.y - lift, height * 0.2, height - 24))
    }

    func touchDown(_ p: Spot, lift: Double) -> Bool {
        let wait = mode == .clear ? 0.8 : mode == .over ? 0.55 : 0
        guard mode == .title || mode == .over || mode == .clear, !showsFinale, now - endedAt > wait else { return false }
        aim(p, lift: lift)
        run = Run(stage: progress.stage, height: height, slow: progress.slow)
        run.x = finger.x
        run.top = finger.y
        startedAt = now
        mode = .playing
        sound.prepare()
        sound.begin()
        haptics.begin()
        return true
    }

    func touchMove(_ p: Spot, lift: Double) { if mode == .playing { aim(p, lift: lift) } }
    func touchUp() { if mode == .playing { fail(lifted: true) } }

    // MARK: 1コマ

    /// 進めて、このコマで起きたことを返す
    func tick(_ dt: Double) -> [Run.Event] {
        switch mode {
        case .title:
            run.step(dt, x: run.x + clamp((run.safeX() - run.x) * min(1, dt * 10), -900 * dt, 900 * dt), top: height * 0.62)
            if run.isHit || run.isClear { demo() }
            return []
        case .playing:
            if autopilot { finger.x = run.x + (run.safeX() - run.x) * min(1, dt * 10) }
            run.step(dt, x: finger.x, top: finger.y)
            for event in run.events {
                switch event {
                case .pass(let n):
                    sound.pass(n)
                    haptics.pass()
                case .near:
                    sound.near()
                    haptics.near()
                case .dot:
                    sound.dot()
                    haptics.dot()
                }
            }
            let events = run.events
            if run.isHit { fail(lifted: false) } else if run.isClear { win() }
            return events
        case .ending, .over, .clear:
            return []
        }
    }

    private func fail(lifted: Bool) {
        endedAt = now
        progress.miss(after: endedAt - startedAt)
        store.save(progress)
        marks = Array((marks + [run.tip]).suffix(10))
        trace = run.line
        sound.hit()
        haptics.miss()
        mode = .ending
        result = Result(stage: run.stage, lifted: lifted, left: max(1, Int(((1 - run.progress) * 100).rounded())),
                        misses: progress.streak[run.stage] ?? 0, slowed: progress.slow < 1)
        settle(.over, after: 0.4)
    }

    private func win() {
        endedAt = now
        let first = progress.clear(run, after: endedAt - startedAt)
        store.save(progress)
        ranking.submit(progress)
        sound.clear()
        haptics.clear()
        marks = []
        trace = []
        mode = .ending
        result = Result(stage: run.stage, dots: run.got, line: progress.cleared[run.stage]?.line ?? [])
        settle(.clear, after: isCalm ? 0.06 : 0.43, finale: first)
    }

    private func settle(_ next: Mode, after seconds: Double, finale: Bool = false) {
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            guard mode == .ending else { return }
            mode = next
            guard finale else { return }
            showsFinale = true
        }
    }

    // MARK: 一覧と設定

    func goTitle() {
        guard mode != .playing, mode != .ending else { return }
        marks = []
        trace = []
        demo()
        mode = .title
    }

    func choose(_ stage: Int) {
        guard progress.cleared[stage] != nil || stage == progress.frontier else { return }
        progress.stage = stage
        store.save(progress)
        goTitle()
    }

    func reset() {
        progress.reset()
        store.save(progress)
        goTitle()
    }

    /// 自動テスト用：最後の手前まで進んだことにする
    func fillForTest() {
        for n in 1..<Run.last {
            let run = Run(stage: n, height: 844)
            let line = [[195, 0]] + run.rows.flatMap { row -> [[Int]] in
                let y = row.y / run.goal * 1000
                return [[Int(row.x), Int(y - 12)], [Int(row.x), Int(y + 12)]]
            }
            progress.cleared[n] = Cleared(dots: n % 4, line: line)
            progress.seconds += 80
        }
        progress.stage = Run.last
        goTitle()
    }
}
