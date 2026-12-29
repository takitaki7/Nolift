import Foundation
import Observation

enum Screen: Hashable {
    case home
    case pick(previous: Drawing?)
    case draw(word: Int, previous: Drawing?)
    case send(Drawing, previous: Drawing?, saved: Bool)
    case guess(Drawing, code: String?)
    case result(Drawing, solved: Bool, time: Int)
}

@Observable
final class Game {
    let store: Store
    var screen: Screen = .home
    var notice = ""
    private var nextSample = 0

    init(store: Store) { self.store = store }

    var language: Language {
        get { store.language }
        set { store.language = newValue }
    }

    func text(_ word: Int) -> String { Words.text(word, language) }

    func goHome() {
        notice = ""
        screen = .home
    }

    /// 届いたリンク（文章ごとでもよい）を開く。
    @discardableResult
    func open(_ text: String) -> Bool {
        guard let (code, drawing) = LinkCodec.unpack(text) else {
            // ホームのリンクだけを開いたときは、何も言わずホームへ
            screen = .home
            let isPlainHome = text.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix(LinkCodec.home.absoluteString) && !text.contains("s-")
            notice = isPlainHome ? "" : language.broken
            return false
        }
        notice = ""
        if let record = store.record(for: code) { show(record) } else { screen = .guess(drawing, code: code) }
        return true
    }

    func show(_ record: Record) {
        guard let (_, drawing) = LinkCodec.unpack(record.code) else { return }
        screen = record.isMine
            ? .send(drawing, previous: nil, saved: true)
            : .result(drawing, solved: record.solved, time: record.time)
    }

    func playSample() {
        let sample = Samples.all[nextSample % Samples.all.count]
        nextSample += 1
        screen = .guess(sample, code: nil)
    }

    func finishDrawing(_ points: [Point], word: Int, milliseconds: Double, previous: Drawing?) {
        let drawing = Drawing(word: word, points: Line.squeeze(points), milliseconds: milliseconds,
                              chain: (previous?.chain ?? 0) + 1, previousWord: previous?.word,
                              previousTime: previous?.previousTime ?? 0, name: store.name)
        screen = .send(drawing, previous: previous, saved: false)
    }

    func finishGuess(_ drawing: Drawing, code: String?, solved: Bool, seconds: Double) {
        let time = solved ? min(max(Int((seconds * 10).rounded()), 1), 3800) : Drawing.gaveUp
        if let code { store.add(Record(code: code, isMine: false, solved: solved, time: time)) }
        screen = .result(drawing, solved: solved, time: time)
    }

    /// 返事を描くとき、previousTime に「当てるのにかかった時間」を入れて渡す。
    func reply(to drawing: Drawing, time: Int) {
        guard !drawing.isSample else {
            screen = .pick(previous: nil)
            return
        }
        var previous = drawing
        previous.previousTime = time
        screen = .pick(previous: previous)
    }

    func nameLeaksAnswer(_ name: String, word: Int) -> Bool {
        func flat(_ s: String) -> String {
            s.precomposedStringWithCompatibilityMapping.lowercased().filter { !$0.isWhitespace }
        }
        let w = Words.all[word]
        return flat(name).contains(flat(w.ja)) || flat(name).contains(flat(w.en))
    }

    /// 動画で送った線も「これまでの線」に残す。
    func remember(_ drawing: Drawing) { _ = link(for: drawing, name: store.name) }

    /// 送るリンクを作って記録する。
    func link(for drawing: Drawing, name: String) -> URL {
        var out = drawing
        out.name = LinkCodec.fit(name)
        store.name = out.name
        let code = LinkCodec.pack(out)
        store.add(Record(code: code, isMine: true))
        return LinkCodec.url(for: code)
    }
}
