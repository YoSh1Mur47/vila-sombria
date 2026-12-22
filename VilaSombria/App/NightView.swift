import SwiftUI
import VilaCore

struct NightView: View {
    let session: GameSession
    @State private var isConfirming = false

    var body: some View {
        ZStack {
            VStack {
                HStack {
                    HUD(session: session)
                    Spacer()
                    GameButton(title: "Pausa") { session.pause() }.fixedSize()
                }
                Spacer()
            }
            .padding(8)
            if session.isPaused {
                MenuPanel {
                    Text("Pausa").font(.title2.bold())
                    GameButton(title: "Continuar") { session.resume() }
                    GameButton(title: "Desistir da partida") { isConfirming = true }
                }
            }
        }
        .confirmationDialog("Desistir acaba a partida. Ficas com as almas ganhas.", isPresented: $isConfirming, titleVisibility: .visible) {
            Button("Desistir", role: .destructive) { session.giveUp() }
            Button("Continuar a jogar", role: .cancel) {}
        }
    }
}

struct NightResultView: View {
    let session: GameSession
    let result: NightResult

    var body: some View {
        MenuPanel {
            Text("Sobreviveste à noite \(result.night)").font(.title2.bold())
            Text("Ouro ganho: \(shortNumber(result.goldEarned))").foregroundStyle(.yellow)
            Text(result.livesLost == 0 ? "O sino não foi tocado" : "O sino perdeu \(result.livesLost) e tem \(session.bellLives)")
            ForEach(result.unlocked, id: \.self) { kind in
                Text("Nova torre: \(kind.nightName)").foregroundStyle(.green)
            }
            GameButton(title: "Novo dia") { session.startDay() }
        }
    }
}
