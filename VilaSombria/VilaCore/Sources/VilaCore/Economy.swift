import Foundation

/// Fórmulas de custo, dano e vida. Tudo limitado a `Economy.limit` para nunca dar infinito.
public struct Economy: Sendable {
    public static let limit = 1e15
    private static let lookLevels = [5, 10, 20, 35, 50]

    public let balance: Balance

    public init(balance: Balance) {
        self.balance = balance
    }

    public func buildCost(_ kind: TowerKind) -> Double {
        balance.towers[kind]!.cost
    }

    public func upgradeCost(_ kind: TowerKind, from level: Int) -> Double {
        grow(buildCost(kind), balance.growth.upgradeCost, level).rounded()
    }

    public func damage(_ kind: TowerKind, level: Int) -> Double {
        grow(balance.towers[kind]!.damage, balance.growth.damage, level - 1)
    }

    public func enemyHP(_ kind: EnemyKind, night: Int) -> Double {
        grow(balance.enemies[kind]!.hp, balance.growth.enemyHP, night - 1)
    }

    public func enemyGold(_ kind: EnemyKind, night: Int) -> Double {
        grow(balance.enemies[kind]!.gold, balance.growth.gold, night - 1).rounded()
    }

    public func nightBonus(night: Int) -> Double {
        grow(balance.nightBonus, balance.growth.gold, night - 1).rounded()
    }

    public func villagerCost(night: Int) -> Double {
        grow(balance.villagerCost, balance.growth.gold, night - 1).rounded()
    }

    public func powerMultiplier(level: Int) -> Double {
        1 + 0.25 * Double(level / 5)
    }

    /// Aspeto da torre, de 0 a 5.
    public func look(level: Int) -> Int {
        Self.lookLevels.filter { level >= $0 }.count
    }

    private func grow(_ base: Double, _ factor: Double, _ steps: Int) -> Double {
        min(base * pow(factor, Double(steps)), Self.limit)
    }
}
