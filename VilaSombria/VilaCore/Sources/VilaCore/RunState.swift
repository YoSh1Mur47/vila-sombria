public struct Tower: Codable, Equatable, Sendable {
    public var kind: TowerKind
    public var level: Int
    public var hasVillager: Bool
    public var goldSpent: Double
}

public enum DayError: Error {
    case isNight, notEnoughGold, lotOccupied, lotEmpty, locked, sameKind, villagerAlive
}

/// Uma partida em curso. As ações abaixo só são permitidas de dia.
public struct RunState: Codable, Equatable, Sendable {
    public static let lotCount = 8
    public static let refundPercent = 70.0

    public var night = 1
    public var gold: Double
    public var score = 0
    public var bellLives: Int
    public var bossesKilled = 0
    public var lots: [Tower?]
    public var seed: UInt64
    public var isNight = false
    /// Partida de teste: não conta para o progresso. Opcional para ler ficheiros antigos.
    public var isTest: Bool?

    public init(gold: Double, bellLives: Int, seed: UInt64) {
        self.gold = gold
        self.bellLives = bellLives
        self.seed = seed
        lots = Array(repeating: nil, count: Self.lotCount)
    }

    public mutating func build(_ kind: TowerKind, lot: Int, unlocked: Set<TowerKind>, economy: Economy) throws {
        try requireDay()
        guard lots[lot] == nil else { throw DayError.lotOccupied }
        guard unlocked.contains(kind) else { throw DayError.locked }
        let cost = economy.buildCost(kind)
        try pay(cost)
        lots[lot] = Tower(kind: kind, level: 1, hasVillager: true, goldSpent: cost)
    }

    public mutating func upgrade(lot: Int, economy: Economy) throws {
        try requireDay()
        guard var tower = lots[lot] else { throw DayError.lotEmpty }
        let cost = economy.upgradeCost(tower.kind, from: tower.level)
        try pay(cost)
        tower.level += 1
        tower.goldSpent = min(tower.goldSpent + cost, Economy.limit)
        lots[lot] = tower
    }

    public mutating func swap(lot: Int, to kind: TowerKind, unlocked: Set<TowerKind>, economy: Economy) throws {
        try requireDay()
        guard let old = lots[lot] else { throw DayError.lotEmpty }
        guard old.kind != kind else { throw DayError.sameKind }
        guard unlocked.contains(kind) else { throw DayError.locked }
        let cost = economy.buildCost(kind)
        try pay(cost - Self.refund(for: old))
        lots[lot] = Tower(kind: kind, level: 1, hasVillager: true, goldSpent: cost)
    }

    public mutating func replaceVillager(lot: Int, economy: Economy) throws {
        try requireDay()
        guard let tower = lots[lot] else { throw DayError.lotEmpty }
        guard !tower.hasVillager else { throw DayError.villagerAlive }
        try pay(economy.villagerCost(night: night))
        lots[lot]?.hasVillager = true
    }

    public static func refund(for tower: Tower) -> Double {
        (tower.goldSpent * refundPercent / 100).rounded(.down)
    }

    mutating func earn(_ amount: Double) {
        gold = min(gold + amount, Economy.limit)
    }

    private func requireDay() throws {
        if isNight { throw DayError.isNight }
    }

    /// Um valor negativo é uma devolução.
    private mutating func pay(_ amount: Double) throws {
        guard gold >= amount else { throw DayError.notEnoughGold }
        earn(-amount)
    }
}
