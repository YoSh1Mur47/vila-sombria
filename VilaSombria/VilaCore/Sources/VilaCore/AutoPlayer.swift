/// Joga partidas sozinho para medir o equilíbrio. Joga de forma simples, sem planear.
public struct AutoPlayer: Sendable {
    private let balance: Balance
    private let economy: Economy
    /// Torre desejada em cada terreno; sem plano, compra a mais cara que puder.
    private let plan: [TowerKind]?

    public init(balance: Balance, plan: [TowerKind]? = nil) {
        self.balance = balance
        self.plan = plan
        economy = Economy(balance: balance)
    }

    /// Devolve o estado no fim da partida, ou ao chegar a `maxNight`.
    public func playRun(profile: Profile, seed: UInt64, maxNight: Int) -> RunState {
        var profile = profile
        var run = profile.newRun(seed: seed, balance: balance)
        let waves = WaveBuilder(balance: balance)
        while run.night < maxNight {
            profile.unlock(reaching: run.night, balance: balance)
            spend(&run, unlocked: profile.unlocked)
            let wave = waves.wave(night: run.night, seed: seed)
            let sim = NightSim(run: run, profile: profile, balance: balance, map: .village, wave: wave)
            while sim.outcome == nil {
                sim.tick()
                for lot in run.lots.indices { sim.activatePower(lot: lot) }
            }
            run = sim.run
            if sim.outcome == .lost { break }
        }
        return run
    }

    private func spend(_ run: inout RunState, unlocked: Set<TowerKind>) {
        for lot in run.lots.indices { try? run.replaceVillager(lot: lot, economy: economy) }
        if let plan {
            guard follow(plan, &run, unlocked: unlocked) else { return }
        }
        while plan == nil, let lot = run.lots.firstIndex(where: { $0 == nil }) {
            let affordable = TowerKind.allCases
                .filter { unlocked.contains($0) && economy.buildCost($0) <= run.gold }
                .max { economy.buildCost($0) < economy.buildCost($1) }
            guard let affordable else { break }
            try? run.build(affordable, lot: lot, unlocked: unlocked, economy: economy)
        }
        while let lot = cheapestUpgrade(run), (try? run.upgrade(lot: lot, economy: economy)) != nil {}
    }

    /// Constrói pela ordem do plano. Devolve `true` quando já só falta melhorar.
    private func follow(_ plan: [TowerKind], _ run: inout RunState, unlocked: Set<TowerKind>) -> Bool {
        for (lot, kind) in plan.enumerated() where run.lots[lot]?.kind != kind {
            let isDone: Bool
            if run.lots[lot] == nil {
                isDone = (try? run.build(kind, lot: lot, unlocked: unlocked, economy: economy)) != nil
            } else {
                isDone = (try? run.swap(lot: lot, to: kind, unlocked: unlocked, economy: economy)) != nil
            }
            if isDone { continue }
            // Sem ouro para a primeira torre, começa com arqueiros.
            if run.lots.allSatisfy({ $0 == nil }) {
                while let empty = run.lots.firstIndex(where: { $0 == nil }),
                      (try? run.build(.archers, lot: empty, unlocked: unlocked, economy: economy)) != nil {}
            }
            return false
        }
        return true
    }

    private func cheapestUpgrade(_ run: RunState) -> Int? {
        func cost(_ lot: Int) -> Double {
            run.lots[lot].map { economy.upgradeCost($0.kind, from: $0.level) } ?? .infinity
        }
        return run.lots.indices.filter { run.lots[$0] != nil }.min { cost($0) < cost($1) }
    }
}
