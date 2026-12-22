import SpriteKit
import UIKit
import VilaCore

/// Um terreno: vazio, edifício de dia ou torre de noite.
final class LotNode: SKNode {
    private let box = SKShapeNode(rectOf: CGSize(width: 48, height: 48), cornerRadius: 6)
    private let letter = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let level = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let villager = SKShapeNode(circleOfRadius: 5)
    private let ring = SKShapeNode()
    private var drawnReadiness = -1.0

    override init() {
        super.init()
        letter.fontSize = 24
        letter.verticalAlignmentMode = .center
        letter.position = CGPoint(x: 0, y: 5)
        level.fontSize = 13
        level.verticalAlignmentMode = .center
        level.position = CGPoint(x: 0, y: -15)
        villager.position = CGPoint(x: 18, y: 18)
        villager.lineWidth = 1
        villager.strokeColor = .black
        ring.lineWidth = 4
        ring.zPosition = -1
        for node in [ring, box, letter, level, villager] { addChild(node) }
        letter.zPosition = 1
        level.zPosition = 1
        villager.zPosition = 1
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("cria-se só por código") }

    /// `readiness` é nulo de dia; de noite vai de 0 a 1.
    func show(tower: Tower?, look: (Int) -> Int, readiness: Double?, isStopped: Bool, isSelected: Bool) {
        letter.text = tower?.kind.letter ?? (readiness == nil ? "+" : "")
        level.text = tower.map { "Nv \($0.level)" } ?? ""
        box.fillColor = tower?.kind.color ?? UIColor(white: 0.2, alpha: 0.6)
        box.strokeColor = isSelected ? .yellow : .white
        // O contorno engrossa com o aspeto, até haver arte para cada um.
        box.lineWidth = tower.map { 1 + CGFloat(look($0.level)) } ?? 1
        villager.isHidden = tower == nil
        villager.fillColor = tower?.hasVillager == true ? .green : .red
        alpha = isStopped ? 0.4 : 1
        drawRing(tower == nil ? nil : readiness)
    }

    private func drawRing(_ readiness: Double?) {
        ring.isHidden = readiness == nil
        guard let readiness, abs(readiness - drawnReadiness) > 0.01 || (readiness >= 1) != (drawnReadiness >= 1) else { return }
        drawnReadiness = readiness
        let path = CGMutablePath()
        path.addArc(
            center: .zero, radius: 38, startAngle: .pi / 2,
            endAngle: .pi / 2 - 2 * .pi * max(0.001, readiness), clockwise: true
        )
        ring.path = path
        ring.strokeColor = readiness >= 1 ? .yellow : UIColor(white: 0.6, alpha: 1)
    }
}

/// Um inimigo com barra de vida.
final class EnemyNode: SKNode {
    private let body: SKSpriteNode
    private let bar: SKSpriteNode
    private let width: CGFloat

    init(texture: SKTexture, radius: CGFloat) {
        body = SKSpriteNode(texture: texture)
        width = radius * 2
        bar = SKSpriteNode(color: .green, size: CGSize(width: radius * 2, height: 4))
        super.init()
        bar.anchorPoint = CGPoint(x: 0, y: 0.5)
        bar.position = CGPoint(x: -radius, y: radius + 7)
        addChild(body)
        addChild(bar)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("cria-se só por código") }

    func update(health: Double, isStunned: Bool) {
        let share = max(0, min(1, health))
        bar.size = CGSize(width: width * share, height: 4)
        bar.color = share > 0.5 ? .green : (share > 0.25 ? .yellow : .red)
        body.color = .cyan
        body.colorBlendFactor = isStunned ? 0.6 : 0
    }
}
