import Foundation
import Security

/// Tutti gli errori che l'app può mostrare, con un messaggio in italiano.
enum VaultError: LocalizedError {
    case cancelled                 // l'utente ha annullato: non si mostra niente
    case authUnavailable
    case passcodeNotSet
    case biometryLockout
    case authFailed
    case keyMissing                // la chiave nel Portachiavi non è più leggibile
    case keychain(OSStatus)
    case corruptVault
    case invalidBackupFile
    case wrongBackupPassword

    var errorDescription: String? {
        switch self {
        case .cancelled:
            return nil
        case .authUnavailable:
            return "Face ID non disponibile. Controlla che sia attivo in Impostazioni › Face ID e codice."
        case .passcodeNotSet:
            return "Per usare Vault l'iPhone deve avere un codice di sblocco. Impostalo in Impostazioni › Face ID e codice."
        case .biometryLockout:
            return "Face ID è bloccato dopo troppi tentativi. Blocca e sblocca l'iPhone con il codice, poi riprova."
        case .authFailed:
            return "Autenticazione non riuscita."
        case .keyMissing:
            return "La chiave della cassaforte non è disponibile su questo dispositivo."
        case .keychain(let status):
            return "Errore del Portachiavi (codice \(status))."
        case .corruptVault:
            return "Il file della cassaforte è danneggiato oppure non corrisponde alla chiave."
        case .invalidBackupFile:
            return "Questo file non è un backup di Vault valido."
        case .wrongBackupPassword:
            return "Password del backup sbagliata, oppure il file è danneggiato."
        }
    }
}
