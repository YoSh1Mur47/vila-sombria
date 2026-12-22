import XCTest
@testable import VilaCore

final class RunStateTests: XCTestCase {
    private var economy: Economy!
    private let all = Set(TowerKind.allCases)

    override func setUpWithError() throws {
        economy = Economy(balance: try Balance.load())
    }

    private func run(gold: Double) -> RunState {
        RunState(gold: gold, bellLives: 20, seed: 1)
    }

    private func assertThrows(_ expected: DayError, _ body: @autoclosure () throws -> Void, line: UInt = #line) {
        XCTAssertThrowsError(try body(), line: line) { XCTAssertEqual($0 as? DayError, expected, line: line) }
    }

    func testBuildingSpendsGoldAndAddsVillager() throws {
        var state = run(gold: 100)
        try state.build(.archers, lot: 0, unlocked: all, economy: economy)
        XCTAssertEqual(state.gold, 50)
        XCTAssertEqual(state.lots[0], Tower(kind: .archers, level: 1, hasVillager: true, goldSpent: 50))
        XCTAssertEqual(state.lots.count, 8)
    }

    func testNothingChangesAtNight() throws {
        var state = run(gold: 1000)
        try state.build(.archers, lot: 0, unlocked: all, economy: economy)
        state.lots[0]?.hasVillager = false
        state.isNight = true
        let before = state
        assertThrows(.isNight, try state.build(.archers, lot: 1, unlocked: all, economy: economy))
        assertThrows(.isNight, try state.upgrade(lot: 0, economy: economy))
        assertThrows(.isNight, try state.swap(lot: 0, to: .cannon, unlocked: all, economy: economy))
        assertThrows(.isNight, try state.replaceVillager(lot: 0, economy: economy))
        XCTAssertEqual(state, before)
    }

    func testInvalidBuildsAreRefused() throws {
        var state = run(gold: 60)
        assertThrows(.locked, try state.build(.cannon, lot: 0, unlocked: [.archers], economy: economy))
        assertThrows(.notEnoughGold, try state.build(.cannon, lot: 0, unlocked: all, economy: economy))
        try state.build(.archers, lot: 0, unlocked: all, economy: economy)
        assertThrows(.lotOccupied, try state.build(.archers, lot: 0, unlocked: all, economy: economy))
        XCTAssertEqual(state.gold, 10)
    }

    func testSecondUpgradeWithoutGoldIsRefused() throws {
        var state = run(gold: 50)
        try state.build(.archers, lot: 0, unlocked: all, economy: economy)
        state.gold = economy.upgradeCost(.archers, from: 1)
        try state.upgrade(lot: 0, economy: economy)
        assertThrows(.notEnoughGold, try state.upgrade(lot: 0, economy: economy))
        XCTAssertEqual(state.lots[0]?.level, 2)
        XCTAssertEqual(state.gold, 0)
        XCTAssertEqual(state.lots[0]?.goldSpent, 50 + economy.upgradeCost(.archers, from: 1))
        assertThrows(.lotEmpty, try state.upgrade(lot: 1, economy: economy))
    }

    func testSwapRefundsSeventyPercent() throws {
        var state = run(gold: 50)
        try state.build(.archers, lot: 0, unlocked: all, economy: economy)
        state.gold = 60
        try state.swap(lot: 0, to: .catapult, unlocked: all, economy: economy)
        XCTAssertEqual(state.gold, 5)
        XCTAssertEqual(state.lots[0], Tower(kind: .catapult, level: 1, hasVillager: true, goldSpent: 90))
    }

    func testRefusedSwapChangesNothing() throws {
        var state = run(gold: 50)
        try state.build(.archers, lot: 0, unlocked: all, economy: economy)
        let before = state
        assertThrows(.notEnoughGold, try state.swap(lot: 0, to: .catapult, unlocked: all, economy: economy))
        assertThrows(.sameKind, try state.swap(lot: 0, to: .archers, unlocked: all, economy: economy))
        assertThrows(.locked, try state.swap(lot: 0, to: .catapult, unlocked: [.archers], economy: economy))
        assertThrows(.lotEmpty, try state.swap(lot: 1, to: .catapult, unlocked: all, economy: economy))
        XCTAssertEqual(state, before)
    }

    func testReplacingVillager() throws {
        var state = run(gold: 70)
        try state.build(.archers, lot: 0, unlocked: all, economy: economy)
        assertThrows(.villagerAlive, try state.replaceVillager(lot: 0, economy: economy))
        state.lots[0]?.hasVillager = false
        try state.replaceVillager(lot: 0, economy: economy)
        XCTAssertEqual(state.gold, 0)
        XCTAssertEqual(state.lots[0], Tower(kind: .archers, level: 1, hasVillager: true, goldSpent: 50))
    }
}
