import UIKit
import UniformTypeIdentifiers

/// Copia negli appunti in modo sicuro:
/// - `localOnly`: NON passa agli altri dispositivi Apple (Appunti universali);
/// - `expirationDate`: iOS cancella il contenuto da solo dopo 30 secondi,
///   anche se nel frattempo l'app è chiusa.
@MainActor
enum Clipboard {
    static let clearAfter: TimeInterval = 30

    static func copy(_ text: String) {
        UIPasteboard.general.setItems(
            [[UTType.utf8PlainText.identifier: text]],
            options: [
                .localOnly: true,
                .expirationDate: Date().addingTimeInterval(clearAfter),
            ]
        )
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
