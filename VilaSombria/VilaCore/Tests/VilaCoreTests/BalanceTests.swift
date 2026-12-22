import XCTest
@testable import VilaCore

final class BalanceTests: XCTestCase {
    private func medianNight(upgrades: Int, seeds: Int = 20) throws -> Int {
        let balance = try Balance.load()
        var profile = Profile()
        for kind in UpgradeKind.allCases { profile.upgrades[kind] = upgrades }
        var nights = Array(repeating: 0, count: seeds)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: seeds) { i in
            let run = AutoPlayer(balance: balance).playRun(profile: profile, seed: UInt64(i + 1), maxNight: 200)
            lock.lock()
            nights[i] = run.night
            lock.unlock()
        }
        nights.sort()
        print("equilíbrio: melhorias \(upgrades) -> noites \(nights)")
        XCTAssertLessThan(nights.last!, 200, "todas as partidas têm de acabar")
        return nights[seeds / 2]
    }

    func testFirstRunLastsAFairNumberOfNightsAndUpgradesHelp() throws {
        let first = try medianNight(upgrades: 0)
        XCTAssertTrue((8...25).contains(first), "mediana \(first)")
        let upgraded = try medianNight(upgrades: 5)
        XCTAssertGreaterThanOrEqual(upgraded, first + 5)
    }

    func testNightTwoHundredKeepsEveryNumberFinite() throws {
        let balance = try Balance.load()
        var run = RunState(gold: Economy.limit, bellLives: 1_000_000, seed: 9)
        run.night = 199
        for (lot, kind) in (TowerKind.allCases + [.archers, .cannon, .holyLight]).enumerated() {
            run.lots[lot] = tower(kind, level: 300)
        }
        for _ in 0..<2 {
            let wave = WaveBuilder(balance: balance).wave(night: run.night, seed: run.seed)
            let sim = NightSim(run: run, profile: .test, balance: balance, map: .village, wave: wave)
            while sim.outcome == nil {
                sim.tick()
                for lot in run.lots.indices { sim.activatePower(lot: lot) }
                XCTAssertTrue(sim.enemies.allSatisfy { $0.hp.isFinite && $0.distance.isFinite })
                XCTAssertLessThan(sim.time, 900, "a noite não acaba")
                if sim.time >= 900 { return }
            }
            run = sim.run
        }
        XCTAssertEqual(run.night, 201)
        XCTAssertTrue(run.gold.isFinite)
        XCTAssertLessThanOrEqual(run.gold, Economy.limit)
    }

    func testFirstNightLength() throws {
        let wave = WaveBuilder(balance: try Balance.load()).wave(night: 1, seed: 1)
        let sim = try NightSim.make(towers: [0: tower(.archers), 2: tower(.archers)], spawns: wave.spawns)
        sim.runToEnd()
        XCTAssertEqual(sim.outcome, .won)
        XCTAssertTrue((90...180).contains(sim.time), "\(sim.time)")
    }

    /// Mediana de noites com uma torre escolhida para cada terreno e tudo desbloqueado.
    private func median(_ plan: [TowerKind], balance: Balance, seeds: Int = 9) -> Int {
        var nights = Array(repeating: 0, count: seeds)
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: seeds) { i in
            let run = AutoPlayer(balance: balance, plan: plan).playRun(profile: .test, seed: UInt64(i + 1), maxNight: 100)
            lock.lock()
            nights[i] = run.night
            lock.unlock()
        }
        return nights.sorted()[seeds / 2]
    }

    func testNoTowerIsATrapAndMixingPaysOff() throws {
        let balance = try Balance.load()
        func with(_ kind: TowerKind) -> [TowerKind] { [.cannon, .cannon, kind, .cannon, kind, .cannon, kind, .cannon] }
        let cannons = median(with(.cannon), balance: balance)
        let barrels = median(with(.fireBarrels), balance: balance), light = median(with(.holyLight), balance: balance)
        let mixed = median([.cannon, .catapult, .fireBarrels, .holyLight, .catapult, .fireBarrels, .holyLight, .cannon], balance: balance)
        let alone = [TowerKind.catapult, .holyLight, .fireBarrels].map { median(Array(repeating: $0, count: 8), balance: balance) }
        print("equilíbrio: canhões \(cannons), +barris \(barrels), +luz \(light), mistura \(mixed), só catapulta/luz/barris \(alone)")
        XCTAssertGreaterThanOrEqual(barrels, cannons - 2)
        XCTAssertGreaterThanOrEqual(light, cannons - 2)
        XCTAssertGreaterThanOrEqual(mixed, cannons)
        for nights in alone { XCTAssertGreaterThan(nights, 10) }
    }
}
