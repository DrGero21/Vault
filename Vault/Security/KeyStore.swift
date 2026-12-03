import Foundation
import CryptoKit
import LocalAuthentication
import Security

/// Conserva la chiave della cassaforte (256 bit casuali) nel Portachiavi di iOS.
///
/// - `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`: leggibile solo a iPhone sbloccato,
///   non va su iCloud e non viene copiata nei backup né su altri dispositivi.
/// - Controllo d'accesso: `.biometryCurrentSet` (modalità A) oppure `.userPresence` (modalità B).
///   È il chip di sicurezza a consegnare la chiave solo dopo Face ID/codice.
enum KeyStore {
    private static let service = "Vault"
    private static let account = "vault-master-key"

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    static func save(_ key: SymmetricKey, mode: UnlockMode) throws {
        let flags: SecAccessControlCreateFlags =
            mode == .biometricOnly ? .biometryCurrentSet : .userPresence

        guard let access = SecAccessControlCreateWithFlags(
            nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, flags, nil
        ) else {
            throw VaultError.keychain(errSecParam)
        }

        delete()
        var query = baseQuery
        query[kSecAttrAccessControl as String] = access
        query[kSecValueData as String] = key.withUnsafeBytes { Data($0) }

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw VaultError.keychain(status) }
    }

    /// Legge la chiave usando un contesto già autenticato con `Authenticator`.
    /// Blocca il thread: va chiamata fuori dal main thread.
    static func load(context: LAContext) throws -> SymmetricKey {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecUseAuthenticationContext as String] = context

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess:
            guard let data = result as? Data, data.count == 32 else { throw VaultError.keyMissing }
            return SymmetricKey(data: data)
        case errSecUserCanceled:
            throw VaultError.cancelled
        case errSecItemNotFound, errSecAuthFailed:
            // Chiave assente o invalidata (es. Face ID modificato in modalità A).
            throw VaultError.keyMissing
        default:
            throw VaultError.keychain(status)
        }
    }

    static func delete() {
        SecItemDelete(baseQuery as CFDictionary)
    }
}
