import XCTest
@testable import VilaCore

final class EnemyTraitsTests: XCTestCase {
    /// Dano que um único disparo faz a um inimigo parado em frente ao terreno 0.
    private func oneShot(_ kind: TowerKind, on enemy: EnemyKind) throws -> Double {
        let sim = try NightSim.make(towers: [0: tower(kind)])
        let id = sim.place(enemy, at: 150)
        sim.tick()
        return 1000 - sim.enemy(id)!.hp
    }

    func testCatapultHitsAnArea() throws {
        let sim = try NightSim.make(towers: [0: tower(.catapult)])
        let front = sim.place(.skeleton, at: 150), close = sim.place(.skeleton, at: 110), far = sim.place(.skeleton, at: 100)
        sim.tick()
        XCTAssertEqual([front, close, far].map { sim.enemy($0)!.hp }, [964, 964, 1000])
    }

    func testArmour() throws {
        XCTAssertEqual(try oneShot(.archers, on: .blackKnight), 2, accuracy: 0.001)
        XCTAssertEqual(try oneShot(.catapult, on: .blackKnight), 21.6, accuracy: 0.001)
        XCTAssertEqual(try oneShot(.cannon, on: .blackKnight), 55, accuracy: 0.001)
    }

    func testSpectreOnlyFearsHolyLight() throws {
        XCTAssertEqual(try oneShot(.cannon, on: .spectre), 27.5, accuracy: 0.001)
        XCTAssertEqual(try oneShot(.archers, on: .spectre), 4, accuracy: 0.001)
        XCTAssertEqual(try oneShot(.holyLight, on: .spectre), 8, accuracy: 0.001)
    }

    func testFireBurnsOverTimeAndDoesNotStack() throws {
        for towers in [[0: tower(.fireBarrels)], [0: tower(.fireBarrels), 1: tower(.fireBarrels)]] {
            let sim = try NightSim.make(towers: towers)
            let id = sim.place(.skeleton, at: 180)
            sim.run(seconds: 2)
            XCTAssertEqual(sim.enemy(id)!.hp, 952, accuracy: 0.8)
        }
    }

    func testFireGoesOutAfterThreeSeconds() throws {
        let sim = try NightSim.make(towers: [0: tower(.fireBarrels)])
        let id = sim.place(.skeleton, at: 150)
        sim.tick()
        sim.run.lots[0] = nil
        sim.run(seconds: 10)
        XCTAssertEqual(sim.enemy(id)!.hp, 928, accuracy: 0.8)
        XCTAssertTrue(sim.fires.isEmpty)
    }

    func testGhoulStopsKillsTheVillagerAndMovesOn() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers)])
        let id = sim.place(.ghoul, at: 100, hp: 1e6, frozen: false)
        sim.run(seconds: 3)
        let stopped = sim.enemy(id)!.distance
        XCTAssertLessThan(stopped, 150)
        XCTAssertTrue(sim.run.lots[0]!.hasVillager)
        let events = sim.run(seconds: 2)
        XCTAssertTrue(events.contains(.villagerDied(lot: 0)))
        XCTAssertFalse(sim.run.lots[0]!.hasVillager)
        XCTAssertGreaterThan(sim.enemy(id)!.distance, stopped)
    }

    func testKillingTheGhoulInTimeSavesTheVillager() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers)])
        let id = sim.place(.ghoul, at: 120, hp: 1e6, frozen: false)
        sim.run(seconds: 3)
        sim.change(id) { $0.hp = 0 }
        sim.run(seconds: 5)
        XCTAssertTrue(sim.run.lots[0]!.hasVillager)
    }

    func testGhoulIgnoresTowersWithoutVillager() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers, villager: false)])
        let id = sim.place(.ghoul, at: 100, hp: 1e6, frozen: false)
        sim.run(seconds: 2)
        XCTAssertEqual(sim.enemy(id)!.distance, 200, accuracy: 0.01)
    }

    func testNecromancerRaisesEachSkeletonOnceAndWithoutGold() throws {
        let sim = try NightSim.make()
        sim.place(.necromancer, at: 700)
        let first = sim.place(.skeleton, at: 650, hp: 40)
        sim.place(.skeleton, at: 300, hp: 40)
        for i in sim.enemies.indices where sim.enemies[i].kind == .skeleton { sim.enemies[i].hp = 0 }
        sim.tick()
        let gold = sim.run.gold
        XCTAssertGreaterThan(gold, 0)
        XCTAssertNil(sim.enemy(first))
        sim.run(seconds: 5)
        let raised = sim.enemies.filter { $0.kind == .skeleton }
        XCTAssertEqual(raised.count, 1)
        XCTAssertEqual(raised.first?.hp, 20)
        sim.change(raised[0].id) { $0.hp = 0 }
        sim.run(seconds: 20)
        XCTAssertEqual(sim.enemies.count, 1)
        XCTAssertEqual(sim.run.gold, gold)
    }

    func testNeverMoreThanEightyAlive() throws {
        let sim = try NightSim.make(spawns: Array(repeating: (0, .wolf), count: 90))
        sim.tick()
        XCTAssertEqual(sim.enemies.count, 80)
        sim.enemies[0].hp = 0
        sim.run(seconds: 0.1)
        XCTAssertEqual(sim.enemies.count, 80)
    }
}
