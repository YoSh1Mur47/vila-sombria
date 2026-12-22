extension NightSim {
    /// 0 acabado de usar, 1 pronto.
    public func powerReadiness(lot: Int) -> Double {
        guard let tower = run.lots[lot] else { return 0 }
        return 1 - powerReload[lot] / powerCooldown(of: tower)
    }

    /// Devolve `false`, sem gastar nada, se não houver torre, recarga ou alvo.
    @discardableResult
    public func activatePower(lot: Int) -> Bool {
        guard outcome == nil, let tower = run.lots[lot], powerReload[lot] <= 0,
              !isSilenced(lot: lot), !isBurned(lot: lot) else { return false }
        // O dragão não arde nem para: sozinho, não serve de alvo a estes dois poderes.
        let skippingDragon = tower.kind == .fireBarrels || tower.kind == .holyLight
        guard let target = target(lot: lot, range: range(of: tower), skippingDragon: skippingDragon) else { return false }
        powerReload[lot] = powerCooldown(of: tower)
        events.append(.powerUsed(lot: lot))

        let boost = economy.powerMultiplier(level: tower.level)
        let damage = damage(of: tower) * boost
        let center = position(of: enemies[target])
        switch tower.kind {
        case .archers:
            hitAll(around: center, radius: 70, damage * 6, from: .archers)
        case .catapult:
            hitAll(around: center, radius: 60, damage * 3, from: .catapult)
            stun(around: center, radius: 60, seconds: 2)
        case .holyLight:
            stun(around: map.lots[lot], radius: range(of: tower), seconds: 3 * boost)
        case .cannon:
            let front = enemies[target]
            for i in enemies.indices where enemies[i].route == front.route && abs(enemies[i].distance - front.distance) <= 90 {
                hit(i, damage * 5, from: .cannon)
            }
        case .fireBarrels:
            let front = enemies[target]
            for offset in stride(from: -60.0, through: 60, by: 20) {
                let spot = path(front.route).position(at: front.distance + offset)
                fires.append(Fire(center: spot, radius: 30, damagePerSecond: damage * 3, left: 6))
            }
        }
        return true
    }

    func powerCooldown(of tower: Tower) -> Double {
        economy.balance.towers[tower.kind]!.powerCooldown * profile.cooldownFactor
    }

    private func stun(around center: Vec2, radius: Double, seconds: Double) {
        for i in enemies.indices where enemies[i].kind != .dragon && position(of: enemies[i]).distance(to: center) <= radius {
            let time = enemies[i].kind.isBoss ? seconds / 2 : seconds
            enemies[i].stunLeft = max(enemies[i].stunLeft, time)
        }
    }
}
