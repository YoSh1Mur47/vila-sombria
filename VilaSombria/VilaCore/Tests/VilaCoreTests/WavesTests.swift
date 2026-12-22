import XCTest
@testable import VilaCore

final class WavesTests: XCTestCase {
    private var builder: WaveBuilder!
    private var balance: Balance!

    override func setUpWithError() throws {
        balance = try Balance.load()
        builder = WaveBuilder(balance: balance)
    }

    func testRefundHasNoRoundingLoss() {
        XCTAssertEqual(RunState.refund(for: Tower(kind: .catapult, level: 1, hasVillager: true, goldSpent: 90)), 63)
    }

    func testSameSeedGivesSameWave() {
        for night in [3, 15, 30] {
            let a = builder.wave(night: night, seed: 42), b = builder.wave(night: night, seed: 42)
            XCTAssertEqual(a.spawns.map(\.kind), b.spawns.map(\.kind))
            XCTAssertEqual(a.spawns.map(\.time), b.spawns.map(\.time))
            XCTAssertEqual(a.rule, b.rule)
        }
        XCTAssertNotEqual(builder.wave(night: 15, seed: 1).spawns.map(\.kind), builder.wave(night: 15, seed: 2).spawns.map(\.kind))
    }

    func testFirstNightIsTenSkeletonsInNinetySeconds() {
        let wave = builder.wave(night: 1, seed: 7)
        XCTAssertEqual(wave.spawns.map(\.kind), Array(repeating: .skeleton, count: 10))
        XCTAssertEqual(wave.spawns.first?.time, 0)
        XCTAssertEqual(wave.spawns.last!.time, 90, accuracy: 0.001)
    }

    func testBossesRotateEveryTenNights() {
        XCTAssertEqual([10, 20, 30, 40, 50].map { builder.wave(night: $0, seed: 1).boss }, [.undeadKing, .giant, .dragon, .undeadKing, .giant])
        let wave = builder.wave(night: 10, seed: 1)
        XCTAssertEqual(wave.spawns.count, 28)
        XCTAssertEqual(wave.spawns.filter { $0.kind.isBoss }.count, 1)
        XCTAssertEqual(wave.spawns.first { $0.kind.isBoss }!.time, 45, accuracy: 5)
    }

    func testEnemiesRespectTheirFirstNight() {
        for night in 1...40 {
            for seed in 1...20 as ClosedRange<UInt64> {
                for spawn in builder.wave(night: night, seed: seed).spawns {
                    XCTAssertGreaterThanOrEqual(night, balance.enemies[spawn.kind]!.firstNight)
                }
            }
        }
    }

    func testSpecialRulesOnlyFromNightElevenAndNeverWithBoss() {
        var seen = Set<NightRule>()
        for seed in 1...50 as ClosedRange<UInt64> {
            for night in 1...40 {
                let wave = builder.wave(night: night, seed: seed)
                if night <= 10 || night % 10 == 0 { XCTAssertNil(wave.rule) }
                if wave.rule == .wolfPack { XCTAssertEqual(Set(wave.spawns.map(\.kind)), [.wolf]) }
                if let rule = wave.rule { seen.insert(rule) }
            }
        }
        XCTAssertEqual(seen, [.fog, .bloodMoon, .wolfPack])
    }

    func testCountStopsAtSixtyAndPreviewAddsUp() {
        let wave = builder.wave(night: 500, seed: 3)
        XCTAssertEqual(wave.spawns.count, 60)
        XCTAssertEqual(wave.preview.values.reduce(0, +), 60)
    }
}
