import SwiftUI

/// Generatore di password. Se `onUse` è impostato compare il pulsante "Usa questa password".
struct GeneratorView: View {
    @EnvironmentObject private var store: VaultStore
    @Environment(\.dismiss) private var dismiss

    var onUse: ((String) -> Void)? = nil

    @State private var options = PasswordOptions()
    @State private var password = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(password)
                        .font(.title3.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                    Text("Robustezza: \(PasswordGenerator.strengthLabel(options))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    HStack {
                        Button {
                            regenerate()
                        } label: {
                            Label("Rigenera", systemImage: "arrow.clockwise")
                        }
                        Spacer()
                        Button {
                            store.copy(password, label: "Password")
                        } label: {
                            Label("Copia", systemImage: "doc.on.doc")
                        }
                    }
                    .buttonStyle(.borderless)
                }

                Section("Opzioni") {
                    Stepper("Lunghezza: \(options.length)", value: $options.length, in: 8...64)
                    Toggle("Maiuscole (A-Z)", isOn: $options.uppercase)
                    Toggle("Minuscole (a-z)", isOn: $options.lowercase)
                    Toggle("Numeri (0-9)", isOn: $options.digits)
                    Toggle("Simboli (!@#…)", isOn: $options.symbols)
                }

                if let onUse {
                    Section {
                        Button("Usa questa password") {
                            onUse(password)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Generatore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") { dismiss() }
                }
            }
            .onAppear { regenerate() }
            .onChange(of: options) { _ in regenerate() }
        }
        .vaultOverlays()
    }

    private func regenerate() {
        password = PasswordGenerator.generate(options)
    }
}
