import Foundation

/// Rounding and en-CA display of money and percentages.
public enum MoneyFormat {
    /// Rounds to `scale` decimals, halves away from zero (half-up for positive amounts).
    public static func rounded(_ value: Decimal, scale: Int = 2) -> Decimal {
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, scale, .plain)
        return result
    }

    /// "$13.90", "-$8.70"
    public static func currency(_ value: Decimal) -> String {
        let r = rounded(value)
        let body = number(r.magnitude)
        return r < 0 ? "-$\(body)" : "$\(body)"
    }

    /// 0.615044 -> "61.50%"
    public static func percent(_ ratio: Decimal) -> String {
        let r = rounded(ratio * 100)
        let body = number(r.magnitude)
        return r < 0 ? "-\(body)%" : "\(body)%"
    }

    private static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_CA")
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.usesGroupingSeparator = true
        return f
    }()

    private static func number(_ value: Decimal) -> String {
        formatter.string(from: value as NSDecimalNumber) ?? "\(value)"
    }
}
