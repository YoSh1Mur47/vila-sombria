/// Mapa em coordenadas 0...1000 por 0...460, com a origem em baixo à esquerda.
public struct GameMap: Sendable {
    public static let size = Vec2(x: 1000, y: 460)

    public let lots: [Vec2]
    public let mainPath: Path
    public let giantPath: Path

    public static let village = GameMap(
        lots: [
            Vec2(x: 150, y: 165), Vec2(x: 215, y: 60), Vec2(x: 325, y: 150), Vec2(x: 400, y: 280),
            Vec2(x: 390, y: 385), Vec2(x: 575, y: 175), Vec2(x: 640, y: 65), Vec2(x: 810, y: 185),
        ],
        mainPath: Path(points: [
            Vec2(x: 0, y: 110), Vec2(x: 270, y: 110), Vec2(x: 270, y: 330), Vec2(x: 520, y: 330),
            Vec2(x: 520, y: 120), Vec2(x: 760, y: 120), Vec2(x: 760, y: 250), Vec2(x: 940, y: 250),
        ]),
        giantPath: Path(points: [
            Vec2(x: 0, y: 110), Vec2(x: 270, y: 110), Vec2(x: 270, y: 225),
            Vec2(x: 760, y: 225), Vec2(x: 760, y: 250), Vec2(x: 940, y: 250),
        ])
    )
}
