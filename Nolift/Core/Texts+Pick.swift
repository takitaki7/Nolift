import Foundation

/// 画面の言葉。端末の言語に合わせ、設定で変えることもできる。
struct Texts {
    static let table: [String: [String: String]] = {
        (try? JSONDecoder().decode([String: [String: String]].self, from: Data(textTable.utf8))) ?? [:]
    }()
    /// 設定に並べる順
    static let codes = ["ja", "en", "ko", "zh-Hans", "zh-Hant", "es", "fr", "de", "pt"]

    let code: String

    init(setting: String, preferred: [String] = Locale.preferredLanguages) {
        code = Texts.table[setting] != nil ? setting : Texts.pick(preferred)
    }

    static func pick(_ preferred: [String]) -> String {
        for language in preferred {
            let tag = language.lowercased()
            if tag.hasPrefix("zh") {
                return ["hant", "tw", "hk", "mo"].contains { tag.contains($0) } ? "zh-Hant" : "zh-Hans"
            }
            let base = tag.split(separator: "-").first.map(String.init) ?? tag
            if table[base] != nil { return base }
        }
        return "en"
    }

    static func name(_ code: String) -> String { table[code]?["name"] ?? code }

    func callAsFunction(_ key: String, _ values: [String: Any] = [:]) -> String {
        var text = Texts.table[code]?[key] ?? Texts.table["en"]?[key] ?? key
        for (name, value) in values { text = text.replacingOccurrences(of: "{\(name)}", with: "\(value)") }
        return text
    }

    func duration(_ seconds: Double) -> String {
        let m = Int((seconds / 60).rounded())
        return m < 60 ? self("min", ["m": m]) : self("hour", ["h": m / 60, "m": m % 60])
    }
}
