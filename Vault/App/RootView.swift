import SwiftUI

/// Sceglie quale schermata mostrare in base allo stato della cassaforte.
struct RootView: View {
    @EnvironmentObject private var store: VaultStore

    var body: some View {
        Group {
            switch store.state {
            case .onboarding: OnboardingView()
            case .locked: LockView()
            case .keyLost: KeyLostView()
            case .unlocked: EntryListView()
            }
        }
        .vaultOverlays()
    }
}

extension View {
    /// Messaggi "Copiato" e finestre di errore. Va messo sulla schermata principale
    /// e su ogni foglio (sheet), così si vedono sempre in primo piano.
    func vaultOverlays() -> some View {
        modifier(VaultOverlays())
    }
}

private struct VaultOverlays: ViewModifier {
    @EnvironmentObject private var store: VaultStore

    private var showError: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let toast = store.toast {
                    Text(toast)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: store.toast)
            .alert("Attenzione", isPresented: showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(store.errorMessage ?? "")
            }
    }
}
