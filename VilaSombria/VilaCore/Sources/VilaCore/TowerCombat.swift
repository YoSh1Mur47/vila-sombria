extension NightSim {
    func range(of tower: Tower) -> Double {
        economy.balance.towers[tower.kind]!.range * (wave.rule == .fog ? 0.75 : 1)
    }

    func damage(of tower: Tower) -> Double {
        economy.damage(tower.kind, level: tower.level) * (tower.hasVillager ? 1 : 0.5) * profile.damageFactor
    }

    /// O inimigo ao alcance que está mais perto do sino.
    func target(lot: Int, range: Double, skippingDragon: Bool = false) -> Int? {
        let spot = map.lots[lot]
        var best: Int?
        var bestRemaining = Double.infinity
        for i in enemies.indices where enemies[i].hp > 0 {
            if skippingDragon, enemies[i].kind == .dragon { continue }
            let left = remaining(enemies[i])
            if left < bestRemaining, enemies[i].spot.distance(to: spot) <= range {
                best = i
                bestRemaining = left
            }
        }
        return best
    }

    func fireTowers() {
        for lot in run.lots.indices {
            reload[lot] = max(0, reload[lot] - Self.step)
            powerReload[lot] = max(0, powerReload[lot] - Self.step)
            silenceLeft[lot] = max(0, silenceLeft[lot] - Self.step)
            burnLeft[lot] = max(0, burnLeft[lot] - Self.step)
            guard let tower = run.lots[lot], reload[lot] <= 0, burnLeft[lot] <= 0,
                  let target = target(lot: lot, range: range(of: tower), skippingDragon: tower.kind == .fireBarrels)
            else { continue }
            reload[lot] = economy.balance.towers[tower.kind]!.interval
            events.append(.shot(lot: lot, target: position(of: enemies[target])))
            attack(with: tower, target: target)
        }
    }

    private func attack(with tower: Tower, target: Int) {
        let stats = economy.balance.towers[tower.kind]!
        let center = position(of: enemies[target])
        switch tower.kind {
        case .archers, .holyLight, .cannon:
            hit(target, damage(of: tower), from: tower.kind)
        case .catapult:
            hitAll(around: center, radius: stats.splash, damage(of: tower), from: .catapult)
        case .fireBarrels:
            fires.append(Fire(center: center, radius: stats.splash, damagePerSecond: damage(of: tower), left: 3))
        }
    }

    func hit(_ i: Int, _ amount: Double, from kind: TowerKind) {
        enemies[i].hp -= amount * enemies[i].kind.damageTaken(from: kind)
    }

    func hitAll(around center: Vec2, radius: Double, _ amount: Double, from kind: TowerKind) {
        for i in enemies.indices where position(of: enemies[i]).distance(to: center) <= radius {
            hit(i, amount, from: kind)
        }
    }

    /// Fogos sobrepostos não somam: conta só o mais forte.
    func burn() {
        for i in enemies.indices where enemies[i].kind != .dragon {
            let spot = position(of: enemies[i])
            let strongest = fires.filter { $0.center.distance(to: spot) <= $0.radius }.map(\.damagePerSecond).max()
            if let strongest { hit(i, strongest * Self.step, from: .fireBarrels) }
        }
        for i in fires.indices { fires[i].left -= Self.step }
        fires.removeAll { $0.left <= 0 }
    }
}
