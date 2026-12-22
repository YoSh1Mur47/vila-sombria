import SwiftUI
import VilaCore

struct EndRunView: View {
    let session: GameSession
    let over: RunOver

    var body: some View {
        MenuPanel {
            Text("A vila caiu na noite \(over.night)").font(.title2.bold())
            if over.isRecord { Text("Novo recorde!").font(.headline).foregroundStyle(.yellow) }
            Text("\(over.score) pontos")
            Text("Almas ganhas: \(over.souls)").foregroundStyle(.cyan)
            HStack {
                GameButton(title: "Melhorias") { session.showUpgrades() }
                GameButton(title: "Jogar outra vez") { session.newRun() }
            }
        }
    }
}
