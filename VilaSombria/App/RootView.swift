import SpriteKit
import SwiftUI
import VilaCore

/// A cena do jogo com os menus por cima.
struct RootView: View {
    let session: GameSession
    @State private var scene: GameScene
    @State private var selectedLot: Int?
    @Environment(\.scenePhase) private var scenePhase

    init(session: GameSession) {
        self.session = session
        _scene = State(initialValue: GameScene(session: session))
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene, preferredFramesPerSecond: 60, debugOptions: debugOptions)
                .ignoresSafeArea()
            overlay
        }
        .onAppear {
            scene.onLotTap = { selectedLot = selectedLot == $0 ? nil : $0 }
        }
        .onChange(of: selectedLot) { scene.selectedLot = selectedLot }
        .onChange(of: session.screen) { selectedLot = nil }
        .onChange(of: scenePhase) {
            if scenePhase != .active { session.pause() }
        }
    }

    @ViewBuilder private var overlay: some View {
        switch session.screen {
        case .title: TitleView(session: session)
        case .upgrades: UpgradesView(session: session)
        case .day: DayView(session: session, selectedLot: $selectedLot)
        case .night: NightView(session: session)
        case .nightResult(let result): NightResultView(session: session, result: result)
        case .runOver(let over): EndRunView(session: session, over: over)
        }
    }

    private var debugOptions: SpriteView.DebugOptions {
        #if DEBUG
        return [.showsFPS, .showsNodeCount]
        #else
        return []
        #endif
    }
}
