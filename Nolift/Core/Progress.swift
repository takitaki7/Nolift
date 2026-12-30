import Foundation

struct Settings: Codable, Equatable {
    var language = "auto"
    var sound = true
    /// 0:なし 1:弱い 2:強い
    var haptics = 2
    var assist = true
    /// 指と線のあいだ（画面のポイント）
    var distance = 78.0
    /// 左右の感度
    var sensitivity = 1.0
    /// nil のあいだは、iPhone本体の「視差効果を減らす」に合わせる
    var calm: Bool?
}

struct Cleared: Codable, Equatable {
    var dots: Int
    /// 描いた線。x は0〜390、y は0〜1000
    var line: [[Int]]
}

/// 端末の中だけに残す記録。
struct Progress: Codable, Equatable {
    var stage = 1
    var misses = 0
    var seconds = 0.0
    /// ステージごとの、続けてミスした回数
    var streak: [Int: Int] = [:]
    var cleared: [Int: Cleared] = [:]
    /// はじめて全クリアした時の時間
    var finished: Double?
    var settings = Settings()

    var dots: Int { cleared.values.reduce(0) { $0 + $1.dots } }
    /// まだクリアしていない、いちばん手前のステージ
    var frontier: Int { (1...Run.last).first { cleared[$0] == nil } ?? Run.last }

    /// おたすけ：同じステージで8回ミスしたら、少しずつゆっくりになる
    var slow: Double {
        let m = streak[stage] ?? 0
        guard settings.assist, m >= 8 else { return 1 }
        return m < 14 ? 0.9 : m < 20 ? 0.81 : 0.72
    }

    mutating func miss(after time: Double) {
        seconds += time
        misses += 1
        streak[stage, default: 0] += 1
    }

    /// クリアを記録して次へ進む。はじめて全部クリアした時だけ true
    mutating func clear(_ run: Run, after time: Double) -> Bool {
        seconds += time
        let start = run.line.first?.y ?? 0, span = max(run.goal - start, 1), step = max(1, run.line.count / 70)
        let line = run.line.enumerated().filter { $0.offset % step == 0 || $0.offset == run.line.count - 1 }
            .map { [Int($0.element.x.rounded()), Int((($0.element.y - start) / span * 1000).rounded())] }
        cleared[run.stage] = Cleared(dots: max(run.got, cleared[run.stage]?.dots ?? 0), line: line)
        streak[run.stage] = 0
        let first = cleared.count == Run.last && finished == nil
        if first { finished = seconds }
        stage = run.stage < Run.last ? run.stage + 1 : frontier
        return first
    }

    mutating func reset() {
        let keep = settings
        self = Progress()
        settings = keep
    }
}

final class ProgressStore {
    private let defaults: UserDefaults
    private let key = "nolift.stages.v1"
    init(_ defaults: UserDefaults) { self.defaults = defaults }

    func load() -> Progress {
        guard let data = defaults.data(forKey: key), var p = try? JSONDecoder().decode(Progress.self, from: data) else { return Progress() }
        p.stage = min(max(p.stage, 1), Run.last)
        return p
    }

    func save(_ progress: Progress) {
        if let data = try? JSONEncoder().encode(progress) { defaults.set(data, forKey: key) }
    }
}
