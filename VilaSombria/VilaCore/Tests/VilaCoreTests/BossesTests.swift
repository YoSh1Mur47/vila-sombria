import XCTest
@testable import VilaCore

final class BossesTests: XCTestCase {
    private func skeletons(_ sim: NightSim) -> [Enemy] { sim.enemies.filter { $0.kind == .skeleton } }

    func testKingRaisesVillagersWhoDiedBeforeAndAfterHim() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers), 1: tower(.archers)], spawns: [(1, .undeadKing)])
        sim.killVillager(lot: 0)
        sim.run(seconds: 0.5)
        XCTAssertEqual(skeletons(sim).count, 0)
        sim.run(seconds: 1)
        XCTAssertEqual(skeletons(sim).count, 1)
        XCTAssertTrue(skeletons(sim)[0].isRaised)
        sim.killVillager(lot: 1)
        XCTAssertEqual(skeletons(sim).count, 2)
    }

    func testKingSilencesNearbyPowersOnceAtHalfLife() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers), 7: tower(.archers)])
        let king = sim.place(.undeadKing, at: 150, hp: 1e6)
        sim.change(king) { $0.hp = 0.6e6 }
        XCTAssertFalse(sim.run(seconds: 1).contains(.silenced(lot: 0)))
        sim.change(king) { $0.hp = 0.4e6 }
        let events = sim.tick()
        XCTAssertTrue(events.contains(.silenced(lot: 0)))
        XCTAssertFalse(events.contains(.silenced(lot: 7)))
        XCTAssertTrue(sim.isSilenced(lot: 0))
        XCTAssertFalse(sim.activatePower(lot: 0))
        XCTAssertFalse(sim.run(seconds: 5.1).contains(.silenced(lot: 0)))
        XCTAssertTrue(sim.activatePower(lot: 0))
        XCTAssertFalse(sim.run(seconds: 5).contains(.silenced(lot: 0)))
    }

    func testGiantOpensTheShortPathForThoseWhoFollow() throws {
        let sim = try NightSim.make(spawns: [(0, .skeleton), (1, .giant), (2, .skeleton)])
        sim.run(seconds: 3)
        XCTAssertEqual(sim.enemies.map(\.route), [.main, .giant, .giant])
    }

    func testDragonIgnoresFireAndStun() throws {
        let sim = try NightSim.make(towers: [0: tower(.fireBarrels), 1: tower(.holyLight)])
        sim.place(.dragon, at: 180)
        XCTAssertFalse(sim.activatePower(lot: 0), "sem alvo que arda, o poder não se gasta")
        XCTAssertFalse(sim.activatePower(lot: 1), "sem alvo que pare, o poder não se gasta")
        sim.run.lots[1] = nil
        sim.run(seconds: 2)
        XCTAssertEqual(sim.enemies[0].hp, 1000)
        sim.place(.skeleton, at: 180)
        sim.run.lots[1] = tower(.holyLight)
        XCTAssertTrue(sim.activatePower(lot: 1))
        XCTAssertEqual(sim.enemies[0].stunLeft, 0)
    }

    func testDragonStopsTheNearestTowerForFiveSeconds() throws {
        let sim = try NightSim.make(towers: [0: tower(.archers), 7: tower(.archers)])
        let dragon = sim.place(.dragon, at: 150, hp: 1e6)
        XCTAssertTrue(sim.run(seconds: 6.1).contains(.burned(lot: 0)))
        XCTAssertTrue(sim.isBurned(lot: 0))
        XCTAssertFalse(sim.isBurned(lot: 7))
        XCTAssertFalse(sim.activatePower(lot: 0))
        let hp = sim.enemy(dragon)!.hp
        sim.run(seconds: 4.5)
        XCTAssertEqual(sim.enemy(dragon)!.hp, hp)
        sim.run(seconds: 0.6)
        XCTAssertLessThan(sim.enemy(dragon)!.hp, hp)
    }

    func testFogShortensRange() throws {
        // (150, 110) para o terreno 0 em (150, 165): a 100 de distância no caminho, 114 em linha reta.
        for (rule, expected) in [(nil, 992.0), (NightRule.fog, 1000.0)] {
            let sim = try NightSim.make(towers: [0: tower(.archers)], rule: rule)
            let id = sim.place(.skeleton, at: 50)
            sim.tick()
            XCTAssertEqual(sim.enemy(id)!.hp, expected)
        }
    }

    func testBloodMoonIsFasterAndRicher() throws {
        let sim = try NightSim.make(spawns: [(0, .skeleton)], rule: .bloodMoon)
        sim.run(seconds: 1)
        XCTAssertEqual(sim.enemies[0].distance, 45 * 1.3, accuracy: 0.01)
        sim.enemies[0].hp = 0
        sim.tick()
        XCTAssertEqual(sim.run.gold, 4 * 1.5 + 40)
    }
}
