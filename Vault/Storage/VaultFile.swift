import Foundation

/// Il file cifrato della cassaforte, in Application Support (non visibile nell'app File).
enum VaultFile {
    static var url: URL {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("vault.sealed")
    }

    static var exists: Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    static func read() throws -> Data {
        try Data(contentsOf: url)
    }

    /// Scrittura atomica + protezione completa: a iPhone bloccato il file non è leggibile.
    static func write(_ data: Data) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    static func delete() {
        try? FileManager.default.removeItem(at: url)
    }
}
