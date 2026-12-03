import SwiftUI

/// Mostrata quando il file c'è ma la chiave non è più leggibile
/// (es. Face ID modificato in modalità "Solo Face ID").
struct KeyLostView: View {
    @EnvironmentObject private var store: VaultStore
    @State private var showRestore = false
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Chiave non disponibile", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline)
                        .foregroundStyle(.orange)
                    Text("Vault non riesce a leggere la sua chiave. Succede se hai modificato il Face ID (aggiunto o rimosso un volto), se hai ripristinato un backup dell'iPhone su un altro dispositivo, oppure se l'app è stata firmata con un altro ID Apple.")
                    Text("Le password sono ancora nel file cifrato, ma senza la chiave non si possono aprire. Ripristina il tuo backup di Vault.")
                }

                Section {
                    Button {
                        showRestore = true
                    } label: {
                        Label("Ripristina da un backup", systemImage: "arrow.down.doc.fill")
                    }
                    Button {
                        store.backToLock()
                    } label: {
                        Label("Riprova a sbloccare", systemImage: "arrow.clockwise")
                    }
                }

                Section {
                    Button("Cancella tutto e ricomincia", role: .destructive) {
                        confirmReset = true
                    }
                } footer: {
                    Text("Elimina la cassaforte da questo dispositivo. Fallo solo se hai già un backup o non ti servono i dati.")
                }
            }
            .navigationTitle("Vault")
            .confirmationDialog("Cancellare tutto?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Cancella tutto", role: .destructive) { store.resetEverything() }
            } message: {
                Text("Le voci su questo dispositivo verranno eliminate. Non si può annullare.")
            }
            .sheet(isPresented: $showRestore) {
                ImportBackupView(purpose: .restore(store.unlockMode))
            }
        }
    }
}
