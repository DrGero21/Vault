import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: VaultStore
    @Environment(\.dismiss) private var dismiss
    @State private var showExport = false
    @State private var showImport = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(UnlockMode.allCases) { mode in
                        Button {
                            Task { await store.changeUnlockMode(to: mode) }
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title).foregroundStyle(.primary)
                                    Text(mode.detail)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if store.unlockMode == mode {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.accent)
                                }
                            }
                        }
                        .disabled(store.isBusy)
                    }
                } header: {
                    Text("Sblocco")
                }

                Section {
                    Button {
                        showExport = true
                    } label: {
                        Label("Esporta backup cifrato", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showImport = true
                    } label: {
                        Label("Importa o verifica un backup", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("Il backup è un file cifrato con una password scelta da te: serve per passare a un nuovo iPhone o se il Face ID cambia. Senza quella password nessuno può aprirlo, nemmeno tu: scrivila su carta.")
                }

                Section {
                    LabeledContent("Voci salvate", value: "\(store.entries.count)")
                    LabeledContent("Versione", value: appVersion)
                    Label("Nessuna connessione di rete", systemImage: "wifi.slash")
                    Label("Cifratura AES-256-GCM, chiave solo su questo dispositivo", systemImage: "lock.shield")
                } header: {
                    Text("Info")
                }
            }
            .navigationTitle("Impostazioni")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fine") { dismiss() }
                }
            }
            .sheet(isPresented: $showExport) {
                ExportBackupView()
            }
            .sheet(isPresented: $showImport) {
                ImportBackupView(purpose: .importIntoVault)
            }
        }
        .vaultOverlays()
    }
}
