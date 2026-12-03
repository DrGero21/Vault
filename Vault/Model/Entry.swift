import Foundation

/// Una voce della cassaforte: un sito/servizio con le sue credenziali.
struct Entry: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var website: String = ""
    var username: String = ""
    var password: String = ""
    var notes: String = ""

    /// Icona scelta dall'utente: un'emoji oppure una piccola immagine (PNG).
    /// Se entrambe sono vuote si mostra l'iniziale del nome su un cerchio colorato.
    var iconEmoji: String? = nil
    var iconImage: Data? = nil

    var createdAt = Date()
    var updatedAt = Date()

    var displayTitle: String {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "Senza nome" : t
    }

    var initial: String {
        displayTitle.first.map { String($0).uppercased() } ?? "?"
    }
}

/// Tutto quello che finisce (cifrato) nel file della cassaforte e nei backup.
struct VaultContents: Codable {
    var version = 1
    var entries: [Entry]
}
