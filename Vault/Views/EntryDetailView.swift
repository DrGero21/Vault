import SwiftUI

/// Dettaglio di una voce: copia con un tocco, mostra/nascondi password, modifica, elimina.
struct EntryDetailView: View {
    @EnvironmentObject private var store: VaultStore
    @Environment(\.dismiss) private var dismiss
    let entryID: UUID

    @State private var editing: Entry?
    @State private var confirmDelete = false

    var body: some View {
        if let entry = store.entries.first(where: { $0.id == entryID }) {
            List {
                Section {
                    HStack(spacing: 16) {
                        EntryIconView(entry: entry, size: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.displayTitle).font(.title2.bold())
                            if !entry.website.isEmpty {
                                Text(entry.website).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    if !entry.username.isEmpty {
                        FieldRow(label: "Utente", value: entry.username)
                    }
                    if !entry.password.isEmpty {
                        FieldRow(label: "Password", value: entry.password, secret: true)
                    }
                    if !entry.website.isEmpty {
                        FieldRow(label: "Sito", value: entry.website)
                    }
                }

                if !entry.notes.isEmpty {
                    Section("Note") {
                        Text(entry.notes).textSelection(.enabled)
                    }
                }

                Section {
                    Text("Modificata il \(entry.updatedAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button("Elimina voce", role: .destructive) { confirmDelete = true }
                }
            }
            .navigationTitle(entry.displayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Modifica") { editing = entry }
            }
            .sheet(item: $editing) { entry in
                EntryEditView(entry: entry, isNew: false)
            }
            .confirmationDialog("Eliminare questa voce?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Elimina", role: .destructive) {
                    store.delete([entry.id])
                    dismiss()
                }
            }
        } else {
            EmptyHint(icon: "questionmark", title: "Voce non trovata", text: "")
        }
    }
}

/// Una riga con etichetta, valore e pulsante "copia" (e "mostra" per le password).
struct FieldRow: View {
    @EnvironmentObject private var store: VaultStore
    let label: String
    let value: String
    var secret = false
    @State private var revealed = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if secret && !revealed {
                    Text(String(repeating: "•", count: 10))
                } else {
                    Text(value)
                        .font(secret ? .body.monospaced() : .body)
                        .textSelection(.enabled)
                }
            }
            Spacer()
            if secret {
                Button {
                    revealed.toggle()
                } label: {
                    Image(systemName: revealed ? "eye.slash" : "eye")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(revealed ? "Nascondi" : "Mostra")
            }
            Button {
                store.copy(value, label: label)
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Copia \(label)")
        }
    }
}
