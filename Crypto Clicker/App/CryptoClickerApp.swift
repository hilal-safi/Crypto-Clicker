import SwiftUI

@main
struct CryptoClickerApp: App {
    @State private var store: GameStore

    init() {
        // Settings from earlier versions move to their new keys before anything reads them.
        Preferences.migrate()
        _store = State(initialValue: GameStore())
    }
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            // RootView applies the theme picked in Settings (see `SceneTheme`).
            RootView()
                .environment(store)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            store.scenePhaseChanged(to: phase)
        }
    }
}
