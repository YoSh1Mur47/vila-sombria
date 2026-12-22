extension NightSim {
    func range(of tower: Tower) -> Double {
        economy.balance.towers[tower.kind]!.range
    }

    func damage(of tower: Tower) -> Double {
        economy.damage(tower.kind, level: tower.level) * (tower.hasVillager ? 1 : 0.5)
    }

    /// O inimigo ao alcance que está mais perto do sino.
    func target(lot: Int, range: Double) -> Int? {
        enemies.indices
            .filter { enemies[$0].hp > 0 && position(of: enemies[$0]).distance(to: map.lots[lot]) <= range }
            .min { remaining(enemies[$0]) < remaining(enemies[$1]) }
    }

    func fireTowers() {
        for lot in run.lots.indices {
            reload[lot] = max(0, reload[lot] - Self.step)
            guard let tower = run.lots[lot], reload[lot] <= 0,
                  let target = target(lot: lot, range: range(of: tower)) else { continue }
            reload[lot] = economy.balance.towers[tower.kind]!.interval
            events.append(.shot(lot: lot, target: position(of: enemies[target])))
            attack(with: tower, target: target)
        }
    }

    private func attack(with tower: Tower, target: Int) {
        enemies[target].hp -= damage(of: tower)
    }
}
