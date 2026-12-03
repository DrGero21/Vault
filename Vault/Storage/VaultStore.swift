import Foundation
import CryptoKit
import LocalAuthentication
import SwiftUI

enum VaultState {
    case onboarding   // prima apertura: nessuna cassaforte
    case locked       // c'è una cassaforte, serve Face ID
    case unlocked     // aperta: le voci sono in memoria
    case keyLost      // c'è il file ma la chiave non è più leggibile
}

/// Il "cervello" dell'app: tiene lo stato, apre/chiude la cassaforte e salva le modifiche.
/// La chiave e le voci stanno in memoria SOLO mentre l'app è sbloccata.
@MainActor
final class VaultStore: ObservableObject {
    @Published private(set) var state: VaultState
    @Published private(set) var entries: [Entry] = []
    @Published private(set) var unlockMode: UnlockMode
    @Published private(set) var isBusy = false
    @Published var errorMessage: String?
    @Published var toast: String?

    private var key: SymmetricKey?
    private var shouldAutoPrompt = true
    private static let modeDefaultsKey = "unlockMode"

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.modeDefaultsKey) ?? ""
        unlockMode = UnlockMode(rawValue: saved) ?? .biometricOnly
        state = VaultFile.exists ? .locked : .onboarding
    }

    // MARK: - Sblocco e blocco

    func unlock() async {
        guard state == .locked, !isBusy else { return }
        await run {
            let context = try await Authenticator.authenticate(mode: unlockMode, reason: "Sblocca Vault")
            let loadedKey: SymmetricKey
            do {
                loadedKey = try await Self.loadKey(context)
            } catch VaultError.keyMissing {
                state = .keyLost
                return
            }
            let contents = try VaultCodec.decode(VaultCrypto.decrypt(VaultFile.read(), key: loadedKey))
            key = loadedKey
            entries = Self.sorted(contents.entries)
            state = .unlocked
        }
    }

    /// Chiede Face ID da solo quando si apre (o si torna in) l'app, una volta sola.
    func autoUnlockIfNeeded() async {
        guard shouldAutoPrompt, state == .locked else { return }
        shouldAutoPrompt = false
        await unlock()
    }

    /// Chiude la cassaforte e cancella chiave e voci dalla memoria.
    func lock(autoPrompt: Bool) {
        if state == .unlocked {
            key = nil
            entries = []
            state = .locked
        }
        if state == .locked { shouldAutoPrompt = autoPrompt }
    }

    func backToLock() {
        if state == .keyLost {
            state = .locked
            shouldAutoPrompt = false
        }
    }

    // MARK: - Creazione e ripristino

    func createNewVault(mode: UnlockMode) async {
        await restore([], mode: mode, reason: "Conferma per creare la cassaforte")
    }

    /// Crea una cassaforte nuova (chiave nuova) con le voci date: usato dalla prima
    /// configurazione e dal ripristino di un backup su un iPhone nuovo.
    func restore(_ imported: [Entry], mode: UnlockMode,
                 reason: String = "Conferma per ripristinare il backup") async {
        await run {
            _ = try await Authenticator.authenticate(mode: mode, reason: reason)
            let newKey = SymmetricKey(size: .bits256)
            let sealed = try VaultCrypto.encrypt(VaultCodec.encode(VaultContents(entries: imported)), key: newKey)
            try KeyStore.save(newKey, mode: mode)
            try VaultFile.write(sealed)
            setMode(mode)
            key = newKey
            entries = Self.sorted(imported)
            state = .unlocked
        }
    }

    /// Elimina cassaforte e chiave da questo dispositivo. Non si può annullare.
    func resetEverything() {
        KeyStore.delete()
        VaultFile.delete()
        key = nil
        entries = []
        state = .onboarding
    }

    // MARK: - Voci

    @discardableResult
    func save(_ entry: Entry) -> Bool {
        var updated = entry
        updated.updatedAt = Date()
        var newEntries = entries
        if let i = newEntries.firstIndex(where: { $0.id == updated.id }) {
            newEntries[i] = updated
        } else {
            newEntries.append(updated)
        }
        return commit(newEntries)
    }

    func delete(_ ids: Set<UUID>) {
        commit(entries.filter { !ids.contains($0.id) })
    }

    // MARK: - Impostazioni

    func changeUnlockMode(to newMode: UnlockMode) async {
        guard state == .unlocked, newMode != unlockMode, let key else { return }
        guard Authenticator.isAvailable(newMode) else {
            errorMessage = VaultError.authUnavailable.errorDescription
            return
        }
        await run {
            _ = try await Authenticator.authenticate(mode: unlockMode, reason: "Conferma per cambiare il metodo di sblocco")
            do {
                try KeyStore.save(key, mode: newMode)
            } catch {
                try? KeyStore.save(key, mode: unlockMode)   // rimette com'era
                throw error
            }
            setMode(newMode)
            showToast("Metodo di sblocco aggiornato")
        }
    }

    // MARK: - Backup

    func makeBackup(password: String) async throws -> Data {
        let plain = try VaultCodec.encode(VaultContents(entries: entries))
        return try await Task.detached { try BackupCrypto.seal(plain, password: password) }.value
    }

    /// Apre un backup e restituisce le voci, senza modificare niente.
    func readBackup(_ fileData: Data, password: String) async throws -> [Entry] {
        let plain = try await Task.detached { try BackupCrypto.open(fileData, password: password) }.value
        do {
            return try VaultCodec.decode(plain).entries
        } catch {
            throw VaultError.invalidBackupFile
        }
    }

    /// Importa voci nella cassaforte aperta. Con `replace` sostituisce tutto,
    /// altrimenti unisce (a parità di voce tiene la versione modificata più di recente).
    @discardableResult
    func importEntries(_ imported: [Entry], replace: Bool) -> Bool {
        var result: [UUID: Entry] = replace ? [:] : Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
        for entry in imported {
            if let existing = result[entry.id], existing.updatedAt >= entry.updatedAt { continue }
            result[entry.id] = entry
        }
        guard commit(Array(result.values)) else { return false }
        showToast("Importate \(imported.count) voci")
        return true
    }

    // MARK: - Appunti e messaggi

    func copy(_ value: String, label: String) {
        guard !value.isEmpty else { return }
        Clipboard.copy(value)
        showToast("\(label) copiato · si cancella tra \(Int(Clipboard.clearAfter)) s")
    }

    func showToast(_ text: String) {
        toast = text
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if self?.toast == text { self?.toast = nil }
        }
    }

    // MARK: - Interni

    /// Cifra e scrive le voci; aggiorna la memoria solo se il salvataggio è riuscito.
    @discardableResult
    private func commit(_ newEntries: [Entry]) -> Bool {
        do {
            guard let key else { throw VaultError.keyMissing }
            let sealed = try VaultCrypto.encrypt(VaultCodec.encode(VaultContents(entries: newEntries)), key: key)
            try VaultFile.write(sealed)
            entries = Self.sorted(newEntries)
            return true
        } catch {
            errorMessage = "Salvataggio non riuscito: \(error.localizedDescription)"
            return false
        }
    }

    private func run(_ work: () async throws -> Void) async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await work()
        } catch VaultError.cancelled {
            // annullato dall'utente: nessun messaggio
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func setMode(_ mode: UnlockMode) {
        unlockMode = mode
        UserDefaults.standard.set(mode.rawValue, forKey: Self.modeDefaultsKey)
    }

    private nonisolated static func loadKey(_ context: LAContext) async throws -> SymmetricKey {
        try await Task.detached { try KeyStore.load(context: context) }.value
    }

    private static func sorted(_ list: [Entry]) -> [Entry] {
        list.sorted { $0.displayTitle.localizedCaseInsensitiveCompare($1.displayTitle) == .orderedAscending }
    }
}
