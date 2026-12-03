import SwiftUI
import PhotosUI

/// Crea o modifica una voce.
struct EntryEditView: View {
    @EnvironmentObject private var store: VaultStore
    @Environment(\.dismiss) private var dismiss

    @State private var entry: Entry
    let isNew: Bool

    @State private var showPassword = false
    @State private var showGenerator = false
    @State private var photoItem: PhotosPickerItem?

    init(entry: Entry, isNew: Bool) {
        _entry = State(initialValue: entry)
        self.isNew = isNew
    }

    private var canSave: Bool {
        !entry.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Tiene solo l'ultimo carattere scritto (una emoji sola).
    private var emojiBinding: Binding<String> {
        Binding(
            get: { entry.iconEmoji ?? "" },
            set: { newValue in
                let last = newValue.trimmingCharacters(in: .whitespaces).suffix(1)
                entry.iconEmoji = last.isEmpty ? nil : String(last)
                if !last.isEmpty { entry.iconImage = nil }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        EntryIconView(entry: entry, size: 72)
                        Spacer()
                    }
                    TextField("Emoji (es. ▶️)", text: emojiBinding)
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("Scegli un'immagine dalle Foto", systemImage: "photo")
                    }
                    if entry.iconEmoji != nil || entry.iconImage != nil {
                        Button("Usa l'iniziale", role: .destructive) {
                            entry.iconEmoji = nil
                            entry.iconImage = nil
                            photoItem = nil
                        }
                    }
                } header: {
                    Text("Icona")
                } footer: {
                    Text("L'immagine viene rimpicciolita e salvata cifrata dentro Vault.")
                }

                Section("Dati") {
                    TextField("Nome (es. Google / YouTube)", text: $entry.title)
                    TextField("Sito (es. youtube.com)", text: $entry.website)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Utente o email", text: $entry.username)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    HStack {
                        Group {
                            if showPassword {
                                TextField("Password", text: $entry.password)
                            } else {
                                SecureField("Password", text: $entry.password)
                            }
                        }
                        .font(.body.monospaced())
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(showPassword ? "Nascondi password" : "Mostra password")

                        Button {
                            showGenerator = true
                        } label: {
                            Image(systemName: "dice")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Genera password")
                    }
                }

                Section("Note") {
                    TextEditor(text: $entry.notes)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle(isNew ? "Nuova voce" : "Modifica")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annulla") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salva") {
                        if store.save(entry) { dismiss() }
                    }
                    .disabled(!canSave)
                }
            }
            .sheet(isPresented: $showGenerator) {
                GeneratorView { entry.password = $0 }
            }
            .onChange(of: photoItem) { item in
                Task { await loadPhoto(item) }
            }
        }
        .vaultOverlays()
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let icon = IconImage.thumbnail(from: image)
        else { return }
        entry.iconImage = icon
        entry.iconEmoji = nil
    }
}
