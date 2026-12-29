import AVFoundation
import XCTest
@testable import Nolift

final class CoreTests: XCTestCase {
    private func points(_ text: String) -> [Point] {
        text.split(separator: " ").map { pair in
            let v = pair.split(separator: ",").compactMap { Double($0) }
            return Point(x: v[0], y: v[1])
        }
    }

    // MARK: Web版との互換

    func testReadsLinksMadeByTheWebVersion() throws {
        for g in Golden.all {
            let (code, d) = try XCTUnwrap(LinkCodec.unpack("見て！ https://nolift.pages.dev/#\(g.code) よろしく"))
            XCTAssertEqual(code, g.code)
            XCTAssertEqual(d.word, g.word)
            XCTAssertEqual(d.points, points(g.points))
            XCTAssertEqual(d.milliseconds, (g.milliseconds / 100).rounded() * 100)
            XCTAssertEqual(d.chain, g.chain)
            XCTAssertEqual(d.previousWord, g.previousWord)
            XCTAssertEqual(d.previousTime, g.previousTime)
            XCTAssertEqual(d.name, g.name)
        }
    }

    func testMakesExactlyTheSameLinksAsTheWebVersion() {
        for g in Golden.all {
            let d = Drawing(word: g.word, points: points(g.points), milliseconds: g.milliseconds, chain: g.chain,
                            previousWord: g.previousWord, previousTime: g.previousTime, name: g.name)
            XCTAssertEqual(LinkCodec.pack(d), g.code)
        }
    }

    func testSimplifiesLinesTheSameWay() {
        for g in Golden.all { XCTAssertEqual(Line.squeeze(points(g.raw)), points(g.points)) }
    }

    func testSamplesMatch() {
        XCTAssertEqual(Samples.all.count, Golden.samples.count)
        for (mine, web) in zip(Samples.all, Golden.samples) {
            XCTAssertEqual(mine.word, web.word)
            XCTAssertEqual(mine.points, points(web.points))
        }
    }

    // MARK: 壊れたリンク

    func testEveryOneCharacterChangeIsRejected() {
        let code = Golden.all[2].code
        let characters = Array(code)
        for i in 2..<characters.count {
            var broken = characters
            broken[i] = characters[i] == "A" ? "B" : "A"
            XCTAssertNil(LinkCodec.unpack(String(broken)), "\(i)文字目")
        }
    }

    func testGarbageNeverCrashes() {
        let letters = Array("0123456789abcXYZ")
        for _ in 0..<5000 {
            let body = String((0..<Int.random(in: 0...400)).map { _ in letters.randomElement()! })
            _ = LinkCodec.unpack("s-" + body)
        }
        XCTAssertNil(LinkCodec.unpack(""))
        XCTAssertNil(LinkCodec.unpack("https://nolift.pages.dev/"))
    }

    func testLongNamesAreCutWithoutBreakingEmoji() {
        let name = LinkCodec.fit(String(repeating: "あ", count: 39) + "🍜")
        XCTAssertEqual(name, String(repeating: "あ", count: 39))
        XCTAssertLessThanOrEqual(LinkCodec.fit(String(repeating: "🍣", count: 60)).utf16.count, 40)
    }

    // MARK: お題とタイル

    func testWords() {
        XCTAssertEqual(Words.all.count, 377)
        XCTAssertEqual(Set(Words.all.map(\.ja)).count, 377)
        XCTAssertEqual(Set(Words.all.map(\.en)).count, 377)
        for level in 0...2 { XCTAssertGreaterThan(Words.all.filter { $0.level == level }.count, 50) }
    }

    func testTilesAlwaysHoldTheAnswerAndNeverSpellIt() {
        for word in Words.all.flatMap({ [$0.ja, $0.en] }) {
            for _ in 0..<5 {
                var tiles = Words.tiles(for: word)
                XCTAssertFalse(tiles.joined().contains(word), word)
                XCTAssertEqual(tiles.count, word.count > 7 ? 15 : 10)
                for letter in word.map({ String($0) }) {
                    guard let i = tiles.firstIndex(of: letter) else { return XCTFail("\(word) に \(letter) がない") }
                    tiles.remove(at: i)
                }
            }
        }
    }

    func testDailyWordMatchesTheWebVersion() {
        var tokyo = Calendar(identifier: .gregorian)
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        // Web版：floor(UTC(年,月,日) / 1日) * 37 % 377
        let date = tokyo.date(from: DateComponents(year: 2027, month: 1, day: 8, hour: 0, minute: 5))!
        XCTAssertEqual(Words.daily(on: date, calendar: tokyo), 20_826 * 37 % 377)
        let newYear = [(12, 31, "カウントダウン"), (1, 1, "はつひので"), (1, 2, "はつゆめ"), (1, 3, "おみくじ"),
                       (1, 4, "たこあげ"), (1, 5, "ししまい"), (1, 6, "かがみもち"), (1, 7, "こま")]
        for (month, day, word) in newYear {
            let date = tokyo.date(from: DateComponents(year: 2027, month: month, day: day, hour: 12))!
            XCTAssertEqual(Words.all[Words.daily(on: date, calendar: tokyo)].ja, word)
        }
        XCTAssertEqual(Set(Words.choices(excluding: [])).count, 4)
    }

