import SpriteKit
import UIKit
import VilaCore

/// Desenha a vila e a batalha com formas simples. As regras estão todas em `VilaCore`.
final class GameScene: SKScene {
    private let session: GameSession
    var onLotTap: (Int) -> Void = { _ in }
    var selectedLot: Int?

    private let world = SKNode()
    private var lots: [LotNode] = []
    private var enemies: [Int: EnemyNode] = [:]
    private var fires: [SKSpriteNode] = []
    private var giantPath = SKShapeNode()
    private var textures: [EnemyKind: SKTexture] = [:]
    private lazy var fireTexture = Self.circleTexture(radius: 40, fill: .orange)
    private var lastTime: TimeInterval?

    init(session: GameSession) {
        self.session = session
        super.init(size: CGSize(width: GameMap.size.x, height: GameMap.size.y))
        scaleMode = .resizeFill
        buildWorld()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("a cena cria-se só por código") }

    // MARK: Construção

    private func buildWorld() {
        addChild(world)
        let map = GameMap.village
        world.addChild(pathNode(map.mainPath, color: UIColor(white: 0.55, alpha: 1), z: 1))
        giantPath = pathNode(map.giantPath, color: UIColor(red: 0.6, green: 0.4, blue: 0.3, alpha: 1), z: 0)
        giantPath.isHidden = true
        world.addChild(giantPath)

        let bell = SKShapeNode(rectOf: CGSize(width: 46, height: 80), cornerRadius: 6)
        bell.fillColor = UIColor(red: 0.45, green: 0.40, blue: 0.30, alpha: 1)
        bell.strokeColor = .white
        let end = map.mainPath.position(at: .infinity)
        bell.position = CGPoint(x: end.x + 12, y: end.y)
        bell.zPosition = 2
        let label = SKLabelNode(text: "SINO")
        label.fontName = "AvenirNext-Bold"
        label.fontSize = 14
        label.verticalAlignmentMode = .center
        bell.addChild(label)
        world.addChild(bell)

        lots = map.lots.map { spot in
            let node = LotNode()
            node.position = spot.point
            node.zPosition = 3
            world.addChild(node)
            return node
        }
    }

    private func pathNode(_ path: VilaCore.Path, color: UIColor, z: CGFloat) -> SKShapeNode {
        let line = CGMutablePath()
        line.addLines(between: path.points.map(\.point))
        let node = SKShapeNode(path: line)
        node.strokeColor = color
        node.lineWidth = 34
        node.lineJoin = .round
        node.lineCap = .round
        node.zPosition = z
        return node
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        let scale = min(size.width / GameMap.size.x, size.height / GameMap.size.y)
        guard scale > 0 else { return }
        world.setScale(scale)
        world.position = CGPoint(
            x: (size.width - GameMap.size.x * scale) / 2,
            y: (size.height - GameMap.size.y * scale) / 2
        )
    }

    // MARK: Cada imagem

    override func update(_ currentTime: TimeInterval) {
        let elapsed = lastTime.map { currentTime - $0 } ?? 0
        lastTime = currentTime
        for event in session.advance(by: elapsed) { show(event) }

        let isNight = session.sim != nil
        backgroundColor = isNight
            ? UIColor(red: 0.07, green: 0.08, blue: 0.14, alpha: 1)
            : UIColor(red: 0.30, green: 0.34, blue: 0.38, alpha: 1)
        drawLots(isNight: isNight)
        drawEnemies()
        drawFires()
        giantPath.isHidden = !(session.sim?.enemies.contains { $0.route == .giant } ?? false)
    }

    private func drawLots(isNight: Bool) {
        let towers = session.sim?.run.lots ?? session.run?.lots ?? []
        for (i, node) in lots.enumerated() {
            let sim = session.sim
            node.show(
                tower: i < towers.count ? towers[i] : nil,
                look: { session.economy.look(level: $0) },
                readiness: sim?.powerReadiness(lot: i),
                isStopped: sim.map { $0.isBurned(lot: i) || $0.isSilenced(lot: i) } ?? false,
                isSelected: !isNight && selectedLot == i
            )
        }
    }

    private func drawEnemies() {
        let alive = session.sim?.enemies ?? []
        var gone = Set(enemies.keys)
        for enemy in alive {
            gone.remove(enemy.id)
            let node = enemies[enemy.id] ?? addEnemyNode(enemy)
            node.position = enemy.spot.point
            node.update(health: enemy.hp / enemy.maxHP, isStunned: enemy.stunLeft > 0)
        }
        for id in gone { enemies.removeValue(forKey: id)?.removeFromParent() }
    }

    private func addEnemyNode(_ enemy: Enemy) -> EnemyNode {
        let texture = textures[enemy.kind] ?? Self.enemyTexture(enemy.kind)
        textures[enemy.kind] = texture
        let node = EnemyNode(texture: texture, radius: enemy.kind.radius)
        node.alpha = enemy.isRaised ? 0.75 : 1
        node.zPosition = enemy.kind.isBoss ? 6 : 5
        enemies[enemy.id] = node
        world.addChild(node)
        return node
    }

