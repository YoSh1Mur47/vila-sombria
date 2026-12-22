import Foundation

public struct TowerStats: Codable, Sendable {
    public var cost, damage, interval, range, splash, powerCooldown: Double
    public var unlockNight: Int
}

public struct EnemyStats: Codable, Sendable {
    public var hp, speed, gold: Double
    public var firstNight: Int
}

/// Fatores multiplicados a cada nível ou noite.
public struct Growth: Codable, Sendable {
    public var damage, upgradeCost, enemyHP, gold: Double
}

/// Todos os números afináveis do jogo, lidos de `balance.json`.
public struct Balance: Codable, Sendable {
    public var startingGold, nightBonus, villagerCost: Double
    public var growth: Growth
    public var towers: [TowerKind: TowerStats]
    public var enemies: [EnemyKind: EnemyStats]

    public static func load() throws -> Balance {
        guard let url = Bundle.module.url(forResource: "balance", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode(Balance.self, from: Data(contentsOf: url))
    }
}
