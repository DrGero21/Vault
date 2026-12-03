import Foundation
import CryptoKit

/// Cifratura AES-256-GCM (CryptoKit). GCM verifica anche che i dati non siano stati alterati.
/// Il risultato "combined" contiene: nonce (12 byte) + dati cifrati + tag (16 byte).
enum VaultCrypto {
    static func encrypt(_ plaintext: Data, key: SymmetricKey) throws -> Data {
        let box = try AES.GCM.seal(plaintext, using: key)   // nonce casuale nuovo ogni volta
        guard let combined = box.combined else { throw VaultError.corruptVault }
        return combined
    }

    static func decrypt(_ data: Data, key: SymmetricKey) throws -> Data {
        do {
            let box = try AES.GCM.SealedBox(combined: data)
            return try AES.GCM.open(box, using: key)
        } catch {
            throw VaultError.corruptVault
        }
    }
}

/// Trasforma il contenuto della cassaforte in JSON e viceversa (prima di cifrarlo).
enum VaultCodec {
    static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.sortedKeys]
        return e
    }

    static func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    static func encode(_ contents: VaultContents) throws -> Data {
        try encoder().encode(contents)
    }

    static func decode(_ data: Data) throws -> VaultContents {
        do {
            return try decoder().decode(VaultContents.self, from: data)
        } catch {
            throw VaultError.corruptVault
        }
    }
}
