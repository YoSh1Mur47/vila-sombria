import SwiftUI
import VilaCore

struct TitleView: View {
    let session: GameSession
    @State private var isConfirming = false

    var body: some View {
        MenuPanel {
            Text("Vila Sombria").font(.largeTitle.bold())
            if session.profile.bestNight > 0 {
                Text("Recorde: noite \(session.profile.bestNight), \(session.profile.bestScore) pontos")
                    .foregroundStyle(.secondary)
            }
            if session.canContinue {
                GameButton(title: "Continuar") { session.continueRun() }
            }
            GameButton(title: "Nova partida") {
                if session.canContinue { isConfirming = true } else { session.newRun() }
            }
            GameButton(title: "Melhorias", detail: "\(session.profile.souls) almas") { session.showUpgrades() }
        }
        .confirmationDialog("Já tens uma partida a meio. Começar outra acaba essa.", isPresented: $isConfirming, titleVisibility: .visible) {
            Button("Começar outra", role: .destructive) { session.newRun() }
            Button("Cancelar", role: .cancel) {}
        }
    }
}
