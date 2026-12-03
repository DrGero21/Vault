import SwiftUI

/// Prima apertura: scegli come sbloccare e crea una cassaforte nuova o ripristina un backup.
struct OnboardingView: View {
    @EnvironmentObject private var store: VaultStore
    @State private var mode: UnlockMode = .biometricOnly
    @State private var showRestore = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(Theme.accent)
                        Text("Benvenuto in Vault")
                            .font(.title2.bold())
                        Text("Le tue password restano solo su questo dispositivo, cifrate. Vault non si collega mai a internet.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                }

                Section {
                    Picker("Sblocco", selection: $mode) {
                        ForEach(UnlockMode.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Come vuoi sbloccare Vault?")
                } footer: {
                    Text(mode.detail)
                }

                Section {
                    Button {
                        Task { await store.createNewVault(mode: mode) }
                    } label: {
                        Label("Crea una nuova cassaforte", systemImage: "plus.circle.fill")
                    }
                    Button {
                        showRestore = true
                    } label: {
                        Label("Ripristina da un backup", systemImage: "arrow.down.doc.fill")
                    }
                } footer: {
                    Text("Arrivi da un altro iPhone? Scegli «Ripristina» e apri il file di backup che avevi esportato.")
                }
            }
            .disabled(store.isBusy)
            .navigationTitle("Vault")
            .sheet(isPresented: $showRestore) {
                ImportBackupView(purpose: .restore(mode))
            }
        }
    }
}
