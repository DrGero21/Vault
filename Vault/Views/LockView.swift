import SwiftUI

/// Schermata di blocco: chiede Face ID appena l'app torna in primo piano.
struct LockView: View {
    @EnvironmentObject private var store: VaultStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "lock.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.accent)
            Text("Vault è bloccato")
                .font(.title2.bold())
            Button {
                Task { await store.unlock() }
            } label: {
                Label("Sblocca", systemImage: "faceid")
                    .frame(maxWidth: 260)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(store.isBusy)
            Spacer()
        }
        .padding()
        .onAppear {
            if scenePhase == .active {
                Task { await store.autoUnlockIfNeeded() }
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                Task { await store.autoUnlockIfNeeded() }
            }
        }
    }
}
