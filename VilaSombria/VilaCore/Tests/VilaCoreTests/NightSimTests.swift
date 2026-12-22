import XCTest
@testable import VilaCore

final class NightSimTests: XCTestCase {
    // O terreno 0 está em (150, 165); o caminho passa por (150, 110) à distância 150.

    func testUndefendedSkeletonTakesOneLife() throws {
        let sim = try NightSim.make(spawns: [(0, .skeleton)])
        let events = sim.runToEnd()
        XCTAssertEqual(sim.run.bellLives, 19)
        XCTAssertEqual(sim.outcome, .won)
        XCTAssertEqual(sim.run.score, 0)
        XCTAssertEqual(events.filter { if case .reachedBell = $0 { return true } else { return false } }.count, 1)
    }

    func testBossAtTheBellEndsTheRun() throws {
        let sim = try NightSim.make(night: 10, spawns: [(0, .undeadKing)])
        sim.runToEnd()
        XCTAssertEqual(sim.run.bellLives, 0)
        XCTAssertEqual(sim.outcome, .lost)
        XCTAssertEqual(sim.run.night, 10)
    }

    func testTowerOnlyShootsInRange() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers)])
        let far = sim.place(.skeleton, at: 800)
        sim.run(seconds: 2)
        XCTAssertEqual(sim.enemy(far)?.hp, 1000)
        let near = sim.place(.skeleton, at: 150)
        sim.run(seconds: 0.5)
        XCTAssertEqual(sim.enemy(near)?.hp, 992)
    }

    func testTowerAimsAtTheEnemyClosestToTheBell() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers)])
        let back = sim.place(.skeleton, at: 120), front = sim.place(.skeleton, at: 200)
        sim.run(seconds: 0.5)
        XCTAssertEqual(sim.enemy(back)?.hp, 1000)
        XCTAssertEqual(sim.enemy(front)?.hp, 992)
    }

    func testTowerWithoutVillagerDoesHalfDamage() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers, villager: false)])
        let id = sim.place(.skeleton, at: 150)
        sim.run(seconds: 0.5)
        XCTAssertEqual(sim.enemy(id)?.hp, 996)
    }

    func testKillPaysGoldAndScoreAndWinningAdvancesTheNight() throws {
        let sim = try NightSim.make(night: 3, towers: [0: tower(.archers, level: 20)], spawns: [(0, .skeleton)])
        let economy = Economy(balance: try Balance.load())
        sim.runToEnd()
        XCTAssertEqual(sim.outcome, .won)
        XCTAssertEqual(sim.run.gold, economy.enemyGold(.skeleton, night: 3) + economy.nightBonus(night: 3))
        XCTAssertEqual(sim.run.score, 30)
        XCTAssertEqual(sim.run.night, 4)
        XCTAssertFalse(sim.run.isNight)
        XCTAssertEqual(sim.run.bellLives, 20)
    }

    func testKillingABossCountsTenfold() throws {
        let sim = try NightSim.make(night: 10, spawns: [(0, .undeadKing)])
        sim.tick()
        sim.enemies[0].hp = 0
        sim.tick()
        XCTAssertEqual(sim.run.score, 1000)
        XCTAssertEqual(sim.run.bossesKilled, 1)
        XCTAssertEqual(sim.outcome, .won)
    }

    func testNothingHappensAfterTheEnd() throws {
        let sim = try NightSim.make(lives: 1, spawns: [(0, .skeleton), (60, .skeleton)])
        XCTAssertTrue(sim.run.isNight)
        sim.runToEnd()
        XCTAssertEqual(sim.outcome, .lost)
        let run = sim.run, time = sim.time
        XCTAssertTrue(sim.run(seconds: 60).isEmpty)
        XCTAssertEqual(sim.run, run)
        XCTAssertEqual(sim.time, time)
    }
}