    // MARK: 遊びの流れ

    private func freshGame() -> Game {
        let name = "test." + UUID().uuidString
        return Game(store: Store(defaults: UserDefaults(suiteName: name)!))
    }

    func testWholeRound() throws {
        let yui = freshGame()
        let ken = freshGame()
        yui.finishDrawing([Point(x: 10, y: 10), Point(x: 300, y: 200), Point(x: 100, y: 400)], word: 5, milliseconds: 4000, previous: nil)
        guard case .send(let first, _, false) = yui.screen else { return XCTFail("送る画面にならない") }
        let url = yui.link(for: first, name: "ゆい")

        XCTAssertTrue(ken.open(url.absoluteString))
        guard case .guess(let received, let code) = ken.screen else { return XCTFail("クイズが始まらない") }
        XCTAssertEqual(received.name, "ゆい")
        ken.finishGuess(received, code: code, solved: true, seconds: 4.23)
        guard case .result(let solved, true, let time) = ken.screen else { return XCTFail("正解にならない") }
        XCTAssertEqual(time, 42)

        ken.reply(to: solved, time: time)
        guard case .draw(_, let previous?) = ken.screen else { return XCTFail("つづきを描けない") }
        ken.finishDrawing([previous.points.last!, Point(x: 400, y: 50)], word: 7, milliseconds: 3000, previous: previous)
        guard case .send(let second, _, _) = ken.screen else { return XCTFail("返事を送れない") }
        let back = try XCTUnwrap(LinkCodec.unpack(ken.link(for: second, name: "けん").absoluteString)).drawing
        XCTAssertEqual(back.points.first, first.points.last, "線がつながっていない")
        XCTAssertEqual(back.previousWord, 5)
        XCTAssertEqual(back.previousTime, 42)
        XCTAssertEqual(ken.store.records.count, 2)
    }

    func testOwnLinkDoesNotBecomeAQuiz() {
        let game = freshGame()
        let url = game.link(for: Samples.all[0], name: "")
        game.open(url.absoluteString)
        guard case .send(_, _, true) = game.screen else { return XCTFail("自分の絵がクイズになった") }
    }

    func testAnswerInNicknameIsNoticed() {
        let game = freshGame()
        XCTAssertTrue(game.nameLeaksAnswer("ﾄﾞﾗｲﾔｰ", word: 70))
        XCTAssertTrue(game.nameLeaksAnswer("dry er", word: 70))
        XCTAssertFalse(game.nameLeaksAnswer("ゆい", word: 70))
    }

    func testRecordsSurviveRelaunch() {
        let defaults = UserDefaults(suiteName: "test." + UUID().uuidString)!
        let store = Store(defaults: defaults)
        store.name = "ゆい"
        store.add(Record(code: Golden.all[0].code, isMine: true))
        let reopened = Store(defaults: defaults)
        XCTAssertEqual(reopened.name, "ゆい")
        XCTAssertEqual(reopened.records.count, 1)
    }

    func testBrokenLinkShowsANotice() {
        let game = freshGame()
        XCTAssertFalse(game.open("https://nolift.pages.dev/#s-abc"))
        XCTAssertFalse(game.notice.isEmpty)
        game.open("https://nolift.pages.dev/")
        XCTAssertTrue(game.notice.isEmpty)
    }

    func testFilmIsAPlayableVideo() async throws {
        for (name, language, drawing) in [("film-ja", Language.ja, Samples.all[1]), ("film-en", Language.en, Samples.all[2])] {
            let count = Words.text(drawing.word, language).count
            let url = try await Film.make(points: drawing.points, milliseconds: drawing.milliseconds, letters: count, language: language)
            let asset = AVURLAsset(url: url)
            let track = try await asset.loadTracks(withMediaType: .video).first
            let size = try await XCTUnwrap(track).load(.naturalSize)
            XCTAssertEqual(size, Film.size)
            let seconds = try await asset.load(.duration).seconds
            XCTAssertEqual(seconds, 6.3, accuracy: 0.05)
            let file = XCTAttachment(contentsOfFile: url)
            file.name = name + ".mp4"
            file.lifetime = .keepAlways
            add(file)
            Film.remove(url)
            XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        }
    }

    func testFilmTiming() {
        XCTAssertEqual(Film.Timing(milliseconds: 100).line, 1.6)
        XCTAssertEqual(Film.Timing(milliseconds: 12_000).line, 4)
        let timing = Film.Timing(milliseconds: 2000)
        XCTAssertEqual(timing.fraction(at: 0), 0)
        XCTAssertEqual(timing.fraction(at: 1.5), 0.5, accuracy: 0.001)
        XCTAssertEqual(timing.fraction(at: 4), 1)
    }

    func testFilmedLineIsRemembered() {
        let game = freshGame()
        game.remember(Samples.all[0])
        XCTAssertEqual(game.store.records.count, 1)
    }
}
