import XCTest
@testable import VilaCore

final class PowersTests: XCTestCase {
    /// Usa o poder antes de a noite avançar, para não misturar com os disparos normais.
    private func hpAfterPower(_ kind: TowerKind, level: Int = 1, enemiesAt distances: [Double]) throws -> [Double] {
        let sim = try NightSim.make(towers: [0: tower(kind, level: level)])
        let ids = distances.map { sim.place(.skeleton, at: $0) }
        XCTAssertTrue(sim.activatePower(lot: 0))
        return ids.map { sim.enemy($0)!.hp }
    }

    func testArrowRain() throws {
        XCTAssertEqual(try hpAfterPower(.archers, enemiesAt: [150, 85, 75]), [952, 952, 1000])
    }

    func testBoulderHurtsAndStuns() throws {
        let sim = try NightSim.make(towers: [0: tower(.catapult)])
        let id = sim.place(.skeleton, at: 150, frozen: false), boss = sim.place(.undeadKing, at: 100, frozen: false)
        XCTAssertTrue(sim.activatePower(lot: 0))
        XCTAssertEqual(sim.enemy(id)!.hp, 892)
        XCTAssertEqual(sim.enemy(id)!.stunLeft, 2)
        XCTAssertEqual(sim.enemy(boss)!.stunLeft, 1)
        sim.run(seconds: 1.9)
        XCTAssertEqual(sim.enemy(id)!.distance, 150)
        sim.run(seconds: 0.5)
        XCTAssertGreaterThan(sim.enemy(id)!.distance, 150)
    }

    func testHolyFlashStopsEveryoneInRangeLongerAtLevelFive() throws {
        for (level, seconds) in [(1, 3.0), (5, 3.75)] {
            let sim = try NightSim.make(towers: [0: tower(.holyLight, level: level)])
            let near = sim.place(.skeleton, at: 100), far = sim.place(.skeleton, at: 700)
            XCTAssertTrue(sim.activatePower(lot: 0))
            XCTAssertEqual(sim.enemy(near)!.stunLeft, seconds)
            XCTAssertEqual(sim.enemy(far)!.stunLeft, 0)
        }
    }

    func testCannonShotGoesAlongTheQueue() throws {
        XCTAssertEqual(try hpAfterPower(.cannon, enemiesAt: [200, 110, 105]), [725, 725, 1000])
    }

    func testWallOfFireBurnsForSixSeconds() throws {
        let sim = try NightSim.make(towers: [0: tower(.fireBarrels)])
        let id = sim.place(.skeleton, at: 150), side = sim.place(.skeleton, at: 95), far = sim.place(.skeleton, at: 50)
        XCTAssertTrue(sim.activatePower(lot: 0))
        sim.run.lots[0] = nil
        sim.run(seconds: 10)
        XCTAssertEqual(sim.enemy(id)!.hp, 568, accuracy: 1.5)
        XCTAssertEqual(sim.enemy(side)!.hp, 568, accuracy: 1.5)
        XCTAssertEqual(sim.enemy(far)!.hp, 1000)
    }

    func testPowerGrowsAtLevelFive() throws {
        let hp = try hpAfterPower(.archers, level: 5, enemiesAt: [150])[0]
        let economy = Economy(balance: try Balance.load())
        XCTAssertEqual(1000 - hp, economy.damage(.archers, level: 5) * 6 * 1.25, accuracy: 0.001)
    }

    func testPowerWithoutTargetIsNotSpent() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers)])
        sim.place(.skeleton, at: 900)
        XCTAssertFalse(sim.activatePower(lot: 0))
        XCTAssertFalse(sim.activatePower(lot: 1))
        XCTAssertEqual(sim.powerReadiness(lot: 0), 1)
    }

    func testPowerRecharges() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers)])
        sim.place(.skeleton, at: 150, hp: 1e6)
        XCTAssertTrue(sim.activatePower(lot: 0))
        XCTAssertFalse(sim.activatePower(lot: 0))
        XCTAssertTrue(sim.tick().contains(.powerUsed(lot: 0)))
        sim.run(seconds: 9)
        XCTAssertEqual(sim.powerReadiness(lot: 0), 0.5, accuracy: 0.01)
        sim.run(seconds: 9)
        XCTAssertTrue(sim.activatePower(lot: 0))
    }
}
