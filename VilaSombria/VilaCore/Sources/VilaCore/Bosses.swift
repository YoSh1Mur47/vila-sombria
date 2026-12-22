extension NightSim {
    static let silenceReach = 200.0
    static let dragonReach = 130.0
    static let bossDisableTime = 5.0

    /// O rei morto-vivo calou o poder desta torre.
    public func isSilenced(lot: Int) -> Bool { silenceLeft[lot] > 0 }

    /// O dragão queimou esta torre: nem dispara nem usa o poder.
    public func isBurned(lot: Int) -> Bool { burnLeft[lot] > 0 }

    /// Levanta um aldeão morto ao lado do rei, se o rei estiver em jogo.
    func raiseVillager() {
        guard let king = enemies.first(where: { $0.kind == .undeadKing && $0.hp > 0 }),
              enemies.count < Self.maxAlive else { return }
        raise(distance: king.distance, route: king.route, hp: economy.enemyHP(.skeleton, night: run.night))
    }

    func silenceWhenKingIsHalfDead() {
        for i in enemies.indices {
            let king = enemies[i]
            guard king.kind == .undeadKing, !king.hasSilenced, king.hp > 0, king.hp <= king.maxHP / 2 else { continue }
            enemies[i].hasSilenced = true
            for lot in run.lots.indices
            where run.lots[lot] != nil && map.lots[lot].distance(to: position(of: king)) <= Self.silenceReach {
                silenceLeft[lot] = Self.bossDisableTime
                events.append(.silenced(lot: lot))
            }
        }
    }

    func burnTower(near spot: Vec2) {
        let nearest = run.lots.indices
            .filter { run.lots[$0] != nil && map.lots[$0].distance(to: spot) <= Self.dragonReach }
            .min { map.lots[$0].distance(to: spot) < map.lots[$1].distance(to: spot) }
        guard let nearest else { return }
        burnLeft[nearest] = Self.bossDisableTime
        events.append(.burned(lot: nearest))
    }
}
