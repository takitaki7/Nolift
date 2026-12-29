import Foundation

enum Samples {
    static let all: [Drawing] = [
        make("さかな", [(90, 28), (62, 60), (36, 72), (10, 50), (36, 28), (62, 40), (90, 72), (83, 50), (90, 28)]),
        make("かさ", kasa),
        make("ゆきだるま", yukidaruma),
        make("いえ", ie),
        make("ねこ", neko),
    ]

    private static let kasa: [(Double, Double)] = [
        (50, 46), (37, 40), (25, 49), (17, 43), (8, 50), (20, 25), (50, 12), (80, 25), (92, 50),
        (83, 43), (75, 49), (63, 40), (50, 46), (50, 62), (50, 80), (56, 90), (66, 87), (67, 78),
    ]
    private static let yukidaruma: [(Double, Double)] = [
        (50, 42), (36, 34), (36, 18), (50, 9), (64, 18), (64, 34), (50, 42), (30, 50),
        (22, 70), (34, 88), (50, 92), (66, 88), (78, 70), (70, 50), (50, 42),
    ]
    private static let ie: [(Double, Double)] = [
        (22, 88), (22, 88), (22, 46), (22, 46), (8, 46), (8, 46), (50, 10), (50, 10),
        (92, 46), (92, 46), (78, 46), (78, 46), (78, 88), (78, 88), (58, 88), (58, 88),
        (58, 60), (58, 60), (42, 60), (42, 60), (42, 88), (42, 88), (22, 88), (22, 88),
    ]
    private static let neko: [(Double, Double)] = [
        (50, 30), (64, 28), (78, 8), (78, 8), (86, 36), (88, 58), (74, 78), (50, 84), (26, 78),
        (12, 58), (14, 36), (22, 8), (22, 8), (36, 28), (50, 30), (50, 30), (50, 56), (50, 56),
        (42, 66), (32, 62), (32, 62), (42, 66), (50, 56), (50, 56), (58, 66), (68, 62),
    ]

    private static func make(_ word: String, _ control: [(Double, Double)]) -> Drawing {
        Drawing(word: Words.all.firstIndex { $0.ja == word } ?? 0,
                points: Line.squeeze(Line.smooth(control)), milliseconds: 4200, chain: 0, isSample: true)
    }
}
