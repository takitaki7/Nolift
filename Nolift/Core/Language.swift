import Foundation

enum Language: String, Codable {
    case ja, en

    static var device: Language {
        (Locale.preferredLanguages.first ?? "ja").lowercased().hasPrefix("ja") ? .ja : .en
    }
    private func pick(_ ja: String, _ en: String) -> String { self == .ja ? ja : en }

    var tabDraw: String { pick("描く", "Draw") }
    var tabGuess: String { pick("当てる", "Guess") }
    var tabAlbum: String { pick("これまで", "Lines") }
    var settings: String { pick("設定", "Settings") }
    var done: String { pick("完了", "Done") }
    var close: String { pick("とじる", "Close") }
    var cancel: String { pick("やめる", "Cancel") }
    var more: String { pick("そのほか", "More") }
    var languageLabel: String { pick("言語", "Language") }
    var welcomeTitle: String { pick("Noliftへようこそ", "Welcome to Nolift") }
    var welcomeRows: [(icon: String, title: String, text: String)] {
        self == .ja
            ? [("scribble.variable", "一筆で描く", "12秒、指をはなしたらおしまい。"),
               ("paperplane", "友だちに送る", "この線、なんだ？ 当ててもらおう。"),
               ("arrow.triangle.2.circlepath", "つづきを描き合う", "当てた人が、線のつづきを描いて返す。")]
            : [("scribble.variable", "Draw in one line", "You have 12 seconds. Lift your finger and it's over."),
               ("paperplane", "Send it to a friend", "What is this line? Let them guess."),
               ("arrow.triangle.2.circlepath", "Keep the line going", "Whoever guesses draws the next part.")]
    }
    var begin: String { pick("はじめる", "Get started") }
    var received: String { pick("届いた線", "A line from a friend") }
    var receivedHelp: String { pick("友だちのリンクをコピーして、「ペースト」を押してね。", "Copy your friend's link, then tap Paste.") }
    var practice: String { pick("練習する", "Practice") }
    func sampleNumber(_ n: Int) -> String { pick("練習 \(n)", "Practice \(n)") }
    var emptyTitle: String { pick("まだ線がないよ", "No lines yet") }
    var emptyText: String { pick("描いて送った線と、当てた線がここに残るよ。", "Lines you send and lines you guess will show up here.") }
    var drawFirst: String { pick("線を描く", "Draw a line") }
    var today: String { pick("きょう", "Today") }
    var leakTitle: String { pick("名前に答えが入っているよ", "Your name contains the answer") }
    var sendAnyway: String { pick("このまま送る", "Send anyway") }
    func sendAs(_ name: String) -> String { pick("「\(name)」の名前で送る", "Sending as \(name)") }
    var addName: String { pick("名前をつける（なくてもOK）", "Add your name (optional)") }
    var filmFailed: String { pick("動画を作れなかったよ。もう一度ためしてね。", "Couldn't make the video. Please try again.") }
    var ok: String { "OK" }
    var privacy: String { pick("プライバシー", "Privacy") }
    var delete: String { pick("この記録を消す", "Delete this record") }
    var shuffle: String { pick("ほかのお題にする", "Show other words") }
    var levels: [String] { self == .ja ? ["かんたん", "ふつう", "むずかしい"] : ["Easy", "Medium", "Hard"] }
    var noteNew: String { pick("12秒の一筆書き。紙にふれたらスタート", "One line, 12 seconds. Touch to start.") }
    var noteContinue: String { pick("丸から、つづきを描こう", "Start from the circle") }
    var tooFar: String { pick("丸から描きはじめてね", "Start from the circle") }
    var tooShort: String { pick("線が短すぎたみたい。もう一回！", "That line was too short. Try again!") }
    var nickname: String { pick("あなたのニックネーム", "Your nickname") }
    var nicknameExample: String { pick("例：ゆい", "e.g. Yui") }
    var nicknameHelp: String { pick("リンクを開いた友だちに見えるよ。空欄でもOK。", "Friends who open the link will see this. Optional.") }
    var send: String { pick("友だちに送る", "Send to a friend") }
    var sendFilm: String { pick("動画にする", "Make a video") }
    var makingFilm: String { pick("動画を作っています…", "Making your video…") }
    var filmQuestion: String { pick("この線、なんだ？", "What is this line?") }
    func letters(_ count: Int) -> String { pick("\(count)文字", "\(count) letters") }
    var redo: String { pick("描きなおす", "Draw again") }
    var again: String { pick("もう一回見る", "Watch again") }
    var giveUp: String { pick("ギブアップ", "Give up") }
    var sampleLine: String { pick("練習", "Practice") }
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
