import SwiftUI
import VilaCore

@main
struct VilaSombriaApp: App {
    @State private var session: GameSession

    init() {
        // O ficheiro vem dentro da app: se faltar, a compilação está errada e não há jogo possível.
        let balance = try! Balance.load()
        _session = State(initialValue: GameSession(balance: balance, store: SaveStore(directory: .applicationSupportDirectory)))
    }

    var body: some Scene {
        WindowGroup {
            RootView(session: session)
                .preferredColorScheme(.dark)
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
        }
    }
}
