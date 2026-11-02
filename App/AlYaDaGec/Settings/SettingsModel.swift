import Foundation
import Observation
import AlYaDaGecCore

/// Holds the user's settings and saves every change.
@MainActor
@Observable
final class SettingsModel {
    @ObservationIgnored private let store: FeeSettingsStore

    var settings: FeeSettings {
        didSet { store.save(settings) }
    }

    init(store: FeeSettingsStore = FeeSettingsStore()) {
        self.store = store
        self.settings = store.load()
    }

    /// Returns the validation error, or nil when the fee was saved.
    func updateFee(_ fee: PlatformFee, for platform: Platform, isPro: Bool) -> FeeSettingsError? {
        var copy = settings
        do {
            try copy.setFee(fee, for: platform, isPro: isPro)
            settings = copy
            return nil
        } catch {
            return error as? FeeSettingsError ?? .invalidAmount
        }
    }

    func updateThresholds(minROI: Decimal, minProfit: Decimal) -> FeeSettingsError? {
        var copy = settings
        do {
            try copy.setThresholds(minROI: minROI, minProfit: minProfit)
            settings = copy
            return nil
        } catch {
            return error as? FeeSettingsError ?? .invalidAmount
        }
    }

    func resetFees() {
        settings.resetFees()
    }
}
