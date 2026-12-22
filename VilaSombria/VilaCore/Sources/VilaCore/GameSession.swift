import Foundation
import Observation

public struct NightResult: Equatable, Sendable {
    public let night: Int
    public let goldEarned: Double
    public let livesLost: Int
    public let unlocked: [TowerKind]
}

public struct RunOver: Equatable, Sendable {
    public let night: Int
    public let score: Int
    public let isRecord: Bool
    public let souls: Int
}

public enum Screen: Equatable, Sendable {
    case title, upgrades, day, night
    case nightResult(NightResult)
    case runOver(RunOver)
}

/// Liga as regras aos ecrãs: que ecrã mostrar, quando guardar e como passa o tempo.
@Observable
public final class GameSession {
    private static let maxStepsPerFrame = 5

    public private(set) var profile: Profile
    /// A partida como estava no início do dia ou da noite atual.
    public private(set) var run: RunState?
    public private(set) var screen = Screen.title
    public private(set) var isPaused = false
    public private(set) var saveFailed = false
    /// Valores vivos para o topo do ecrã; durante a noite vêm da batalha.
    public private(set) var gold = 0.0
    public private(set) var bellLives = 0

    @ObservationIgnored public private(set) var sim: NightSim?
    @ObservationIgnored public let economy: Economy
    @ObservationIgnored private let store: SaveStore
    @ObservationIgnored private let makeSeed: () -> UInt64
    @ObservationIgnored private var pendingTime = 0.0

    public init(balance: Balance, store: SaveStore, makeSeed: @escaping () -> UInt64 = { .random(in: 0...(.max)) }) {
        economy = Economy(balance: balance)
        self.store = store
        self.makeSeed = makeSeed
        (profile, run) = store.load()
    }

    /// Torres disponíveis; numa partida de teste, todas.
    public var unlocked: Set<TowerKind> {
        run?.isTest == true ? Set(TowerKind.allCases) : profile.unlocked
    }

    public var canContinue: Bool { run != nil }

    public var nextWave: Wave? {
        run.map { WaveBuilder(balance: economy.balance).wave(night: $0.night, seed: $0.seed) }
    }

    // MARK: Partida

    /// Começa do zero. Uma partida a meio conta como terminada e paga as suas almas.
    public func newRun() {
        if let run, run.isTest != true { profile.finish(run) }
        run = profile.newRun(seed: makeSeed(), balance: economy.balance)
        save()
        startDay()
    }

    public func continueRun() {
        if canContinue { startDay() }
    }

    public func startDay() {
        sim = nil
        isPaused = false
        refreshNumbers()
        screen = .day
    }

    public func giveUp() {
        guard let current = sim?.run ?? run else { return }
        endRun(current)
    }

    public func showTitle() { screen = .title }
    public func showUpgrades() { screen = .upgrades }

    @discardableResult
    public func buy(_ kind: UpgradeKind) -> Bool {
        guard profile.buy(kind) else { return false }
        save()
        return true
    }

    // MARK: Dia

    @discardableResult
    public func build(_ kind: TowerKind, lot: Int) -> Bool {
        act { try $0.build(kind, lot: lot, unlocked: unlocked, economy: economy) }
    }

    @discardableResult
    public func upgrade(lot: Int) -> Bool {
        act { try $0.upgrade(lot: lot, economy: economy) }
    }

    @discardableResult
    public func swap(lot: Int, to kind: TowerKind) -> Bool {
        act { try $0.swap(lot: lot, to: kind, unlocked: unlocked, economy: economy) }
    }

    @discardableResult
    public func replaceVillager(lot: Int) -> Bool {
        act { try $0.replaceVillager(lot: lot, economy: economy) }
    }

    /// Atalho para experimentar bosses, só nas versões de teste. A partida deixa de contar para o progresso.
    public func jump(toNight night: Int, gold: Double) {
        guard screen == .day else { return }
        run?.night = night
        run?.gold = gold
        run?.isTest = true
        refreshNumbers()
        save()
    }

    private func act(_ action: (inout RunState) throws -> Void) -> Bool {
        guard screen == .day, var changed = run, (try? action(&changed)) != nil else { return false }
        run = changed
        refreshNumbers()
        save()
        return true
    }

    // MARK: Noite

    public func startNight() {
        guard screen == .day, let run, let wave = nextWave else { return }
        sim = NightSim(run: run, profile: profile, balance: economy.balance, map: .village, wave: wave)
        pendingTime = 0
        isPaused = false
        screen = .night
    }

    /// Avança a batalha em passos fixos. Uma pausa longa não faz os inimigos saltarem.
    @discardableResult
    public func advance(by seconds: Double) -> [NightEvent] {
        guard screen == .night, !isPaused, let sim else { return [] }
        pendingTime = min(pendingTime + seconds, Double(Self.maxStepsPerFrame) * NightSim.step)
        var events: [NightEvent] = []
        while pendingTime >= NightSim.step - 1e-9, sim.outcome == nil {
            pendingTime -= NightSim.step
            events += sim.tick()
        }
        refreshNumbers()
        switch sim.outcome {
        case .won: finishNight(sim.run)
        case .lost: endRun(sim.run)
        case nil: break
        }
        return events
    }

    @discardableResult
    public func usePower(lot: Int) -> Bool {
        guard screen == .night, !isPaused else { return false }
        return sim?.activatePower(lot: lot) ?? false
    }

    public func pause() {
        if screen == .night { isPaused = true }
    }

    public func resume() { isPaused = false }

    // MARK: Interno

    private func finishNight(_ after: RunState) {
        guard let before = run else { return }
        run = after
        let new = after.isTest == true ? [] : profile.unlock(reaching: after.night, balance: economy.balance)
        save()
        screen = .nightResult(NightResult(
            night: before.night, goldEarned: after.gold - before.gold,
            livesLost: before.bellLives - after.bellLives, unlocked: new
        ))
    }

    private func endRun(_ last: RunState) {
        let counts = last.isTest != true
        let isRecord = counts && last.night > profile.bestNight
        let souls = counts ? profile.finish(last) : 0
        run = nil
        sim = nil
        isPaused = false
        save()
        screen = .runOver(RunOver(night: last.night, score: last.score, isRecord: isRecord, souls: souls))
    }

    /// Só escreve quando muda, para o ecrã não se redesenhar a cada imagem.
    private func refreshNumbers() {
        guard let current = sim?.run ?? run else { return }
        if gold != current.gold { gold = current.gold }
        if bellLives != current.bellLives { bellLives = current.bellLives }
    }

    private func save() {
        do {
            try store.save(profile, run)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }
}
