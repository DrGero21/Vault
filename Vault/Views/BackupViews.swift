import SwiftUI
import UniformTypeIdentifiers

/// Il file di backup, per il selettore File di iOS.
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

// MARK: - Esporta

struct ExportBackupView: View {
    @EnvironmentObject private var store: VaultStore
    @Environment(\.dismiss) private var dismiss

    @State private var password = ""
    @State private var confirm = ""
    @State private var document: BackupDocument?
    @State private var showExporter = false
    @State private var working = false
    @State private var errorText: String?

    private var problem: String? {
        if password.count < BackupCrypto.minimumPasswordLength {
            return "Almeno \(BackupCrypto.minimumPasswordLength) caratteri (meglio 12 o più)."
        }
        if password != confirm { return "Le due password non coincidono." }
        return nil
    }

    private var fileName: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return "Vault-backup-\(f.string(from: Date()))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("Password del backup", text: $password)
                    SecureField("Ripeti la password", text: $confirm)
                } header: {
                    Text("Scegli una password")
                } footer: {
                    Text(problem ?? "Ok ✓ Ricordala bene: senza questa password il backup non si apre.")
                }

                Section {
                    Button {
                        Task { await create() }
                    } label: {
                        if working {
                            ProgressView()
                        } else {
                            Text("Crea e salva il backup")
                        }
                    }
                    .disabled(problem != nil || working)
                } footer: {
                    Text("Contiene \(store.entries.count) voci. Salvalo in «Sul mio iPhone › Vault» per copiarlo sul PC col cavo, oppure in iCloud Drive, oppure mandalo con AirDrop: è cifrato.")
                }

                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle("Esporta backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") { dismiss() }
                }
            }
            .fileExporter(
                isPresented: $showExporter,
                document: document,
                contentType: .json,
                defaultFilename: fileName
            ) { result in
                switch result {
                case .success:
                    store.showToast("Backup salvato")
                    dismiss()
                case .failure(let error):
                    errorText = error.localizedDescription
                }
            }
        }
        .vaultOverlays()
    }

    private func create() async {
        working = true
        defer { working = false }
        do {
            document = BackupDocument(data: try await store.makeBackup(password: password))
            errorText = nil
            showExporter = true
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// MARK: - Importa / verifica / ripristina

struct ImportBackupView: View {
    enum Purpose {
        case restore(UnlockMode)   // iPhone nuovo o chiave persa: crea la cassaforte dal backup
        case importIntoVault       // cassaforte aperta: verifica, unisci o sostituisci
    }

    @EnvironmentObject private var store: VaultStore
    @Environment(\.dismiss) private var dismiss
    let purpose: Purpose

    @State private var fileData: Data?
    @State private var fileName: String?
    @State private var password = ""
    @State private var showImporter = false
    @State private var working = false
    @State private var verifiedCount: Int?
    @State private var errorText: String?
    @State private var confirmReplace = false

    private var isRestore: Bool {
        if case .restore = purpose { return true }
        return false
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("1 · File di backup") {
                    Button {
                        showImporter = true
                    } label: {
                        Label(fileName ?? "Scegli il file…", systemImage: "doc")
                    }
                }

                Section("2 · Password del backup") {
                    SecureField("Password", text: $password)
                }

                Section {
                    if isRestore {
                        Button("Ripristina") { Task { await restore() } }
                    } else {
                        Button("Verifica soltanto") { Task { _ = await decrypt() } }
                        Button("Aggiungi alle voci attuali") { Task { await importInto(replace: false) } }
                        Button("Sostituisci tutte le voci", role: .destructive) { confirmReplace = true }
                    }
                } footer: {
                    Text(isRestore
                         ? "Le voci del backup diventano la tua cassaforte su questo dispositivo."
                         : "«Verifica» controlla che il backup si apra, senza cambiare niente.")
                }
                .disabled(fileData == nil || password.isEmpty || working)

                if working {
                    Section { ProgressView("Sto aprendo il backup…") }
                }
                if let verifiedCount {
                    Section {
                        Label("Backup valido: \(verifiedCount) voci leggibili", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    }
                }
                if let errorText {
                    Section { Text(errorText).foregroundStyle(.red) }
                }
            }
            .navigationTitle(isRestore ? "Ripristina backup" : "Importa backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Chiudi") { dismiss() }
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json, .data]) { result in
                load(result)
            }
            .confirmationDialog("Sostituire tutte le voci?", isPresented: $confirmReplace, titleVisibility: .visible) {
                Button("Sostituisci", role: .destructive) { Task { await importInto(replace: true) } }
            } message: {
                Text("Le voci attuali verranno rimpiazzate da quelle del backup.")
            }
        }
        .vaultOverlays()
    }

    private func load(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                guard data.count < 100_000_000 else { throw VaultError.invalidBackupFile }
                fileData = data
                fileName = url.lastPathComponent
                verifiedCount = nil
                errorText = nil
            } catch {
                errorText = error.localizedDescription
            }
        case .failure(let error):
            errorText = error.localizedDescription
        }
    }

    /// Apre il backup e restituisce le voci (nil se fallisce).
    private func decrypt() async -> [Entry]? {
        guard let fileData else { return nil }
        working = true
        defer { working = false }
        do {
            let entries = try await store.readBackup(fileData, password: password)
            verifiedCount = entries.count
            errorText = nil
            return entries
        } catch {
            verifiedCount = nil
            errorText = error.localizedDescription
            return nil
        }
    }

    private func importInto(replace: Bool) async {
        guard let entries = await decrypt() else { return }
        if store.importEntries(entries, replace: replace) { dismiss() }
    }

    private func restore() async {
        guard case .restore(let mode) = purpose, let entries = await decrypt() else { return }
        await store.restore(entries, mode: mode)
        if store.state == .unlocked { dismiss() }
    }
}
