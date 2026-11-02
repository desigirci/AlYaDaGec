import Foundation

/// Everything the calculator needs for one item. Amounts are CAD.
public struct CalculationInput: Equatable, Sendable {
    public var buyPrice: Decimal?
    public var sellPrice: Decimal?
    public var shipping: Decimal?
    public var quantity: Int
    /// The tax rate actually added to cost (already chosen for registered/unregistered sellers).
    public var purchaseTaxRate: Decimal
    public var fee: PlatformFee
    public var minROI: Decimal
    public var minProfit: Decimal

    public init(buyPrice: Decimal?, sellPrice: Decimal?, shipping: Decimal?, quantity: Int,
                purchaseTaxRate: Decimal, fee: PlatformFee, minROI: Decimal, minProfit: Decimal) {
        self.buyPrice = buyPrice
        self.sellPrice = sellPrice
        self.shipping = shipping
        self.quantity = quantity
        self.purchaseTaxRate = purchaseTaxRate
        self.fee = fee
        self.minROI = minROI
        self.minProfit = minProfit
    }
}

public enum Decision: String, Codable, Sendable {
    case buy, pass
}

public struct CalculationResult: Equatable, Sendable {
    public let effectiveCost: Decimal
    public let platformFee: Decimal
    public let netProfit: Decimal
    public let margin: Decimal
    public let roi: Decimal
    public let totalProfit: Decimal
    public let quantity: Int
    public let decision: Decision

    public var isLoss: Bool { netProfit < 0 }
}

public enum ProfitCalculator {
    /// Returns nil until both prices are entered and above zero.
    public static func calculate(_ input: CalculationInput) -> CalculationResult? {
        guard let buy = input.buyPrice, buy > 0,
              let sell = input.sellPrice, sell > 0 else { return nil }

        let shipping = input.shipping ?? 0
        let quantity = max(input.quantity, 1)

        let effectiveCost = buy + buy * input.purchaseTaxRate
        let platformFee = sell * input.fee.commissionRate + input.fee.fixedFee
        let netProfit = sell - platformFee - shipping - effectiveCost
        let margin = netProfit / sell
        let roi = netProfit / effectiveCost
        let totalProfit = netProfit * Decimal(quantity)
        let decision: Decision = (roi >= input.minROI && netProfit >= input.minProfit) ? .buy : .pass

        return CalculationResult(effectiveCost: effectiveCost, platformFee: platformFee, netProfit: netProfit,
                                 margin: margin, roi: roi, totalProfit: totalProfit,
                                 quantity: quantity, decision: decision)
    }
}
