import SwiftUI

/// 🎨 Tutti i colori e le misure dell'app in un posto solo.
/// Cambia qui e cambia tutta l'app.
enum Theme {
    /// Colore principale (pulsanti, icone, spunte).
    static let accent = Color.indigo

    /// Colori dei cerchi con l'iniziale, quando una voce non ha un'icona.
    static let avatarColors: [Color] = [.red, .orange, .green, .teal, .blue, .indigo, .purple, .pink]

    /// Arrotondamento delle icone (in proporzione alla loro grandezza).
    static let iconCornerRatio: CGFloat = 0.22

    /// Sceglie sempre lo stesso colore per lo stesso nome.
    static func color(for text: String) -> Color {
        let sum = text.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return avatarColors[sum % avatarColors.count]
    }
}
