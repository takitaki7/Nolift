import Foundation

enum Language: String, Codable {
    case ja, en

    static var device: Language {
        (Locale.preferredLanguages.first ?? "ja").lowercased().hasPrefix("ja") ? .ja : .en
    }
    var other: Language { self == .ja ? .en : .ja }
    private func pick(_ ja: String, _ en: String) -> String { self == .ja ? ja : en }

    var switchLabel: String { pick("English", "日本語") }
    var lead: String { pick("一本の線で描いて、友だちに送る。\n当てた人が、線のつづきを描く。", "Draw it in one line. Send it to a friend.\nIf they guess it, they draw the next line.") }
    var sampleQuestion: String { pick("サンプル：これ、なんだ？", "Sample: what is this?") }
    var start: String { pick("線を描いて送る", "Draw a line and send it") }
    var trySample: String { pick("サンプルを当ててみる", "Guess a sample") }
    var paste: String { pick("届いたリンクをコピーして、ここで貼る", "Copy a link you got, then paste it here") }
    var album: String { pick("これまでの線", "Your lines") }
    var privacy: String { pick("プライバシー", "Privacy") }
    var delete: String { pick("この記録を消す", "Delete this record") }
    var back: String { pick("もどる", "Back") }
    var home: String { pick("ホームへ", "Home") }
    var which: String { pick("どれを描く？", "What will you draw?") }
    var shuffle: String { pick("ほかのお題にする", "Show other words") }
    var daily: String { pick("きょうのお題", "Today's word") }
    var levels: [String] { self == .ja ? ["かんたん", "ふつう", "むずかしい"] : ["Easy", "Medium", "Hard"] }
    var noteNew: String { pick("12秒、指をはなしたらおしまい。", "You have 12 seconds. Lift your finger and it's over.") }
    var noteContinue: String { pick("友だちの線が終わった場所から、つづきを描くよ。", "Start where your friend's line ended.") }
    var touchToStart: String { pick("紙にふれたらスタート", "Touch the paper to start") }
    var startAtCircle: String { pick("丸からスタート", "Start from the circle") }
    var tooFar: String { pick("丸から描きはじめてね", "Start from the circle") }
    var tooShort: String { pick("線が短すぎたみたい。もう一回！", "That line was too short. Try again!") }
    var nickname: String { pick("あなたのニックネーム", "Your nickname") }
    var nicknameExample: String { pick("例：ゆい", "e.g. Yui") }
    var nicknameHelp: String { pick("リンクを開いた友だちに見えるよ。空欄でもOK。", "Friends who open the link will see this. Optional.") }
    var send: String { pick("リンクで送る（つづきを描き合う）", "Send link (to draw back and forth)") }
    var sendFilm: String { pick("動画で送る", "Send as a video") }
    var makingFilm: String { pick("動画を作っています…", "Making your video…") }
    var filmHelp: String { pick("線が動く動画だよ。答えは入らないよ。", "Your line, drawn on video. The answer stays hidden.") }
    var filmQuestion: String { pick("この線、なんだ？", "What is this line?") }
    func letters(_ count: Int) -> String { pick("\(count)文字", "\(count) letters") }
    var redo: String { pick("描きなおす", "Draw again") }
    var leak: String { pick("ニックネームに答えが入っているよ。このまま送るなら、もう一度押してね", "Your nickname contains the answer. Tap again to send it anyway.") }
    var again: String { pick("もう一回見る", "Watch again") }
    var giveUp: String { pick("ギブアップ", "Give up") }
    var sampleLine: String { pick("サンプルの線", "Sample line") }
    var friend: String { pick("友だち", "Friend") }
    var me: String { pick("自分", "Me") }
    var wrong: String { pick("ちがうみたい！", "Not quite!") }
    var answerWas: String { pick("こたえは…", "The answer was…") }
    var yourTurn: String { pick("次はきみの番。友だちに当ててもらおう。", "Your turn. See if a friend can guess yours.") }
    var continueNote: String { pick("線のつづきを描いて、送り返そう。", "Draw the next line and send it back.") }
    var drawOwn: String { pick("自分の線を描く", "Draw my own line") }
    var broken: String { pick("リンクが見つからないか、途中で切れているみたい。もう一度コピーしてね", "No Nolift link found, or it's cut off. Copy it again.") }
    var paper: String { pick("ここに一筆で描く", "Draw here in one line") }
    var drawingLabel: String { pick("一筆書きの絵", "One-line drawing") }

    func seconds(_ value: Double) -> String { String(format: "%.1f", value) + pick("秒", "s") }
    func drawTitle(_ word: String) -> String { pick("「\(word)」を一筆で", "Draw \(word) in one line") }
    func quoted(_ word: String) -> String { pick("「\(word)」", word) }
    func from(_ name: String) -> String { pick("\(name)の線", "\(name)'s line") }
    func reply(to name: String) -> String { pick("\(name)に描いて返す", "Draw back to \(name)") }
    func correct(_ time: String) -> String { pick("正解！ \(time)", "Correct! \(time)") }
    func newsSolved(_ word: String, _ time: String) -> String { pick("きみの「\(word)」は\(time)で当てたよ！", "Your \(word) was guessed in \(time)!") }
    func newsGaveUp(_ word: String) -> String { pick("きみの「\(word)」は当てられなかった…", "Nobody guessed your \(word)…") }
    func shareText(_ count: Int) -> String { pick("この線、なんだ？（\(count)文字）\n当てたらつづきを描いて！ #nolift", "What did I draw? (\(count) letters)\nGuess it, then draw the next line! #nolift") }
    func slot(_ index: Int, _ letter: String?) -> String {
        if let letter { return pick("\(index)文字目 \(letter) を消す", "Letter \(index), remove \(letter)") }
        return pick("\(index)文字目 空き", "Letter \(index), empty")
    }
}
