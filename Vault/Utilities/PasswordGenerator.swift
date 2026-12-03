import Foundation

struct PasswordOptions: Equatable {
    var length = 20
    var uppercase = true
    var lowercase = true
    var digits = true
    var symbols = true
}

/// Generatore di password casuali. Usa `SystemRandomNumberGenerator`,
/// cioè il generatore crittograficamente sicuro del sistema.
enum PasswordGenerator {
    static let uppercaseSet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    static let lowercaseSet = Array("abcdefghijklmnopqrstuvwxyz")
    static let digitSet = Array("0123456789")
    static let symbolSet = Array("!@#$%^&*()-_=+[]{};:,.?/")

    private static func sets(for o: PasswordOptions) -> [[Character]] {
        var sets: [[Character]] = []
        if o.uppercase { sets.append(uppercaseSet) }
        if o.lowercase { sets.append(lowercaseSet) }
        if o.digits { sets.append(digitSet) }
        if o.symbols { sets.append(symbolSet) }
        return sets.isEmpty ? [lowercaseSet] : sets
    }

    static func generate(_ o: PasswordOptions) -> String {
        var rng = SystemRandomNumberGenerator()
        let sets = sets(for: o)
        let all = sets.flatMap { $0 }

        // Almeno un carattere per ogni tipo scelto, il resto a caso, poi mescola.
        var chars = sets.map { $0.randomElement(using: &rng)! }
        while chars.count < max(o.length, sets.count) {
            chars.append(all.randomElement(using: &rng)!)
        }
        chars.shuffle(using: &rng)
        return String(chars)
    }

    /// Stima della robustezza in bit di entropia.
    static func entropyBits(_ o: PasswordOptions) -> Int {
        let pool = sets(for: o).reduce(0) { $0 + $1.count }
        return Int(Double(o.length) * log2(Double(pool)))
    }

    static func strengthLabel(_ o: PasswordOptions) -> String {
        let bits = entropyBits(o)
        let label: String
        switch bits {
        case ..<60: label = "debole"
        case ..<80: label = "buona"
        case ..<100: label = "forte"
        default: label = "fortissima"
        }
        return "\(label) (\(bits) bit)"
    }
}
