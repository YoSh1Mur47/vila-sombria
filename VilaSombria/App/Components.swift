import SwiftUI
import VilaCore

/// Botão grande, fácil de acertar com o polegar.
struct GameButton: View {
    let title: String
    var detail: String?
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title).lineLimit(1).minimumScaleFactor(0.7)
                if let detail {
                    Spacer(minLength: 8)
                    Text(detail).monospacedDigit().foregroundStyle(.yellow)
                }
            }
            .font(.headline)
            .padding(.horizontal, 14)
            .frame(minWidth: 120, minHeight: 44)
            .background(Color(white: 0.22), in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.4)
    }
}

/// Caixa escura que tapa a vila nos menus.
struct MenuPanel<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: 12) { content }
                .padding(20)
                .frame(maxWidth: 460)
                .background(Color(white: 0.1), in: RoundedRectangle(cornerRadius: 14))
                .padding(8)
        }
    }
}

/// Noite, vidas e ouro no topo do ecrã.
struct HUD: View {
    let session: GameSession

    var body: some View {
        HStack(spacing: 18) {
            Text("Noite \(session.run?.night ?? 1)")
            Text("Recorde \(session.profile.bestNight)").foregroundStyle(.secondary)
            Text("Sino \(session.bellLives)").foregroundStyle(.red)
            Text("Ouro \(shortNumber(session.gold))").foregroundStyle(.yellow)
            if session.saveFailed {
                Text("Não foi possível guardar").foregroundStyle(.orange)
            }
        }
        .font(.headline.monospacedDigit())
        .lineLimit(1)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.black.opacity(0.5), in: Capsule())
        .allowsHitTesting(false)
    }
}
