import Foundation

/// A saved item as plain values, independent of SwiftData.
public struct SavedRecord: Equatable, Sendable {
    public var createdAt: Date
    public var name: String?
    public var barcode: String?
    public var platform: Platform
    public var buyPrice: Decimal
    public var sellPrice: Decimal
    public var shipping: Decimal
    public var quantity: Int
    public var netProfit: Decimal
    public var roi: Decimal
    public var margin: Decimal
    public var decision: Decision

    public init(createdAt: Date, name: String?, barcode: String?, platform: Platform,
                buyPrice: Decimal, sellPrice: Decimal, shipping: Decimal, quantity: Int,
                netProfit: Decimal, roi: Decimal, margin: Decimal, decision: Decision) {
        self.createdAt = createdAt
        self.name = name
        self.barcode = barcode
        self.platform = platform
        self.buyPrice = buyPrice
        self.sellPrice = sellPrice
        self.shipping = shipping
        self.quantity = quantity
        self.netProfit = netProfit
        self.roi = roi
        self.margin = margin
        self.decision = decision
    }
}

/// RFC 4180 CSV export of saved items.
public enum CSVExporter {
    public static let header = "date,name,barcode,platform,buy_price,sell_price,shipping,quantity,net_profit,roi,margin,decision"

    public static func export(_ records: [SavedRecord]) -> String {
        var lines = [header]
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "UTC")
        for r in records {
            let fields = [
                dateFormatter.string(from: r.createdAt),
                escape(r.name ?? ""),
                escape(r.barcode ?? ""),
                r.platform.rawValue,
                number(r.buyPrice), number(r.sellPrice), number(r.shipping),
                String(r.quantity),
                number(r.netProfit), number(r.roi), number(r.margin),
                r.decision == .buy ? "BUY" : "PASS",
            ]
            lines.append(fields.joined(separator: ","))
        }
        return lines.map { $0 + "\r\n" }.joined()
    }

    static func number(_ value: Decimal) -> String {
        let r = MoneyFormat.rounded(value)
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.numberStyle = .decimal
        f.usesGroupingSeparator = false
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f.string(from: r as NSDecimalNumber) ?? "\(r)"
    }

    static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
