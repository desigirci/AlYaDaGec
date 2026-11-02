import Foundation

/// Turns what the user typed into a money amount.
/// Accepts "12.99", "12,99", "$12.99", " 12.99 ", "1,234.50". Returns nil for anything else.
public enum DecimalParser {
    public static func parse(_ text: String) -> Decimal? {
        var s = text.replacingOccurrences(of: "$", with: "")
        s = s.filter { !$0.isWhitespace }
        guard !s.isEmpty else { return nil }

        if s.contains(",") && s.contains(".") {
            s = s.replacingOccurrences(of: ",", with: "")      // comma = thousands separator
        } else if s.contains(",") {
            s = s.replacingOccurrences(of: ",", with: ".")     // single comma = decimal separator
        }
        guard s.filter({ $0 == "." }).count <= 1 else { return nil }
        let allowed = Set("0123456789.-")
        guard s.allSatisfy({ allowed.contains($0) }) else { return nil }
        guard s.contains(where: { $0.isNumber }) else { return nil }
        return Decimal(string: s, locale: Locale(identifier: "en_US_POSIX"))
    }
}

extension DecimalParser {
    /// The value to save when a settings field is committed, or nil to keep the saved value
    /// (field empty, not a number, or unchanged — so opening a screen never writes overrides).
    public static func editedValue(_ text: String, from current: Decimal) -> Decimal? {
        guard let value = parse(text), value != current else { return nil }
        return value
    }
}

/// Turns the quantity field into a whole number of at least 1.
public enum QuantityParser {
    public static func parse(_ text: String) -> Int {
        guard let n = Int(text.trimmingCharacters(in: .whitespaces)), n >= 1 else { return 1 }
        return n
    }
}
