public enum Route: Sendable { case main, giant }

public struct Enemy: Sendable {
    public let id: Int
    public let kind: EnemyKind
    public let route: Route
    public internal(set) var hp, maxHP, distance, speed: Double
    /// Posição no mapa, atualizada sempre que anda.
    public internal(set) var spot: Vec2
    public internal(set) var stunLeft = 0.0
    /// Levantado dos mortos: não volta a levantar-se nem dá ouro ou pontos.
    public internal(set) var isRaised = false
    /// Contagem para a próxima habilidade (necromante, dragão).
    var abilityLeft = 0.0
    /// Terreno que o carniçal está a atacar e tempo que falta.
    var biting: (lot: Int, left: Double)?
    var hasSilenced = false
}

public enum NightEvent: Equatable, Sendable {
    case spawned(Int), died(Int), reachedBell(Int), raised(Int)
    case shot(lot: Int, target: Vec2)
    case villagerDied(lot: Int), powerUsed(lot: Int), silenced(lot: Int), burned(lot: Int)
}

public enum NightOutcome: Sendable { case won, lost }

/// Uma noite de batalha. Avança em passos fixos e não sabe nada de gráficos.
public final class NightSim {
    public static let step = 1.0 / 60
    public static let maxAlive = 80

    public internal(set) var run: RunState
    public internal(set) var enemies: [Enemy] = []
    public private(set) var outcome: NightOutcome?
    public private(set) var time = 0.0
    public let map: GameMap
    public let wave: Wave

    let economy: Economy
    let profile: Profile
    /// Tempo até ao próximo disparo de cada terreno.
    var reload = Array(repeating: 0.0, count: RunState.lotCount)
    /// Tempo até o poder de cada terreno voltar a estar pronto.
    var powerReload = Array(repeating: 0.0, count: RunState.lotCount)
    /// Tempo que falta sem poder (rei) e sem disparar (dragão).
    var silenceLeft = Array(repeating: 0.0, count: RunState.lotCount)
    var burnLeft = Array(repeating: 0.0, count: RunState.lotCount)
    var villagersLost = 0
    var events: [NightEvent] = []
    public internal(set) var fires: [Fire] = []
    var corpses: [Corpse] = []
    private var nextSpawn = 0
    private var nextID = 0
    private var spawnRoute = Route.main

    public init(run: RunState, profile: Profile, balance: Balance, map: GameMap, wave: Wave) {
        self.run = run
        self.run.isNight = true
        self.profile = profile
        self.map = map
        self.wave = wave
        economy = Economy(balance: balance)
    }

    @discardableResult
    public func tick() -> [NightEvent] {
        guard outcome == nil else { return [] }
        spawnDue()
        moveEnemies()
        useAbilities()
        fireTowers()
        burn()
        removeDead()
        checkOutcome()
        time += Self.step
        defer { events.removeAll(keepingCapacity: true) }
        return events
    }

    public func path(_ route: Route) -> Path {
        route == .main ? map.mainPath : map.giantPath
    }

    public func position(of enemy: Enemy) -> Vec2 {
        enemy.spot
    }

    /// Distância que falta até ao sino.
    func remaining(_ enemy: Enemy) -> Double {
        path(enemy.route).length - enemy.distance
    }

    @discardableResult
    func addEnemy(_ kind: EnemyKind, distance: Double = 0, hp: Double, route: Route = .main) -> Int {
        nextID += 1
        enemies.append(Enemy(
            id: nextID, kind: kind, route: route, hp: hp, maxHP: hp, distance: distance,
            speed: economy.balance.enemies[kind]!.speed * (wave.rule == .bloodMoon ? 1.3 : 1),
            spot: path(route).position(at: distance), abilityLeft: Self.abilityInterval(kind)
        ))
        return nextID
    }

    private func spawnDue() {
        while nextSpawn < wave.spawns.count, wave.spawns[nextSpawn].time <= time, enemies.count < Self.maxAlive {
            let kind = wave.spawns[nextSpawn].kind
            nextSpawn += 1
            if kind == .giant { spawnRoute = .giant }
            events.append(.spawned(addEnemy(kind, hp: economy.enemyHP(kind, night: run.night), route: spawnRoute)))
            if kind == .undeadKing { (0..<villagersLost).forEach { _ in raiseVillager() } }
        }
    }

    private func moveEnemies() {
        for i in enemies.indices {
            if enemies[i].stunLeft > 0 {
                enemies[i].stunLeft -= Self.step
                continue
            }
            if stopsToBite(i) { continue }
            enemies[i].distance += enemies[i].speed * Self.step
            enemies[i].spot = path(enemies[i].route).position(at: enemies[i].distance)
        }
        for enemy in enemies where remaining(enemy) <= 0 && enemy.hp > 0 {
            run.bellLives = enemy.kind.isBoss ? 0 : max(0, run.bellLives - 1)
            events.append(.reachedBell(enemy.id))
        }
        enemies.removeAll { remaining($0) <= 0 && $0.hp > 0 }
    }

    private func removeDead() {
        for enemy in enemies where enemy.hp <= 0 {
            events.append(.died(enemy.id))
            if enemy.isRaised { continue }
            run.earn(economy.enemyGold(enemy.kind, night: run.night) * (wave.rule == .bloodMoon ? 1.5 : 1))
            run.score += 10 * run.night * (enemy.kind.isBoss ? 10 : 1)
            if enemy.kind.isBoss { run.bossesKilled += 1 }
            if enemy.kind == .skeleton {
                corpses.append(Corpse(distance: enemy.distance, route: enemy.route, maxHP: enemy.maxHP))
            }
        }
        enemies.removeAll { $0.hp <= 0 }
    }

    private func checkOutcome() {
        if run.bellLives <= 0 {
            outcome = .lost
        } else if nextSpawn == wave.spawns.count, enemies.isEmpty, !wave.spawns.isEmpty {
            outcome = .won
            run.earn(economy.nightBonus(night: run.night))
            run.night += 1
            run.isNight = false
        }
    }
}
