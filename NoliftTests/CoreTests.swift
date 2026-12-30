import XCTest
@testable import Nolift

final class CoreTests: XCTestCase {
    /// デモ（JavaScript）と同じコースで、同じ動きをさせたら同じ結果になる
    func testSameCourseAsTheDemo() {
        XCTAssertEqual(stageTable.count, 50)
        for n in 1...50 {
            let run = Run(stage: n, height: 844), want = golden[n - 1]
            XCTAssertEqual(run.rows.count, want.rows, "ステージ\(n)")
            let sum = run.rows.reduce(0.0) { total, r in
                switch r.kind {
                case .spin: return total + r.y + r.x + r.length + r.speed + r.phase
                case .move: return total + r.y + r.x + r.gap + r.amp + r.speed + r.phase
                case .blocks: return total + r.y + r.x + r.gap + r.left + r.right
                case .gate, .tunnel: return total + r.y + r.x + r.gap
                }
            }
            XCTAssertEqual(sum, want.sum, accuracy: 0.001, "ステージ\(n)")
            XCTAssertEqual(run.goal, want.goal, accuracy: 0.001)
            XCTAssertEqual(run.dots.count, 3)
            XCTAssertEqual(run.dots.reduce(0) { $0 + $1.x + $1.y }, want.dots, accuracy: 0.001, "ステージ\(n)の丸")
            let steps = play(run)
            XCTAssertEqual(steps, want.steps, "ステージ\(n)")
            XCTAssertTrue(run.isClear, "ステージ\(n)が通れない")
            XCTAssertEqual(run.x, want.x, accuracy: 0.01)
            XCTAssertEqual(run.got, want.got)
            XCTAssertEqual(run.near, want.near)
        }
    }

    @discardableResult
    private func play(_ run: Run) -> Int {
        var n = 0
        while !run.isHit && !run.isClear && n < 6000 {
            run.step(1.0 / 60, x: run.x + (run.safeX() - run.x) * 0.16, top: run.height * 0.62)
            n += 1
        }
        return n
    }

    /// 画面の大きさや、なめらかさ（1秒のコマ数）が違っても、同じコースで通れる
    func testOtherPhones() {
        for n in [1, 15, 25, 35, 50] {
            for (height, fps) in [(693.0, 60.0), (932.0, 120.0)] {
                let run = Run(stage: n, height: height)
                XCTAssertEqual(run.goal, golden[n - 1].goal, accuracy: 0.001)
                var count = 0
                while !run.isHit && !run.isClear && count < 20_000 {
                    run.step(1 / fps, x: run.x + (run.safeX() - run.x) * min(1, 10 / fps), top: height * 0.62)
                    count += 1
                }
                XCTAssertTrue(run.isClear, "ステージ\(n) 高さ\(height)")
            }
        }
    }

    func testHitsWall() {
        let run = Run(stage: 1, height: 844)
        for _ in 0..<2000 where !run.isHit { run.step(1.0 / 60, x: 8, top: 520) }
        XCTAssertTrue(run.isHit)
        XCTAssertFalse(run.isClear)
    }

    func testProgress() throws {
        var p = Progress()
        for _ in 0..<7 { p.miss(after: 2) }
        XCTAssertEqual(p.slow, 1)
        p.miss(after: 2)
        XCTAssertEqual(p.slow, 0.9)
        p.settings.assist = false
        XCTAssertEqual(p.slow, 1)
        p.settings.assist = true
        for n in 1...50 {
            let run = Run(stage: n, height: 844)
            play(run)
            XCTAssertEqual(p.clear(run, after: 10), n == 50, "全クリアは最後の1回だけ")
            XCTAssertEqual(p.stage, n == 50 ? 50 : n + 1)
            let line = try XCTUnwrap(p.cleared[n]?.line)
            XCTAssertEqual(line.first?[1], 0)
            XCTAssertEqual(Double(line.last?[1] ?? 0), 1000, accuracy: 12)
            XCTAssertLessThan(line.count, 150)
        }
        XCTAssertEqual(p.misses, 8)
        XCTAssertEqual(p.finished, 516)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "nolift.test"))
        defaults.removePersistentDomain(forName: "nolift.test")
        let store = ProgressStore(defaults)
        XCTAssertEqual(store.load(), Progress())
        store.save(p)
        XCTAssertEqual(ProgressStore(defaults).load(), p)
        p.settings.sensitivity = 1.5
        p.reset()
        XCTAssertTrue(p.cleared.isEmpty)
        XCTAssertEqual(p.settings.sensitivity, 1.5, "設定は残す")
    }

    func testBrokenSaveStartsOver() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "nolift.broken"))
        defaults.set(Data("こわれた".utf8), forKey: "nolift.stages.v1")
        XCTAssertEqual(ProgressStore(defaults).load().stage, 1)
    }

    func testLanguages() {
        XCTAssertEqual(Set(Texts.codes), Set(Texts.table.keys))
        let keys = Set(Texts.table["ja"]!.keys)
        for code in Texts.codes { XCTAssertEqual(Set(Texts.table[code]!.keys), keys, code) }
        for (device, want) in [("ja-JP", "ja"), ("en-GB", "en"), ("ko-KR", "ko"), ("zh-Hans-CN", "zh-Hans"), ("zh-Hant-TW", "zh-Hant"),
                               ("zh-HK", "zh-Hant"), ("es-MX", "es"), ("fr-CA", "fr"), ("de-AT", "de"), ("pt-BR", "pt"), ("it-IT", "en")] {
            XCTAssertEqual(Texts.pick([device]), want, device)
        }
        XCTAssertEqual(Texts.pick(["it-IT", "fr-FR"]), "fr")
        XCTAssertEqual(Texts(setting: "ko", preferred: ["ja-JP"]).code, "ko")
        XCTAssertEqual(Texts(setting: "ja")("miss", ["n": 3, "m": 5]), "ステージ 3 ・ ミス 5回")
        XCTAssertEqual(Texts(setting: "ja").duration(5400), "1時間30分")
    }

    @MainActor
    func testTouchFlow() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "nolift.flow"))
        defaults.removePersistentDomain(forName: "nolift.flow")
        let game = Game(store: ProgressStore(defaults))
        game.settings.sound = false
        game.settings.sensitivity = 1.5
        XCTAssertTrue(game.touchDown(Spot(x: 235, y: 700), lift: 78))
        XCTAssertEqual(game.mode, .playing)
        XCTAssertEqual(game.run.x, 255, accuracy: 0.001, "感度1.5倍")
        XCTAssertEqual(game.run.top, 622, accuracy: 0.001, "線は指の少し上")
        XCTAssertFalse(game.touchDown(Spot(x: 100, y: 700), lift: 78), "2本目の指では始まらない")
        game.touchUp()
        XCTAssertEqual(game.mode, .ending)
        XCTAssertEqual(game.progress.misses, 1)
        XCTAssertTrue(game.result.lifted)
    }
}
