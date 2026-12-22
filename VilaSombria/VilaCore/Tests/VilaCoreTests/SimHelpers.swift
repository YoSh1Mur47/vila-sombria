import XCTest
@testable import VilaCore

extension Profile {
    static let test = Profile(unlocked: Set(TowerKind.allCases))
}

extension NightSim {
    /// Noite com torres e inimigos escolhidos a dedo.
    static func make(
        night: Int = 1, lives: Int = 20, gold: Double = 0, towers: [Int: Tower] = [:],
        spawns: [(time: Double, kind: EnemyKind)] = [], rule: NightRule? = nil, profile: Profile = .test
    ) throws -> NightSim {
        var run = RunState(gold: gold, bellLives: lives, seed: 1)
        run.night = night
        for (lot, tower) in towers { run.lots[lot] = tower }
        return NightSim(run: run, profile: profile, balance: try Balance.load(), map: .village, wave: Wave(spawns: spawns, rule: rule))
    }

    @discardableResult
    func run(seconds: Double) -> [NightEvent] {
        (0..<Int((seconds * 60).rounded())).flatMap { _ in tick() }
    }

    @discardableResult
    func runToEnd(limit: Double = 600) -> [NightEvent] {
        var events: [NightEvent] = []
        while outcome == nil, time < limit { events += tick() }
        return events
    }

    /// Põe um inimigo parado num ponto do caminho.
    @discardableResult
    func place(_ kind: EnemyKind, at distance: Double, hp: Double = 1000, frozen: Bool = true) -> Int {
        let id = addEnemy(kind, distance: distance, hp: hp)
        if frozen { change(id) { $0.speed = 0 } }
        return id
    }

    func change(_ id: Int, _ body: (inout Enemy) -> Void) {
        body(&enemies[enemies.firstIndex { $0.id == id }!])
    }

    func enemy(_ id: Int) -> Enemy? { enemies.first { $0.id == id } }
}

func tower(_ kind: TowerKind, level: Int = 1, villager: Bool = true) -> Tower {
    Tower(kind: kind, level: level, hasVillager: villager, goldSpent: 0)
}
