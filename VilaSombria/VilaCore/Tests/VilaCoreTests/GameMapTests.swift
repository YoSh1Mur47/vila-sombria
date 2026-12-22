import XCTest
@testable import VilaCore

final class GameMapTests: XCTestCase {
    private let path = Path(points: [Vec2(x: 0, y: 0), Vec2(x: 10, y: 0), Vec2(x: 10, y: 10)])

    func testPositionFollowsCorners() {
        XCTAssertEqual(path.length, 20)
        XCTAssertEqual(path.position(at: 15), Vec2(x: 10, y: 5))
    }

    func testPositionIsClampedToEnds() {
        XCTAssertEqual(path.position(at: 0), Vec2(x: 0, y: 0))
        XCTAssertEqual(path.position(at: -5), Vec2(x: 0, y: 0))
        XCTAssertEqual(path.position(at: 999), Vec2(x: 10, y: 10))
    }

    func testVillageHasEightLots() {
        XCTAssertEqual(GameMap.village.lots.count, 8)
    }

    func testGiantPathIsShorterAndEndsAtTheBell() {
        let map = GameMap.village
        XCTAssertLessThan(map.giantPath.length, map.mainPath.length)
        XCTAssertEqual(map.giantPath.position(at: .infinity), map.mainPath.position(at: .infinity))
    }

    func testLotsStayClearOfBothPaths() {
        let map = GameMap.village
        for path in [map.mainPath, map.giantPath] {
            for lot in map.lots {
                for step in stride(from: 0, through: path.length, by: 2) {
                    XCTAssertGreaterThanOrEqual(path.position(at: step).distance(to: lot), 35)
                }
            }
        }
    }
}