    private func drawFires() {
        let burning = session.sim?.fires ?? []
        while fires.count < burning.count {
            let node = SKSpriteNode(texture: fireTexture)
            node.alpha = 0.35
            node.zPosition = 4
            world.addChild(node)
            fires.append(node)
        }
        for (i, node) in fires.enumerated() {
            node.isHidden = i >= burning.count
            guard i < burning.count else { continue }
            node.position = burning[i].center.point
            node.size = CGSize(width: burning[i].radius * 2, height: burning[i].radius * 2)
        }
    }

    // MARK: Efeitos

    private func show(_ event: NightEvent) {
        switch event {
        case .shot(let lot, let target):
            shoot(from: lots[lot].position, to: target.point)
        case .powerUsed(let lot):
            ring(at: lots[lot].position, color: .yellow, radius: 120)
        case .villagerDied(let lot):
            note("Aldeão morto", at: lots[lot].position, color: .red)
        case .silenced(let lot):
            note("Poder calado", at: lots[lot].position, color: .cyan)
        case .burned(let lot):
            note("Torre a arder", at: lots[lot].position, color: .orange)
        case .reachedBell:
            ring(at: GameMap.village.mainPath.position(at: .infinity).point, color: .red, radius: 70)
        case .spawned, .died, .raised:
            break
        }
    }

    private func shoot(from start: CGPoint, to end: CGPoint) {
        let line = CGMutablePath()
        line.addLines(between: [start, end])
        let node = SKShapeNode(path: line)
        node.strokeColor = UIColor(white: 1, alpha: 0.8)
        node.lineWidth = 2
        node.zPosition = 7
        world.addChild(node)
        node.run(.sequence([.fadeOut(withDuration: 0.12), .removeFromParent()]))
    }

    private func ring(at spot: CGPoint, color: UIColor, radius: CGFloat) {
        let node = SKShapeNode(circleOfRadius: radius)
        node.strokeColor = color
        node.lineWidth = 4
        node.position = spot
        node.zPosition = 7
        node.setScale(0.2)
        world.addChild(node)
        node.run(.sequence([
            .group([.scale(to: 1, duration: 0.35), .fadeOut(withDuration: 0.35)]),
            .removeFromParent(),
        ]))
    }

    private func note(_ text: String, at spot: CGPoint, color: UIColor) {
        let label = SKLabelNode(text: text)
        label.fontName = "AvenirNext-Bold"
        label.fontSize = 18
        label.fontColor = color
        label.position = CGPoint(x: spot.x, y: spot.y + 36)
        label.zPosition = 8
        world.addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 24, duration: 1.2), .fadeOut(withDuration: 1.2)]),
            .removeFromParent(),
        ]))
    }

    // MARK: Toques

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let lot = lot(at: touch.location(in: world)) else { continue }
            if session.screen == .night {
                session.usePower(lot: lot)
            } else if session.screen == .day {
                onLotTap(lot)
            }
        }
    }

    /// O terreno mais próximo do dedo, com pelo menos 44 pontos de largura no ecrã.
    private func lot(at spot: CGPoint) -> Int? {
        let reach = max(34, 24 / world.xScale)
        func distance(_ i: Int) -> CGFloat {
            hypot(lots[i].position.x - spot.x, lots[i].position.y - spot.y)
        }
        return lots.indices.filter { distance($0) <= reach }.min { distance($0) < distance($1) }
    }

    // MARK: Texturas

    private static func circleTexture(radius: CGFloat, fill: UIColor) -> SKTexture {
        let size = CGSize(width: radius * 2, height: radius * 2)
        return SKTexture(image: UIGraphicsImageRenderer(size: size).image { context in
            fill.setFill()
            context.cgContext.fillEllipse(in: CGRect(origin: .zero, size: size))
        })
    }

    /// Corpo escuro, contorno claro e olhos da cor do inimigo.
    private static func enemyTexture(_ kind: EnemyKind) -> SKTexture {
        let r = kind.radius
        let size = CGSize(width: r * 2 + 4, height: r * 2 + 4)
        return SKTexture(image: UIGraphicsImageRenderer(size: size).image { context in
            let cg = context.cgContext
            let body = CGRect(x: 2, y: 2, width: r * 2, height: r * 2)
            UIColor(white: 0.12, alpha: 1).setFill()
            cg.fillEllipse(in: body)
            UIColor(white: 0.85, alpha: 1).setStroke()
            cg.setLineWidth(2)
            cg.strokeEllipse(in: body)
            kind.eyeColor.setFill()
            let eye = r * 0.42
            cg.fillEllipse(in: CGRect(x: 2 + r * 0.42, y: 2 + r * 0.6, width: eye, height: eye))
            cg.fillEllipse(in: CGRect(x: 2 + r * 1.16, y: 2 + r * 0.6, width: eye, height: eye))
        })
    }
}

extension Vec2 {
    var point: CGPoint { CGPoint(x: x, y: y) }
}
