import Foundation

func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
func clamp(_ n: Double, _ a: Double, _ b: Double) -> Double { max(a, min(b, n)) }

/// デモと同じ順番で同じ数を出す乱数。
struct Seeded {
    private var h: Int32
    init(_ seed: Int32) { h = seed }
    mutating func next() -> Double {
        h = h &+ 0x6D2B_79F5
        var t = (h ^ shift(h, 15)) &* (1 | h)
        t = (t &+ ((t ^ shift(t, 7)) &* (61 | t))) ^ t
        return Double(UInt32(bitPattern: t ^ shift(t, 14))) / 4_294_967_296
    }
    private func shift(_ v: Int32, _ n: UInt32) -> Int32 { Int32(bitPattern: UInt32(bitPattern: v) >> n) }
}

struct Spot: Equatable {
    var x: Double
    var y: Double
}

enum Wall {
    case rect(x: Double, y: Double, w: Double, h: Double)
    case bar(x0: Double, y0: Double, x1: Double, y1: Double, r: Double)

    func distance(_ x: Double, _ y: Double) -> Double {
        switch self {
        case let .rect(a, b, w, h):
            return hypot(max(a - x, 0, x - a - w), max(b - y, 0, y - b - h))
        case let .bar(a, b, c, d, r):
            let u = clamp(((x - a) * (c - a) + (y - b) * (d - b)) / ((c - a) * (c - a) + (d - b) * (d - b)), 0, 1)
            return hypot(x - a - (c - a) * u, y - b - (d - b) * u) - r
        }
    }
}

struct Row {
    enum Kind { case gate, blocks, move, spin, tunnel }
    var y: Double
    var height: Double = 22
    var kind: Kind
    var x: Double
    var gap: Double
    var amp = 0.0, speed = 0.0, phase = 0.0, length = 0.0
    var left = 0.0, right = 0.0
    var closest = 1e9
    var done = false

    func walls(at t: Double) -> [Wall] {
        let bottom = y - height / 2
        switch kind {
        case .spin:
            let g = phase + t * speed, c = cos(g) * length, s = sin(g) * length
            return [.bar(x0: x - c, y0: y - s, x1: x + c, y1: y + s, r: 11)]
        case .blocks:
            return [.rect(x: left, y: y - 62, w: 80, h: 50), .rect(x: right, y: y + 12, w: 80, h: 50)]
        case .gate, .move, .tunnel:
            let g = x + (kind == .move ? sin(phase + t * speed) * amp : 0)
            return [.rect(x: -60, y: bottom, w: g - gap / 2 + 60, h: height),
                    .rect(x: g + gap / 2, y: bottom, w: Run.width + 60, h: height)]
        }
    }
}

struct Dot {
    var x: Double
    var y: Double
    var got = false
}

/// 1回の挑戦。画面とは別にして、同じルールをテストでも使う。座標は横390、yは上に進むほど大きい。
final class Run {
    static let width = 390.0
    static let last = 50
    private static let radius = 6.0
    private static let kinds: [[Row.Kind]] = [
        [.gate], [.gate, .blocks, .blocks], [.gate, .move, .move, .blocks],
        [.gate, .spin, .spin, .move, .blocks], [.gate, .tunnel, .tunnel, .spin, .move, .blocks]
    ]

    enum Event { case pass(Int), near(Spot), dot(Spot) }

    let stage: Int
    let height: Double
    let speed: Double
    private(set) var goal = 0.0
    private(set) var rows: [Row] = []
    private(set) var dots: [Dot] = []
    private(set) var line: [Spot] = []
    private(set) var time = 0.0
    private(set) var scroll = 0.0
    private(set) var got = 0
    private(set) var near = 0
    private(set) var passed = 0
    private(set) var isHit = false
    private(set) var isClear = false
    private(set) var events: [Event] = []
    var x = Run.width / 2
    /// 画面の上からの位置
    var top: Double

    init(stage n: Int, height: Double, slow: Double = 1) {
        let (seed, k) = stageTable[n - 1]
        stage = n
        self.height = height
        top = height * 0.62
        speed = lerp(190, 440, k) * slow
        var random = Seeded(seed)
        let width = Run.width, kinds = Run.kinds[(n + 9) / 10 - 1]
        let count = Int((lerp(9, 30, Double(n - 1) / 49) + 0.5).rounded(.down)) + (n % 10 == 0 ? 5 : 0)
        let dotRows = [0.25, 0.55, 0.85].map { Int(($0 * Double(count) + 0.5).rounded(.down)) }
        let gap = lerp(200, 108, k), reach = lerp(100, 235, k), space = lerp(330, 258, k)
        var y = 760.0, lastX = width / 2
        for i in 0..<count {
            var gx = clamp(lastX + (random.next() * 2 - 1) * reach, gap / 2 + 16, width - gap / 2 - 16)
            if abs(gx - lastX) < reach * 0.3 {
                gx = clamp(lastX + (lastX > width / 2 ? -1 : 1) * reach * (0.45 + random.next() * 0.5), gap / 2 + 16, width - gap / 2 - 16)
            }
            let kind: Row.Kind
            if i < 1 {
                kind = .gate
            } else if i == 1 && n % 10 == 1 {
                kind = kinds.count > 1 ? kinds[1] : .gate
            } else {
                kind = kinds[Int(random.next() * Double(kinds.count))]
            }
            var row = Row(y: y, kind: kind, x: gx, gap: gap)
            switch kind {
            case .gate: break
            case .move:
                row.amp = lerp(24, 56, k)
                row.gap = gap * 1.14
                row.speed = lerp(1, 1.9, k)
                row.phase = random.next() * 6.28
                row.x = clamp(gx, row.gap / 2 + row.amp + 4, width - row.gap / 2 - row.amp - 4)
            case .spin:
                row.height = 150
                row.x = clamp(gx, 125, width - 125)
                row.length = lerp(58, 76, k)
                row.speed = (random.next() < 0.5 ? -1 : 1) * lerp(1, 1.9, k)
                row.phase = random.next() * 6.28
            case .tunnel:
                row.height = 150
                row.gap = gap * 1.04
            case .blocks:
                row.height = 150
                row.left = clamp(gx - gap / 2 - 58, -30, width - 90)
                row.right = clamp(gx + gap / 2 - 14, 20, width - 50)
            }
            if row.height > 100 { row.y += 64 }
            rows.append(row)
            lastX = row.x
            y = row.y + row.height / 2 + space - 11
            if dotRows.contains(i) {
                let side = random.next() < 0.5 ? -1.0 : 1.0
                dots.append(Dot(x: clamp(lastX + side * lerp(50, 105, random.next()), 34, width - 34),
                                y: row.y + row.height / 2 + space * lerp(0.42, 0.72, k)))
            }
        }
        goal = y + 60
        placeDots(speed: lerp(190, 440, k))
    }

