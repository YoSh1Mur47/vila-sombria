/// SplitMix64: a mesma semente dá sempre a mesma sequência.
public struct SeededRNG: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

public enum NightRule: String, Codable, CaseIterable, Sendable {
    case fog, bloodMoon, wolfPack
}

public struct Wave: Sendable {
    public let spawns: [(time: Double, kind: EnemyKind)]
    public let rule: NightRule?
    public let boss: EnemyKind?

    public init(spawns: [(time: Double, kind: EnemyKind)], rule: NightRule? = nil, boss: EnemyKind? = nil) {
        self.spawns = spawns
        self.rule = rule
        self.boss = boss
    }

    public var preview: [EnemyKind: Int] {
        spawns.reduce(into: [:]) { $0[$1.kind, default: 0] += 1 }
    }
}

public struct WaveBuilder: Sendable {
    public static let maxEnemies = 60
    public static let spawnWindow = 90.0
    private static let bosses: [EnemyKind] = [.undeadKing, .giant, .dragon]

    private let balance: Balance

    public init(balance: Balance) {
        self.balance = balance
    }

    public func wave(night: Int, seed: UInt64) -> Wave {
        var rng = SeededRNG(seed: seed &+ UInt64(night) &* 0x1000_0000_01B3)
        let boss = night % 10 == 0 ? Self.bosses[(night / 10 - 1) % Self.bosses.count] : nil
        var rule: NightRule?
        if night > 10, boss == nil, Double.random(in: 0..<1, using: &rng) < 0.4 {
            rule = NightRule.allCases.randomElement(using: &rng)
        }

        let count = min(8 + 2 * night, Self.maxEnemies)
        // O esqueleto é metade da noite; o resto divide-se pelos inimigos já conhecidos.
        let others = EnemyKind.allCases.filter {
            !$0.isBoss && $0 != .skeleton && balance.enemies[$0]!.firstNight <= night
        }
        let spawns = (0..<count).map { i -> (time: Double, kind: EnemyKind) in
            let time = Self.spawnWindow * Double(i) / Double(count - 1)
            if let boss, i == count / 2 { return (time, boss) }
            if rule == .wolfPack { return (time, .wolf) }
            if Bool.random(using: &rng) { return (time, .skeleton) }
            return (time, others.randomElement(using: &rng) ?? .skeleton)
        }
        return Wave(spawns: spawns, rule: rule, boss: boss)
    }
}
