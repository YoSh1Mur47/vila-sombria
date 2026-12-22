public enum UpgradeKind: String, Codable, CaseIterable, CodingKeyRepresentable, Sendable {
    case startingGold, damage, bellLives, cooldown
}

/// O que fica de uma partida para a outra.
public struct Profile: Codable, Equatable, Sendable {
    public var souls = 0
    public var bestNight = 0
    public var bestScore = 0
    public var upgrades: [UpgradeKind: Int] = [:]
    public var unlocked: Set<TowerKind> = [.archers]

    public init(unlocked: Set<TowerKind> = [.archers]) {
        self.unlocked = unlocked
    }
}