    /// 丸は、寄り道しても次の壁に間に合う所まで、道に近づける。
    private func placeDots(speed v: Double) {
        func need(_ d: Double, _ t: Double) -> Double { 0.12 + (0.16 + 0.16 * log2(2 * d / t + 1)) }
        func way(_ r: Row) -> Double { r.kind == .spin ? r.x + (r.x < Run.width / 2 ? 1 : -1) * (r.length + 48) : r.x }
        for i in dots.indices {
            let dot = dots[i], j = rows.firstIndex { $0.y > dot.y }
            let a = rows[(j ?? rows.count) - 1], b = j.map { rows[$0] }
            let xa = way(a), xb = b.map(way) ?? dot.x, middle = (xa + xb) / 2
            let before = (dot.y - a.y - a.height / 2) / v
            let after = ((b?.y ?? goal) - (b?.height ?? 0) / 2 - dot.y) / v
            for q in 0...40 {
                let x = q <= 20 ? lerp(dot.x, middle, Double(q) / 20) : lerp(middle, xb, Double(q - 20) / 20)
                dots[i].x = x
                if need(abs(x - xa), 50) < before && need(abs(x - xb), 90) < after { break }
            }
        }
    }

    /// 画面の上からの位置を、コースの中の高さに直す
    func world(_ top: Double) -> Double { scroll + height - top }
    var tip: Spot { Spot(x: x, y: world(top)) }
    var progress: Double { clamp((world(top) - 300) / (goal - 300), 0, 1) }

    func step(_ dt: Double, x tx: Double, top ty: Double) {
        guard !isHit, !isClear else { return }
        events = []
        let n = max(1, Int((max(hypot(tx - x, ty - top), speed * dt) / 4).rounded(.up)))
        let x0 = x, y0 = top, part = dt / Double(n)
        for i in 1...n {
            time += part
            scroll += speed * part
            x = lerp(x0, tx, Double(i) / Double(n))
            top = lerp(y0, ty, Double(i) / Double(n))
            let p = world(top)
            for r in rows.indices where abs(rows[r].y - p) <= rows[r].height / 2 + 40 {
                for wall in rows[r].walls(at: time) {
                    let g = wall.distance(x, p)
                    rows[r].closest = min(rows[r].closest, g)
                    if g < Run.radius - 2 {
                        isHit = true
                        break
                    }
                }
                if isHit { break }
            }
            for d in dots.indices where !dots[d].got && hypot(dots[d].x - x, dots[d].y - p) < 26 {
                dots[d].got = true
                got += 1
                events.append(.dot(Spot(x: dots[d].x, y: dots[d].y)))
            }
            if line.last.map({ hypot($0.x - x, $0.y - p) > 5 }) ?? true { line.append(Spot(x: x, y: p)) }
            if isHit { break }
            if p >= goal {
                isClear = true
                break
            }
        }
        let p = world(top)
        for r in rows.indices where !rows[r].done && p > rows[r].y + rows[r].height / 2 + 16 {
            rows[r].done = true
            passed += 1
            events.append(.pass(passed))
            if rows[r].closest < Run.radius + 6 {
                near += 1
                events.append(.near(Spot(x: x, y: p)))
            }
        }
    }

    /// 次の壁の、いちばん安全な横位置（タイトルの見本と、テストで使う）
    func safeX() -> Double {
        let here = world(top)
        guard let r = rows.first(where: { $0.y + $0.height / 2 + 14 > here }) else { return Run.width / 2 }
        var best = -1e9, target = x
        for px in stride(from: 14.0, to: Run.width - 10, by: 6) {
            var g = 60.0
            for o in stride(from: -r.height / 2, through: r.height / 2, by: 20) {
                let y = r.y + o
                if y < here - 8 { continue }
                if r.kind == .spin {
                    g = min(g, abs(px - r.x) - r.length - 11)
                } else {
                    for wall in r.walls(at: time + max(0, (y - here) / speed)) { g = min(g, wall.distance(px, y)) }
                }
            }
            let q = min(g, 40) * 3 - abs(px - x) * 0.06
            if q > best {
                best = q
                target = px
            }
        }
        return target
    }
}
