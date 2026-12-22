public struct Vec2: Codable, Equatable, Sendable {
    public var x, y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public func distance(to other: Vec2) -> Double {
        let dx = x - other.x, dy = y - other.y
        return (dx * dx + dy * dy).squareRoot()
    }
}

/// Linha quebrada percorrida pelos inimigos, medida em distância desde o início.
public struct Path: Sendable {
    public let points: [Vec2]
    public let length: Double
    private let starts: [Double]

    public init(points: [Vec2]) {
        precondition(points.count >= 2, "um caminho precisa de dois pontos")
        self.points = points
        var starts = [0.0]
        for (a, b) in zip(points, points.dropFirst()) {
            starts.append(starts.last! + a.distance(to: b))
        }
        self.starts = starts
        length = starts.last!
    }

    public func position(at distance: Double) -> Vec2 {
        if distance <= 0 { return points[0] }
        if distance >= length { return points[points.count - 1] }
        let i = starts.lastIndex { $0 <= distance }!
        let a = points[i], b = points[i + 1]
        let t = (distance - starts[i]) / (starts[i + 1] - starts[i])
        return Vec2(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }
}
