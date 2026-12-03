import SwiftUI

/// Elenco delle voci, con ricerca.
struct EntryListView: View {
    @EnvironmentObject private var store: VaultStore
    @State private var searchText = ""
    @State private var newEntry: Entry?
    @State private var pendingDelete: Entry?
    @State private var showGenerator = false
    @State private var showSettings = false

    private var filtered: [Entry] {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return store.entries }
        return store.entries.filter {
            $0.title.localizedCaseInsensitiveContains(q)
                || $0.website.localizedCaseInsensitiveContains(q)
                || $0.username.localizedCaseInsensitiveContains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { entry in
                    NavigationLink(value: entry.id) {
                        EntryRow(entry: entry)
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            store.copy(entry.password, label: "Password")
                        } label: {
                            Label("Copia password", systemImage: "doc.on.doc")
                        }
                        .tint(Theme.accent)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            pendingDelete = entry
                        } label: {
                            Label("Elimina", systemImage: "trash")
                        }
                    }
                }
            }
            .overlay {
                if store.entries.isEmpty {
                    EmptyHint(icon: "key.fill",
                              title: "Nessuna password",
                              text: "Tocca + per aggiungere la prima voce.")
                } else if filtered.isEmpty {
                    EmptyHint(icon: "magnifyingglass",
                              title: "Nessun risultato",
                              text: "Nessuna voce contiene «\(searchText)».")
                }
            }
            .navigationTitle("Vault")
            .navigationDestination(for: UUID.self) { id in
                EntryDetailView(entryID: id)
            }
            .searchable(text: $searchText, prompt: "Cerca")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        store.lock(autoPrompt: false)
                    } label: {
                        Image(systemName: "lock")
                    }
                    .accessibilityLabel("Blocca")
                }
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Impostazioni")
                    Button { showGenerator = true } label: { Image(systemName: "dice") }
                        .accessibilityLabel("Generatore di password")
                    Button { newEntry = Entry(title: "") } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Nuova voce")
                }
            }
            .confirmationDialog(
                "Eliminare «\(pendingDelete?.displayTitle ?? "")»?",
                isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                titleVisibility: .visible
            ) {
                Button("Elimina", role: .destructive) {
                    if let entry = pendingDelete { store.delete([entry.id]) }
                    pendingDelete = nil
                }
            }
            .sheet(item: $newEntry) { entry in
                EntryEditView(entry: entry, isNew: true)
            }
            .sheet(isPresented: $showGenerator) {
                GeneratorView()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }
}

private struct EntryRow: View {
    let entry: Entry

    var body: some View {
        HStack(spacing: 12) {
            EntryIconView(entry: entry, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.displayTitle)
                    .font(.headline)
                let subtitle = entry.username.isEmpty ? entry.website : entry.username
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct EmptyHint: View {
    let icon: String
    let title: String
    let text: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(title).font(.headline)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}
