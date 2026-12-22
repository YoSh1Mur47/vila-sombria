import SwiftUI
import VilaCore

struct DayView: View {
    let session: GameSession
    @Binding var selectedLot: Int?
    @State private var isPreviewing = false

    var body: some View {
        ZStack {
            VStack {
                HStack {
                    HUD(session: session)
                    Spacer()
                    #if DEBUG
                    debugMenu
                    #endif
                    GameButton(title: "Menu") { session.showTitle() }.fixedSize()
                }
                Spacer()
                HStack {
                    Spacer()
                    GameButton(title: "Tocar o sino") { isPreviewing = true }.fixedSize()
                }
            }
            if let selectedLot {
                HStack {
                    // Do lado oposto ao terreno, para não o tapar.
                    if GameMap.village.lots[selectedLot].x < GameMap.size.x / 2 { Spacer() }
                    LotPanel(session: session, lot: selectedLot) { self.selectedLot = nil }
                        .id(selectedLot)
                    if GameMap.village.lots[selectedLot].x >= GameMap.size.x / 2 { Spacer() }
                }
                // Por baixo da barra do topo, para o ouro continuar à vista.
                .padding(.top, 52)
            }
            if isPreviewing, let run = session.run, let wave = session.nextWave {
                NightPreview(night: run.night, wave: wave, hasTowers: run.lots.contains { $0 != nil }) {
                    session.startNight()
                } onCancel: {
                    isPreviewing = false
                }
            }
        }
        .padding(8)
    }

    #if DEBUG
    private var debugMenu: some View {
        Menu("Teste") {
            ForEach([10, 20, 30, 40, 60], id: \.self) { night in
                Button("Saltar para a noite \(night)") {
                    session.jump(toNight: night, gold: 500 * pow(1.16, Double(night)))
                }
            }
        }
        .frame(minHeight: 44)
    }
    #endif
}

/// O que vem nessa noite, antes de começar.
private struct NightPreview: View {
    let night: Int
    let wave: Wave
    let hasTowers: Bool
    let onStart: () -> Void
    let onCancel: () -> Void

    var body: some View {
        MenuPanel {
            Text("Noite \(night)").font(.title2.bold())
            if let rule = wave.rule { Text(rule.title).foregroundStyle(.orange) }
            Text(enemies).multilineTextAlignment(.center)
            if !hasTowers { Text("Ainda não tens torres!").foregroundStyle(.red) }
            HStack {
                GameButton(title: "Ainda não", action: onCancel)
                GameButton(title: "Começar", action: onStart)
            }
        }
    }

    private var enemies: String {
        EnemyKind.allCases
            .compactMap { kind in wave.preview[kind].map { "\($0) \(kind.name(count: $0))" } }
            .joined(separator: ", ")
    }
}

/// Construir, melhorar, trocar ou substituir o aldeão de um terreno.
private struct LotPanel: View {
    let session: GameSession
    let lot: Int
    let onClose: () -> Void
    /// Troca à espera de confirmação: perde os níveis e não se desfaz.
    @State private var swapTarget: TowerKind?

    private var economy: Economy { session.economy }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title).font(.headline)
                    Spacer()
                    Button("Fechar", action: onClose).frame(minHeight: 44)
                }
                if let tower = session.run?.lots[lot] {
                    details(tower)
                } else {
                    ForEach(TowerKind.allCases, id: \.self) { kind in
                        buildButton(kind, price: economy.buildCost(kind)) { session.build(kind, lot: lot) }
                    }
                }
            }
            .padding(12)
        }
        .frame(width: 290)
        .background(Color(white: 0.1).opacity(0.95), in: RoundedRectangle(cornerRadius: 12))
        .confirmationDialog(
            "Trocar de torre? A nova começa no nível 1.",
            isPresented: Binding(get: { swapTarget != nil }, set: { if !$0 { swapTarget = nil } }),
            titleVisibility: .visible, presenting: swapTarget
        ) { kind in
            Button("Trocar por \(kind.nightName)", role: .destructive) { session.swap(lot: lot, to: kind) }
            Button("Cancelar", role: .cancel) {}
        }
    }

    private var title: String {
        session.run?.lots[lot].map { "\($0.kind.dayName), nível \($0.level)" } ?? "Terreno vazio"
    }

    @ViewBuilder private func details(_ tower: Tower) -> some View {
        Text("De noite: \(tower.kind.nightName)\nPoder: \(tower.kind.powerName)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        priceButton("Melhorar", price: economy.upgradeCost(tower.kind, from: tower.level)) { session.upgrade(lot: lot) }
        if !tower.hasVillager {
            Text("O aldeão morreu: metade do dano").font(.subheadline).foregroundStyle(.red)
            priceButton("Novo aldeão", price: economy.villagerCost(night: session.run?.night ?? 1)) {
                session.replaceVillager(lot: lot)
            }
        }
        Text("Trocar por (volta ao nível 1)").font(.subheadline).foregroundStyle(.secondary)
        ForEach(TowerKind.allCases.filter { $0 != tower.kind }, id: \.self) { kind in
            buildButton(kind, price: economy.buildCost(kind) - RunState.refund(for: tower)) {
                swapTarget = kind
            }
        }
    }

    @ViewBuilder private func buildButton(_ kind: TowerKind, price: Double, action: @escaping () -> Void) -> some View {
        if session.unlocked.contains(kind) {
            priceButton(kind.nightName, price: price, action: action)
        } else {
            GameButton(
                title: kind.nightName, detail: "noite \(economy.balance.towers[kind]?.unlockNight ?? 0)",
                isEnabled: false, action: {}
            )
        }
    }

    /// Preço negativo: a troca devolve ouro.
    private func priceButton(_ title: String, price: Double, action: @escaping () -> Void) -> some View {
        GameButton(
            title: title, detail: price < 0 ? "+\(shortNumber(-price))" : shortNumber(price),
            isEnabled: session.gold >= price, action: action
        )
    }
}
