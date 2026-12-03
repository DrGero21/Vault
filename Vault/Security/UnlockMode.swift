import Foundation

/// Come si sblocca Vault.
enum UnlockMode: String, CaseIterable, Identifiable {
    /// A: solo biometria. La chiave è legata ai volti/impronte registrati adesso:
    /// se li modifichi, iOS la invalida e serve il backup.
    case biometricOnly
    /// B: biometria, con il codice dell'iPhone come riserva.
    case biometricOrPasscode

    var id: String { rawValue }

    var title: String {
        switch self {
        case .biometricOnly: return "Solo Face ID (consigliato)"
        case .biometricOrPasscode: return "Face ID o codice dell'iPhone"
        }
    }

    var detail: String {
        switch self {
        case .biometricOnly:
            return "Massima sicurezza: chi conosce il codice dell'iPhone non entra. Se modifichi il Face ID (aggiungi o rimuovi un volto) dovrai ripristinare il backup."
        case .biometricOrPasscode:
            return "Più comodo: se Face ID non va puoi usare il codice dell'iPhone. Però chi conosce il codice può aprire Vault."
        }
    }
}
