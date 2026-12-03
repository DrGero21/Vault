import SwiftUI

@main
struct VaultApp: App {
    @StateObject private var store = VaultStore()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        PrivacyShield.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.accent)
        }
        .onChange(of: scenePhase) { phase in
            // Appena l'app va in background la cassaforte si richiude.
            if phase == .background {
                store.lock(autoPrompt: true)
            }
        }
    }
}
