import Foundation

/// Guarda o perfil e a partida (sempre de dia) num só ficheiro JSON.
public struct SaveStore: Sendable {
    private struct SaveFile: Codable {
        var version = 1
        var profile: Profile
        var run: RunState?
    }

    private let directory: URL
    private var file: URL { directory.appendingPathComponent("save.json") }

    public init(directory: URL) {
        self.directory = directory
    }

    public func save(_ profile: Profile, _ run: RunState?) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(SaveFile(profile: profile, run: run)).write(to: file, options: .atomic)
    }

    /// Nunca falha: um ficheiro ilegível é posto de lado e o jogo começa de novo.
    public func load() -> (Profile, RunState?) {
        guard let data = try? Data(contentsOf: file) else { return (Profile(), nil) }
        guard let saved = try? JSONDecoder().decode(SaveFile.self, from: data) else {
            let aside = directory.appendingPathComponent("save.corrupt.json")
            try? FileManager.default.removeItem(at: aside)
            try? FileManager.default.moveItem(at: file, to: aside)
            return (Profile(), nil)
        }
        return (saved.profile, saved.run.flatMap { Self.isPlayable($0) ? $0 : nil })
    }

    private static func isPlayable(_ run: RunState) -> Bool {
        run.lots.count == RunState.lotCount && run.night >= 1 && run.bellLives > 0 && !run.isNight
            && run.gold.isFinite && run.lots.allSatisfy { ($0?.level ?? 1) >= 1 }
    }
}
