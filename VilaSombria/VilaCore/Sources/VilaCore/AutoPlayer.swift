/// Joga partidas sozinho para medir o equilíbrio. Joga de forma simples, sem planear.
public struct AutoPlayer: Sendable {
    private let balance: Balance
    private let economy: Economy

    public init(balance: Balance) {
        self.balance = balance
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
        while let lot = run.lots.firstIndex(where: { $0 == nil }) {
            let affordable = TowerKind.allCases
                .filter { unlocked.contains($0) && economy.buildCost($0) <= run.gold }
                .max { economy.buildCost($0) < economy.buildCost($1) }
            guard let affordable else { break }
            try? run.build(affordable, lot: lot, unlocked: unlocked, economy: economy)
        }
        while let lot = cheapestUpgrade(run), (try? run.upgrade(lot: lot, economy: economy)) != nil {}
    }

    private func cheapestUpgrade(_ run: RunState) -> Int? {
        func cost(_ lot: Int) -> Double {
            run.lots[lot].map { economy.upgradeCost($0.kind, from: $0.level) } ?? .infinity
        }
        return run.lots.indices.filter { run.lots[$0] != nil }.min { cost($0) < cost($1) }
    }
}
