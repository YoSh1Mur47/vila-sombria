import Foundation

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

extension Profile {
    public static let baseBellLives = 20

    public func level(_ kind: UpgradeKind) -> Int { upgrades[kind] ?? 0 }

    public var damageFactor: Double { 1 + 0.1 * Double(level(.damage)) }
    public var cooldownFactor: Double { max(0.4, pow(0.95, Double(level(.cooldown)))) }

    public func newRun(seed: UInt64, balance: Balance) -> RunState {
        RunState(
            gold: (balance.startingGold * (1 + 0.2 * Double(level(.startingGold)))).rounded(),
            bellLives: Self.baseBellLives + 2 * level(.bellLives),
            seed: seed
        )
    }

    /// Fecha a partida: atualiza recordes e devolve as almas ganhas (noites vencidas mais 5 por boss).
    @discardableResult
    public mutating func finish(_ run: RunState) -> Int {
        let earned = run.night - 1 + 5 * run.bossesKilled
        souls += earned
        bestNight = max(bestNight, run.night)
        bestScore = max(bestScore, run.score)
        return earned
    }

    /// Desbloqueia as torres até esta noite e devolve só as novas.
    @discardableResult
    public mutating func unlock(reaching night: Int, balance: Balance) -> [TowerKind] {
        let new = TowerKind.allCases.filter { balance.towers[$0]!.unlockNight <= night && !unlocked.contains($0) }
        unlocked.formUnion(new)
        return new
    }

    public func upgradeCost(_ kind: UpgradeKind) -> Int {
        level(kind) < 40 ? 5 << level(kind) : .max
    }

    public mutating func buy(_ kind: UpgradeKind) -> Bool {
        let cost = upgradeCost(kind)
        guard souls >= cost else { return false }
        souls -= cost
        upgrades[kind] = level(kind) + 1
        return true
    }
}
