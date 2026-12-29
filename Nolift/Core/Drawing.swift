import Foundation

/// 1枚の絵。リンクの中身そのもの。
struct Drawing: Hashable {
    var word: Int
    var points: [Point]
    var milliseconds: Double
    var chain: Int = 1
    var previousWord: Int?
    /// 前の線を当てるのにかかった時間（0.1秒単位）。Drawing.gaveUp はギブアップ。
    var previousTime: Int = 0
    var name: String = ""
    var isSample = false

    static let gaveUp = 3842
}

/// リンクへの詰めこみ。Web版（nolift.pages.dev）と完全に同じ形式。
enum LinkCodec {
    static let home = URL(string: "https://nolift.pages.dev/")!
    static let maxName = 40
    private static let none = 3843
    private static let wordSpace = 3844
    private static let alphabet = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz".utf8)
    private static let values: [UInt8: Int] = Dictionary(uniqueKeysWithValues: alphabet.enumerated().map { ($1, $0) })

    private static func encode(_ value: Int, _ count: Int) -> [UInt8] {
        var n = value
        var out = [UInt8](repeating: alphabet[0], count: count)
        for i in stride(from: count - 1, through: 0, by: -1) {
            out[i] = alphabet[n % 62]
            n /= 62
        }
        return out
    }

    private static func decode(_ bytes: ArraySlice<UInt8>) -> Int {
        bytes.reduce(0) { $0 * 62 + (values[$1] ?? 0) }
    }

    private static func checksum<S: Sequence>(_ bytes: S) -> Int where S.Element == UInt8 {
        bytes.reduce(7) { ($0 * 131 + Int($1)) % 3833 }
    }

    private static func clamp(_ n: Int) -> Int { min(max(n, 1), 3800) }

    /// 絵文字を途中で切らずに40文字へ収める。
    static func fit(_ name: String) -> String {
        var out = ""
        for scalar in name.unicodeScalars {
            if out.utf16.count + String(scalar).utf16.count > maxName { break }
            out.unicodeScalars.append(scalar)
        }
        return out
    }

    static func pack(_ d: Drawing) -> String {
        let pts = d.points.flatMap { encode(Int($0.x) * Line.grid + Int($0.y), 3) }
        let units = Array(fit(d.name).utf16)
        var body: [UInt8] = [UInt8(ascii: "1")]
        body += encode((d.word + checksum(pts)) % wordSpace, 2)
        body += encode(clamp(Int((d.milliseconds / 100).rounded())), 2)
        body += encode(clamp(d.chain), 2)
        body += encode(d.previousWord ?? none, 2)
        body += encode(d.previousTime, 2)
        body += encode(units.count, 1)
        body += units.flatMap { encode(Int($0), 3) }
        body += pts
        return "s-" + String(decoding: body + encode(checksum(body), 2), as: UTF8.self)
    }

    /// 文章の中からでもコードを見つける。壊れていれば nil。
    static func unpack(_ text: String) -> (code: String, drawing: Drawing)? {
        guard let range = text.range(of: "s-[0-9A-Za-z]{20,900}", options: .regularExpression) else { return nil }
        let code = String(text[range])
        let all = Array(code.utf8.dropFirst(2))
        let body = Array(all.dropLast(2))
        guard decode(all.suffix(2)) == checksum(body), body.first == UInt8(ascii: "1"), body.count > 12 else { return nil }
        func field(_ start: Int, _ count: Int = 2) -> Int { decode(body[start..<(start + count)]) }

        let nameCount = field(11, 1)
        guard nameCount <= maxName, body.count >= 12 + nameCount * 3 else { return nil }
        let units = (0..<nameCount).map { UInt16(truncatingIfNeeded: field(12 + $0 * 3, 3)) }
        let raw = Array(body[(12 + nameCount * 3)...])
        guard raw.count >= 6, raw.count % 3 == 0 else { return nil }

        var points: [Point] = []
        for i in stride(from: 0, to: raw.count, by: 3) {
            let v = decode(raw[i..<(i + 3)])
            guard v / Line.grid < Line.grid else { return nil }
            points.append(Point(x: Double(v / Line.grid), y: Double(v % Line.grid)))
        }
        let word = (field(1) - checksum(raw) + wordSpace) % wordSpace
        guard Words.all.indices.contains(word) else { return nil }
        let previous = field(7)
        return (code, Drawing(word: word, points: points, milliseconds: Double(max(field(3), 1) * 100),
                              chain: field(5), previousWord: Words.all.indices.contains(previous) ? previous : nil,
                              previousTime: field(9), name: String(decoding: units, as: UTF16.self)))
    }

    static func url(for code: String) -> URL { URL(string: "https://nolift.pages.dev/#" + code) ?? home }
}
