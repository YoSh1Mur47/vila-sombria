import XCTest
@testable import VilaCore

final class SaveStoreTests: XCTestCase {
    private var directory: URL!
    private var store: SaveStore!
    private var file: URL { directory.appendingPathComponent("save.json") }
    private var corrupt: URL { directory.appendingPathComponent("save.corrupt.json") }

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        store = SaveStore(directory: directory)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
    }

    private func sample() throws -> (Profile, RunState) {
        var profile = Profile.test
        profile.souls = 7
        profile.upgrades = [.damage: 2]
        let balance = try Balance.load()
        var run = profile.newRun(seed: .max, balance: balance)
        try run.build(.archers, lot: 3, unlocked: profile.unlocked, economy: Economy(balance: balance))
        return (profile, run)
    }

    func testRoundTrip() throws {
        let (profile, run) = try sample()
        try store.save(profile, run)
        XCTAssertEqual(store.load().0, profile)
        XCTAssertEqual(store.load().1, run)
        try store.save(profile, nil)
        XCTAssertNil(store.load().1)
    }

    func testMissingFileGivesFreshProfile() {
        XCTAssertEqual(store.load().0, Profile())
        XCTAssertNil(store.load().1)
        XCTAssertEqual(store.load().0.unlocked, [.archers])
    }

    func testCorruptFileIsKeptAsideAndDoesNotCrash() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("{ estragado".utf8).write(to: file)
        XCTAssertEqual(store.load().0, Profile())
        XCTAssertEqual(try Data(contentsOf: corrupt), Data("{ estragado".utf8))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testImpossibleRunIsDroppedButProfileSurvives() throws {
        var (profile, run) = try sample()
        run.lots = []
        try store.save(profile, run)
        let loaded = store.load()
        XCTAssertEqual(loaded.0, profile)
        XCTAssertNil(loaded.1)
        profile.souls += 1
        try store.save(profile, nil)
        XCTAssertEqual(store.load().0, profile)
    }
}
