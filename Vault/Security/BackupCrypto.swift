import Foundation
import CryptoKit
import CommonCrypto
import Security

/// Formato del file di backup (JSON leggibile; il contenuto vero è in `ciphertext`, cifrato).
struct BackupFile: Codable {
    var format = BackupCrypto.formatName
    var version = 1
    var kdf = "PBKDF2-HMAC-SHA256"
    var iterations: Int
    var salt: Data           // 16 byte casuali, diversi per ogni backup
    var createdAt: Date
    var ciphertext: Data     // AES-256-GCM (nonce + dati + tag)
}

/// Backup cifrato con una password scelta dall'utente.
///
/// La chiave si ricava dalla password con PBKDF2-HMAC-SHA256 (600.000 iterazioni, salt casuale):
/// così indovinare la password per tentativi diventa lentissimo.
/// Il backup NON dipende dal Portachiavi né dal dispositivo: si apre su qualsiasi iPhone con la password.
enum BackupCrypto {
    static let formatName = "vault-backup"
    static let iterations = 600_000
    static let minimumPasswordLength = 8

    static func seal(_ plaintext: Data, password: String) throws -> Data {
        let salt = try randomBytes(16)
        let key = try deriveKey(password: password, salt: salt, iterations: iterations)
        let file = BackupFile(
            iterations: iterations,
            salt: salt,
            createdAt: Date(),
            ciphertext: try VaultCrypto.encrypt(plaintext, key: key)
        )
        let encoder = VaultCodec.encoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(file)
    }

    static func open(_ fileData: Data, password: String) throws -> Data {
        guard
            let file = try? VaultCodec.decoder().decode(BackupFile.self, from: fileData),
            file.format == formatName,
            file.version == 1,
            file.kdf == "PBKDF2-HMAC-SHA256",
            (100_000...10_000_000).contains(file.iterations),
            file.salt.count >= 16
        else {
            throw VaultError.invalidBackupFile
        }

        let key = try deriveKey(password: password, salt: file.salt, iterations: file.iterations)
        do {
            return try VaultCrypto.decrypt(file.ciphertext, key: key)
        } catch {
            throw VaultError.wrongBackupPassword
        }
    }

    static func deriveKey(password: String, salt: Data, iterations: Int) throws -> SymmetricKey {
        // Normalizza gli accenti, così "è" scritto in modi diversi dà sempre la stessa chiave.
        let normalized = password.precomposedStringWithCanonicalMapping
        var derived = [UInt8](repeating: 0, count: 32)

        let status = salt.withUnsafeBytes { saltBuffer -> Int32 in
            CCKeyDerivationPBKDF(
                CCPBKDFAlgorithm(kCCPBKDF2),
                normalized, normalized.utf8.count,
                saltBuffer.bindMemory(to: UInt8.self).baseAddress, salt.count,
                CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                UInt32(iterations),
                &derived, derived.count
            )
        }
        guard status == Int32(kCCSuccess) else { throw VaultError.invalidBackupFile }

        let key = SymmetricKey(data: derived)
        for i in derived.indices { derived[i] = 0 }
        return key
    }

    static func randomBytes(_ count: Int) throws -> Data {
        var bytes = [UInt8](repeating: 0, count: count)
        guard SecRandomCopyBytes(kSecRandomDefault, count, &bytes) == errSecSuccess else {
            throw VaultError.keychain(errSecParam)
        }
        return Data(bytes)
    }
}
