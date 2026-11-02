import Foundation

public enum FeeSettingsError: Error, Equatable {
    case invalidRate, invalidAmount, requiresPro
}

/// The user's choices from the Settings screen.
public struct FeeSettings: Codable, Equatable, Sendable {
    public var province: Province
    public var gstRegistered: Bool
    public private(set) var minROI: Decimal
    public private(set) var minProfit: Decimal
    public private(set) var fees: [Platform: PlatformFee]

    public static var defaults: FeeSettings {
        FeeSettings(province: .on, gstRegistered: false,
                    minROI: FeeDefaults.minROI, minProfit: FeeDefaults.minProfit, fees: [:])
    }

    public func fee(for platform: Platform) -> PlatformFee {
        fees[platform] ?? FeeDefaults.fee(for: platform)
    }

    /// Registered sellers only carry the tax they can't claim back.
    public var purchaseTaxRate: Decimal {
        let tax = FeeDefaults.tax(for: province)
        return gstRegistered ? tax.nonRecoverable : tax.total
    }

    /// Free users may only change Amazon.ca's fixed (FBA) fee.
    public mutating func setFee(_ newFee: PlatformFee, for platform: Platform, isPro: Bool) throws {
        guard newFee.commissionRate >= 0 && newFee.commissionRate <= 1 else { throw FeeSettingsError.invalidRate }
        guard newFee.fixedFee >= 0 else { throw FeeSettingsError.invalidAmount }
        if !isPro {
            let current = fee(for: platform)
            let onlyAmazonFixedChanged = platform == .amazonCA && newFee.commissionRate == current.commissionRate
            guard onlyAmazonFixedChanged else { throw FeeSettingsError.requiresPro }
        }
        fees[platform] = newFee
    }

    public mutating func setThresholds(minROI: Decimal, minProfit: Decimal) throws {
        guard minROI >= 0 else { throw FeeSettingsError.invalidRate }
        guard minProfit >= 0 else { throw FeeSettingsError.invalidAmount }
        self.minROI = minROI
        self.minProfit = minProfit
    }

    public mutating func resetFees() {
        fees = [:]
    }

    public func makeInput(buy: Decimal?, sell: Decimal?, shipping: Decimal?, quantity: Int,
                          platform: Platform) -> CalculationInput {
        CalculationInput(buyPrice: buy, sellPrice: sell, shipping: shipping, quantity: quantity,
                         purchaseTaxRate: purchaseTaxRate, fee: fee(for: platform),
                         minROI: minROI, minProfit: minProfit)
    }
}

/// Saves settings as JSON in UserDefaults.
public struct FeeSettingsStore {
    public static let key = "feeSettings.v1"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> FeeSettings {
        guard let data = defaults.data(forKey: Self.key),
              let settings = try? JSONDecoder().decode(FeeSettings.self, from: data) else { return .defaults }
        return settings
    }

    public func save(_ settings: FeeSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
