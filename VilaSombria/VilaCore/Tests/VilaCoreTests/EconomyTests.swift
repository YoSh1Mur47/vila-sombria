import XCTest
@testable import VilaCore

final class EconomyTests: XCTestCase {
    private var economy: Economy!

    override func setUpWithError() throws {
        economy = Economy(balance: try Balance.load())
    }

    func testBalanceFileCoversEveryKind() {
        XCTAssertEqual(Set(economy.balance.towers.keys), Set(TowerKind.allCases))
        XCTAssertEqual(Set(economy.balance.enemies.keys), Set(EnemyKind.allCases))
        XCTAssertEqual(TowerKind.allCases.count, 5)
        XCTAssertEqual(EnemyKind.allCases.count, 9)
    }

    func testFirstLevelUsesBaseDamage() {
        XCTAssertEqual(economy.damage(.archers, level: 1), 8)
    }

    func testDamageAndCostAlwaysRise() {
        for kind in TowerKind.allCases {
            for level in 1..<100 {
                XCTAssertGreaterThan(economy.damage(kind, level: level + 1), economy.damage(kind, level: level))
                XCTAssertGreaterThan(economy.upgradeCost(kind, from: level + 1), economy.upgradeCost(kind, from: level))
            }
        }
    }

    func testLookChangesAtTheChosenLevels() {
        XCTAssertEqual([1, 5, 10, 20, 35, 50, 500].map(economy.look(level:)), [0, 1, 2, 3, 4, 5, 5])
        XCTAssertEqual([4, 9, 19, 34, 49].map(economy.look(level:)), [0, 1, 2, 3, 4])
    }

    func testPowerGrowsEveryFiveLevels() {
        XCTAssertEqual(economy.powerMultiplier(level: 4), 1)
        XCTAssertEqual(economy.powerMultiplier(level: 5), 1.25)
        XCTAssertEqual(economy.powerMultiplier(level: 10), 1.5)
    }

    func testHugeLevelsAndNightsStayFinite() {
        let n = 100_000
        let values = [
            economy.damage(.cannon, level: n), economy.upgradeCost(.cannon, from: n),
            economy.enemyHP(.dragon, night: n), economy.enemyGold(.dragon, night: n),
            economy.nightBonus(night: n), economy.villagerCost(night: n),
        ]
        for value in values {
            XCTAssertTrue(value.isFinite)
            XCTAssertLessThanOrEqual(value, 1e15)
        }
    }
}
