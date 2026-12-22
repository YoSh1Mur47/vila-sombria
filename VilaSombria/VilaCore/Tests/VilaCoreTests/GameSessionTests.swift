import XCTest
@testable import VilaCore

final class GameSessionTests: XCTestCase {
    private var directory: URL!
    private var session: GameSession!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        session = try open()
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    private func open() throws -> GameSession {
        GameSession(balance: try Balance.load(), store: SaveStore(directory: directory), makeSeed: { 5 })
    }

    private func playNight() {
        session.startNight()
        while session.screen == .night { session.advance(by: 1.0 / 60) }
    }

    func testShortNumbers() {
        let cases: [(Double, String)] = [
            (0, "0"), (999, "999"), (1234, "1,2 mil"), (2000, "2 mil"), (999_999, "999 mil"), (1_200_000, "1,2 M"),
            (3_400_000_000, "3,4 mM"), (5e12, "5 B"), (1e15, "1000 B"),
        ]
        for (value, text) in cases { XCTAssertEqual(shortNumber(value), text) }
    }

    func testDayActionsAreSavedAtOnce() throws {
        XCTAssertEqual(session.screen, .title)
        XCTAssertFalse(session.canContinue)
        session.newRun()
        XCTAssertEqual(session.screen, .day)
        XCTAssertTrue(session.build(.archers, lot: 0))
        XCTAssertFalse(session.build(.archers, lot: 0))
        session = try open()
        XCTAssertTrue(session.canContinue)
        session.continueRun()
        XCTAssertEqual(session.run?.lots[0]?.kind, .archers)
        XCTAssertEqual(session.gold, 50)
    }

    func testWinningShowsTheResultAndUnlocksTheCatapult() throws {
        session.newRun()
        session.build(.archers, lot: 0)
        session.build(.archers, lot: 2)
        playNight()
        guard case .nightResult(let result) = session.screen else { return XCTFail("\(session.screen)") }
        XCTAssertEqual(result.night, 1)
        XCTAssertGreaterThan(result.goldEarned, 40)
        XCTAssertEqual(result.unlocked, [.catapult])
        session.startDay()
        XCTAssertEqual(session.screen, .day)
        XCTAssertEqual(session.run?.night, 2)
        session = try open()
        XCTAssertEqual(session.profile.unlocked, [.archers, .catapult])
        session.continueRun()
        XCTAssertEqual(session.run?.night, 2)
    }

    func testLosingEndsTheRunForGood() throws {
        session.newRun()
        while true {
            playNight()
            guard case .nightResult = session.screen else { break }
            session.startDay()
        }
        guard case .runOver(let over) = session.screen else { return XCTFail("\(session.screen)") }
        XCTAssertGreaterThan(over.night, 1)
        XCTAssertEqual(over.souls, over.night - 1)
        XCTAssertTrue(over.isRecord)
        XCTAssertNil(session.run)
        session = try open()
        XCTAssertFalse(session.canContinue)
        XCTAssertEqual(session.profile.bestNight, over.night)
        XCTAssertEqual(session.profile.souls, over.souls)
    }

    func testClosingTheAppDuringTheNightReturnsToThatDay() throws {
        session.newRun()
        session.build(.archers, lot: 0)
        let wave = session.nextWave?.spawns.map(\.kind)
        session.startNight()
        for _ in 0..<600 { session.advance(by: 1.0 / 60) }
        session = try open()
        session.continueRun()
        XCTAssertEqual(session.screen, .day)
        XCTAssertEqual(session.run?.night, 1)
        XCTAssertEqual(session.gold, 50)
        XCTAssertEqual(session.nextWave?.spawns.map(\.kind), wave)
    }

    func testPauseAndLongGapsDoNotMakeEnemiesJump() {
        session.newRun()
        session.startNight()
        session.advance(by: 1.0 / 60)
        let time = session.sim!.time
        session.pause()
        XCTAssertTrue(session.advance(by: 10).isEmpty)
        XCTAssertEqual(session.sim!.time, time)
        session.resume()
        session.advance(by: 3600)
        XCTAssertEqual(session.sim!.time, time + 5.0 / 60, accuracy: 0.0001)
        session.advance(by: 0)
        XCTAssertEqual(session.sim!.time, time + 5.0 / 60, accuracy: 0.0001)
    }

    func testTimeRunsAtTheSameSpeedOnAnyScreen() {
        session.newRun()
        session.startNight()
        for _ in 0..<120 { session.advance(by: 1.0 / 120) }
        XCTAssertEqual(session.sim!.time, 1, accuracy: 0.03)
    }

    func testGivingUpAndStartingOverPaySouls() throws {
        session.newRun()
        session.startNight()
        session.giveUp()
        guard case .runOver(let over) = session.screen else { return XCTFail("\(session.screen)") }
        XCTAssertEqual(over.souls, 0)
        XCTAssertFalse(session.canContinue)
        session.newRun()
        session.jump(toNight: 10, gold: 1e6)
        XCTAssertEqual(session.nextWave?.boss, .undeadKing)
        session.newRun()
        XCTAssertEqual(session.run?.night, 1)
    }

    func testBuyingUpgradesIsSaved() throws {
        var rich = Profile()
        rich.souls = 5
        try SaveStore(directory: directory).save(rich, nil)
        session = try open()
        XCTAssertTrue(session.buy(.startingGold))
        XCTAssertFalse(session.buy(.startingGold))
        session = try open()
        XCTAssertEqual(session.profile.level(.startingGold), 1)
        session.newRun()
        XCTAssertEqual(session.gold, 120)
    }

    func testJumpingToANightNeverTouchesTheRealProgress() throws {
        session.newRun()
        let before = session.profile
        session.jump(toNight: 60, gold: 1e6)
        XCTAssertEqual(session.unlocked, Set(TowerKind.allCases))
        XCTAssertTrue(session.build(.cannon, lot: 0))
        session = try open()
        session.continueRun()
        XCTAssertTrue(session.swap(lot: 0, to: .fireBarrels), "a partida de teste continua com tudo desbloqueado")
        session.giveUp()
        guard case .runOver(let over) = session.screen else { return XCTFail("\(session.screen)") }
        XCTAssertEqual(over.souls, 0)
        XCTAssertFalse(over.isRecord)
        XCTAssertEqual(session.profile, before)
        XCTAssertEqual(try open().profile, before)
        session.newRun()
        XCTAssertEqual(session.unlocked, [.archers])
    }
}
