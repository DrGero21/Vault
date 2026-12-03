import Foundation
import LocalAuthentication

/// Chiede Face ID (o il codice, se la modalità lo permette) tramite LocalAuthentication.
/// Il contesto restituito viene poi passato al Portachiavi, così non serve una seconda richiesta.
enum Authenticator {
    static func policy(for mode: UnlockMode) -> LAPolicy {
        switch mode {
        case .biometricOnly: return .deviceOwnerAuthenticationWithBiometrics
        case .biometricOrPasscode: return .deviceOwnerAuthentication
        }
    }

    static func isAvailable(_ mode: UnlockMode) -> Bool {
        LAContext().canEvaluatePolicy(policy(for: mode), error: nil)
    }

    static func authenticate(mode: UnlockMode, reason: String) async throws -> LAContext {
        let context = LAContext()
        if mode == .biometricOnly {
            context.localizedFallbackTitle = ""   // nasconde il pulsante "Inserisci codice"
        }

        var error: NSError?
        guard context.canEvaluatePolicy(policy(for: mode), error: &error) else {
            switch LAError.Code(rawValue: error?.code ?? 0) {
            case .biometryLockout: throw VaultError.biometryLockout
            case .passcodeNotSet: throw VaultError.passcodeNotSet
            default: throw VaultError.authUnavailable
            }
        }

        do {
            _ = try await context.evaluatePolicy(policy(for: mode), localizedReason: reason)
        } catch let error as LAError {
            switch error.code {
            case .userCancel, .appCancel, .systemCancel, .userFallback:
                throw VaultError.cancelled
            case .biometryLockout:
                throw VaultError.biometryLockout
            default:
                throw VaultError.authFailed
            }
        }
        return context
    }
}
