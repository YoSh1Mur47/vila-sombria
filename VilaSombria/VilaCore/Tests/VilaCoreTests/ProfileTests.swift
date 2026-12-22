import XCTest
@testable import VilaCore

final class ProfileTests: XCTestCase {
    private let balance = try! Balance.load()

    func testNewRunUsesPermanentUpgrades() {
        var profile = Profile()
        XCTAssertEqual(profile.newRun(seed: 1, balance: balance), RunState(gold: 100, bellLives: 20, seed: 1))
        profile.upgrades = [.startingGold: 3, .bellLives: 3]
        XCTAssertEqual(profile.newRun(seed: 1, balance: balance), RunState(gold: 160, bellLives: 26, seed: 1))
    }

    func testDamageAndCooldownUpgradesReachTheBattle() throws {
        var profile = Profile.test
        profile.upgrades = [.damage: 3, .cooldown: 3]
        let sim = try NightSim.make(towers: [0: tower(.archers)], profile: profile)
        let id = sim.place(.skeleton, at: 150)
        sim.tick()
        XCTAssertEqual(sim.enemy(id)!.hp, 1000 - 8 * 1.3, accuracy: 0.001)
        XCTAssertEqual(sim.powerCooldown(of: tower(.archers)), 18 * 0.95 * 0.95 * 0.95, accuracy: 0.001)
        profile.upgrades[.cooldown] = 100
        XCTAssertEqual(profile.cooldownFactor, 0.4)
    }

    func testFinishPaysSoulsForNightsSurvivedAndKeepsRecords() {
        var profile = Profile()
        var run = profile.newRun(seed: 1, balance: balance)
        XCTAssertEqual(profile.finish(run), 0, "desistir logo na noite 1 não dá almas")
        run.night = 14
        run.bossesKilled = 1
        run.score = 900
        XCTAssertEqual(profile.finish(run), 18)
        XCTAssertEqual([profile.souls, profile.bestNight, profile.bestScore], [18, 14, 900])
        run.night = 5
        run.score = 100
        profile.finish(run)
        XCTAssertEqual([profile.bestNight, profile.bestScore], [14, 900])
    }

    func testUnlocksStayForever() {
        var profile = Profile()
        XCTAssertEqual(profile.unlock(reaching: 1, balance: balance), [])
        XCTAssertEqual(profile.unlock(reaching: 2, balance: balance), [.catapult])
        XCTAssertEqual(profile.unlock(reaching: 2, balance: balance), [])
        XCTAssertEqual(profile.unlock(reaching: 6, balance: balance), [.holyLight, .cannon])
        XCTAssertEqual(profile.unlock(reaching: 1, balance: balance), [])
        XCTAssertEqual(profile.unlocked, [.archers, .catapult, .holyLight, .cannon])
    }

    func testBuyingUpgrades() {
        var profile = Profile()
        profile.souls = 14
        XCTAssertEqual(profile.upgradeCost(.damage), 5)
        XCTAssertTrue(profile.buy(.damage))
        XCTAssertEqual(profile.upgradeCost(.damage), 10)
        XCTAssertFalse(profile.buy(.damage))
        XCTAssertEqual(profile.souls, 9)
        XCTAssertEqual(profile.upgrades[.damage], 1)
        profile.upgrades[.damage] = 100
        XCTAssertFalse(profile.buy(.damage))
    }
}
