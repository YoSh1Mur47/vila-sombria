import SwiftUI
import VilaCore

struct UpgradesView: View {
    let session: GameSession

    var body: some View {
        MenuPanel {
            HStack {
                Text("Melhorias").font(.title2.bold())
                Spacer()
                Text("\(session.profile.souls) almas").foregroundStyle(.cyan)
                GameButton(title: "Voltar") { session.showTitle() }.fixedSize()
            }
            ForEach(UpgradeKind.allCases, id: \.self) { kind in
                let cost = session.profile.upgradeCost(kind)
                GameButton(
                    title: "\(kind.title) (nível \(session.profile.level(kind)))",
                    detail: cost == .max ? "máximo" : shortNumber(Double(cost)),
                    isEnabled: session.profile.souls >= cost
                ) { session.buy(kind) }
            }
        }
    }
}
