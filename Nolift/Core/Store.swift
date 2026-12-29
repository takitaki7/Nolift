import Foundation
import Observation

struct Record: Codable, Hashable, Identifiable {
    var code: String
    var isMine: Bool
    var solved = false
    var time = 0
    var id: String { code }
}

/// この端末だけに残る記録。
@Observable
final class Store {
    private struct Saved: Codable {
        var name = ""
        var language: Language?
        var records: [Record] = []
        // 前の版の保存にはないので、必ず省略できる形にする
        var welcomed: Bool?
    }

    private static let key = "nolift.v1"
    private let defaults: UserDefaults
    private var saved: Saved { didSet { persist() } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key), let value = try? JSONDecoder().decode(Saved.self, from: data) {
            saved = value
        } else {
            saved = Saved()
        }
    }

    var name: String {
        get { saved.name }
        set { saved.name = newValue }
    }
    var language: Language {
        get { saved.language ?? Language.device }
        set { saved.language = newValue }
    }
    var records: [Record] { saved.records }
    var welcomed: Bool {
        get { saved.welcomed ?? !saved.records.isEmpty }
        set { saved.welcomed = newValue }
    }

    func add(_ record: Record) {
        saved.records = Array(([record] + saved.records.filter { $0.code != record.code }).prefix(60))
    }
    func remove(_ record: Record) { saved.records.removeAll { $0.code == record.code } }
    func record(for code: String) -> Record? { saved.records.first { $0.code == code } }

    private func persist() {
        if let data = try? JSONEncoder().encode(saved) { defaults.set(data, forKey: Self.key) }
    }
}
