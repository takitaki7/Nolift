import CoreGraphics
import Foundation

/// 紙の上の点。Web版と同じ 0..<488 の座標。
struct Point: Hashable {
    var x: Double
    var y: Double
    func distance(to other: Point) -> Double { hypot(x - other.x, y - other.y) }
}

enum Line {
    static let grid = 488
    static var maxCoordinate: Double { Double(grid - 1) }

    static func length(_ points: [Point]) -> Double {
        guard points.count > 1 else { return 0 }
        var total = 0.0
        for i in 1..<points.count { total += points[i].distance(to: points[i - 1]) }
        return total
    }

    static func clamp(_ value: Double) -> Double { min(max(value, 0), maxCoordinate) }

    /// Ramer–Douglas–Peucker。Web版の thin() と同じ計算。
    static func thin(_ p: [Point], tolerance: Double) -> [Point] {
        guard p.count > 2 else { return p }
        var keep: Set<Int> = [0, p.count - 1]
        var stack: [(Int, Int)] = [(0, p.count - 1)]
        while let (a, b) = stack.popLast() {
            let chord = p[a].distance(to: p[b])
            var best = 0.0
            var index = -1
            if b - a > 1 {
                for i in (a + 1)..<b {
                    let d: Double
                    if chord > 0 {
                        let left = (p[b].x - p[a].x) * (p[a].y - p[i].y)
                        let right = (p[a].x - p[i].x) * (p[b].y - p[a].y)
                        d = abs(left - right) / chord
                    } else {
                        d = p[i].distance(to: p[a])
                    }
                    let nearest = min(p[i].distance(to: p[a]), p[i].distance(to: p[b]))
                    let e = max(d, chord > 0 && nearest > chord ? d + 1 : 0)
                    if e > best { best = e; index = i }
                }
            }
            if best > tolerance {
                keep.insert(index)
                stack.append((a, index))
                stack.append((index, b))
            }
        }
        return keep.sorted().map { p[$0] }
    }

    /// リンクに入る長さ（90点以内）まで減らす。
    static func squeeze(_ p: [Point]) -> [Point] {
        var tolerance = 1.5
        var result = thin(p, tolerance: tolerance)
        while result.count > 90 {
            tolerance *= 1.4
            result = thin(p, tolerance: tolerance)
        }
        return result.map { Point(x: clamp($0.x.rounded()), y: clamp($0.y.rounded())) }
    }

    /// サンプル用：制御点（0〜100）をなめらかにつなぐ。
    static func smooth(_ c: [(Double, Double)]) -> [Point] {
        var out: [Point] = []
        for i in 0..<(c.count - 1) where c[i] != c[i + 1] {
            let p0 = i > 0 ? c[i - 1] : c[i]
            let p1 = c[i]
            let p2 = c[i + 1]
            let p3 = i + 2 < c.count ? c[i + 2] : c[i + 1]
            for step in 0..<10 {
                let t = Double(step) / 10
                out.append(Point(x: spline(p0.0, p1.0, p2.0, p3.0, t) * 4.88,
                                 y: spline(p0.1, p1.1, p2.1, p3.1, t) * 4.88))
            }
        }
        if let last = c.last { out.append(Point(x: last.0 * 4.88, y: last.1 * 4.88)) }
        return out
    }

    private static func spline(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ t: Double) -> Double {
        let linear = (c - a) * t
        let square = (2 * a - 5 * b + 4 * c - d) * t * t
        let cube = (3 * b - a - 3 * c + d) * t * t * t
        return 0.5 * (2 * b + linear + square + cube)
    }

    /// 先頭から fraction の割合まで描いた線と、ペン先の位置。
    static func path(_ points: [Point], fraction: Double, in size: CGSize) -> (path: CGPath, tip: CGPoint, scale: CGFloat)? {
        guard let first = points.first else { return nil }
        let scale = min(size.width, size.height) / CGFloat(grid)
        let dx = (size.width - CGFloat(grid) * scale) / 2
        let dy = (size.height - CGFloat(grid) * scale) / 2
        func place(_ p: Point) -> CGPoint { CGPoint(x: CGFloat(p.x) * scale + dx, y: CGFloat(p.y) * scale + dy) }

        var left = length(points) * min(max(fraction, 0), 1)
        var drawn = [first]
        var i = 1
        while i < points.count, left > 0 {
            let a = points[i - 1], b = points[i]
            let d = a.distance(to: b)
            let u = d > 0 ? min(1, left / d) : 1
            drawn.append(Point(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u))
            left -= d
            i += 1
        }
        let path = CGMutablePath()
        path.move(to: place(first))
        func toward(_ a: Point, _ b: Point) -> Point {
            let d = max(a.distance(to: b), 0.0001)
            let u = min(d / 2, 20) / d
            return Point(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u)
        }
        if drawn.count > 2 {
            for k in 1..<(drawn.count - 1) {
                path.addLine(to: place(toward(drawn[k], drawn[k - 1])))
                path.addQuadCurve(to: place(toward(drawn[k], drawn[k + 1])), control: place(drawn[k]))
            }
        }
        let tip = place(drawn[drawn.count - 1])
        path.addLine(to: tip)
        return (path, tip, scale)
    }
}
