import Foundation
import SwiftData
import AlYaDaGecCore

/// One saved calculation. Results are frozen at save time so later settings changes don't alter them.
@Model
final class SavedItem {
    var id: UUID
    var barcode: String?
    var name: String?
    var platform: String
    var buyPrice: Decimal
    var sellPrice: Decimal
    var shipping: Decimal
    var quantity: Int
    var netProfit: Decimal
    var roi: Decimal
    var margin: Decimal
    var decision: String
    var taxRateUsed: Decimal
    var gstRegisteredUsed: Bool
    var createdAt: Date

    init(name: String?, barcode: String?, platform: Platform, buyPrice: Decimal, sellPrice: Decimal,
         shipping: Decimal, result: CalculationResult, taxRateUsed: Decimal, gstRegisteredUsed: Bool,
         createdAt: Date = .now) {
        self.id = UUID()
        self.name = name
        self.barcode = barcode
        self.platform = platform.rawValue
        self.buyPrice = buyPrice
        self.sellPrice = sellPrice
        self.shipping = shipping
        self.quantity = result.quantity
        self.netProfit = result.netProfit
        self.roi = result.roi
        self.margin = result.margin
        self.decision = result.decision.rawValue
        self.taxRateUsed = taxRateUsed
        self.gstRegisteredUsed = gstRegisteredUsed
        self.createdAt = createdAt
    }

    var platformValue: Platform { Platform(rawValue: platform) ?? .amazonCA }
    var decisionValue: Decision { Decision(rawValue: decision) ?? .pass }
    var totalProfit: Decimal { netProfit * Decimal(quantity) }

    var displayName: String {
        if let name, !name.trimmingCharacters(in: .whitespaces).isEmpty { return name }
        if let barcode, !barcode.isEmpty { return barcode }
        return "Untitled item"
    }

    var record: SavedRecord {
        SavedRecord(createdAt: createdAt, name: name, barcode: barcode, platform: platformValue,
                    buyPrice: buyPrice, sellPrice: sellPrice, shipping: shipping, quantity: quantity,
                    netProfit: netProfit, roi: roi, margin: margin, decision: decisionValue)
    }
}
