public enum TowerKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case archers, catapult, holyLight, cannon, fireBarrels
}

public enum EnemyKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case skeleton, wolf, ghoul, blackKnight, spectre, necromancer
    case undeadKing, giant, dragon

    public var isBoss: Bool { self == .undeadKing || self == .giant || self == .dragon }
}
