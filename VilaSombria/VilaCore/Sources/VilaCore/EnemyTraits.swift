public struct Fire: Sendable {
    public let center: Vec2
    public let radius: Double
    let damagePerSecond: Double
    var left: Double
}

struct Corpse {
    let distance: Double
    let route: Route
    let maxHP: Double
}

extension EnemyKind {
    func damageTaken(from tower: TowerKind) -> Double {
        switch (self, tower) {
        case (.blackKnight, .archers): 0.25
        case (.blackKnight, .cannon): 1
        case (.blackKnight, _): 0.6
        case (.spectre, .holyLight): 1
        case (.spectre, _): 0.5
        default: 1
        }
    }
}

extension NightSim {
    static let biteReach = 60.0
    static let biteTime = 4.0
    static let raiseReach = 100.0

    static func abilityInterval(_ kind: EnemyKind) -> Double {
        switch kind {
        case .necromancer: 5
        case .dragon: 6
        default: 0
        }
    }

    /// O carniçal para junto da primeira torre com aldeão até o matar.
    func stopsToBite(_ i: Int) -> Bool {
        guard enemies[i].kind == .ghoul else { return false }
        if let bite = enemies[i].biting, run.lots[bite.lot]?.hasVillager == true {
            let left = bite.left - Self.step
            enemies[i].biting = (bite.lot, left)
            if left <= 0 { killVillager(lot: bite.lot) }
            return true
        }
        let spot = position(of: enemies[i])
        let lot = run.lots.indices.first {
            run.lots[$0]?.hasVillager == true && map.lots[$0].distance(to: spot) <= Self.biteReach
        }
        enemies[i].biting = lot.map { ($0, Self.biteTime) }
        return lot != nil
    }

    func killVillager(lot: Int) {
        run.lots[lot]?.hasVillager = false
        events.append(.villagerDied(lot: lot))
        villagersLost += 1
        raiseVillager()
    }

    func useAbilities() {
        silenceWhenKingIsHalfDead()
        for i in enemies.indices where enemies[i].stunLeft <= 0 && Self.abilityInterval(enemies[i].kind) > 0 {
            enemies[i].abilityLeft -= Self.step
            guard enemies[i].abilityLeft <= 1e-9 else { continue }
            enemies[i].abilityLeft = Self.abilityInterval(enemies[i].kind)
            let spot = position(of: enemies[i])
            if enemies[i].kind == .dragon { burnTower(near: spot) } else { raiseCorpse(near: spot) }
        }
    }

    private func raiseCorpse(near spot: Vec2) {
        guard let i = corpses.firstIndex(where: {
            path($0.route).position(at: $0.distance).distance(to: spot) <= Self.raiseReach
        }), enemies.count < Self.maxAlive else { return }
        let corpse = corpses.remove(at: i)
        raise(distance: corpse.distance, route: corpse.route, hp: corpse.maxHP / 2)
    }

    func raise(distance: Double, route: Route, hp: Double) {
        let id = addEnemy(.skeleton, distance: distance, hp: hp, route: route)
        enemies[enemies.count - 1].isRaised = true
        events.append(.raised(id))
    }
}
