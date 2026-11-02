import XCTest
import AlYaDaGecCore
@testable import AlYaDaGec

@MainActor
final class SettingsModelTests: XCTestCase {
    private var suite: String!
    private var ud: UserDefaults { UserDefaults(suiteName: suite)! }
    private func reload() -> FeeSettings { FeeSettingsStore(defaults: ud).load() }

    override func setUp() async throws {
        suite = UUID().uuidString
    }

    func test_updateFee_invalid_returnsErrorAndDoesNotPersist() {
        let model = SettingsModel(store: FeeSettingsStore(defaults: ud))
        let error = model.updateFee(PlatformFee(commissionRate: Decimal(string: "1.5")!, fixedFee: 0), for: .ebay, isPro: true)
        XCTAssertEqual(error, .invalidRate)
        XCTAssertEqual(reload().fee(for: .ebay), FeeDefaults.fee(for: .ebay))
    }

    func test_updateFee_valid_persists() {
        let model = SettingsModel(store: FeeSettingsStore(defaults: ud))
        let fee = PlatformFee(commissionRate: Decimal(string: "0.10")!, fixedFee: 1)
        XCTAssertNil(model.updateFee(fee, for: .ebay, isPro: true))
        XCTAssertEqual(reload().fee(for: .ebay), fee)
    }

    func test_freeUserLockedFee_returnsRequiresPro() {
        let model = SettingsModel(store: FeeSettingsStore(defaults: ud))
        let error = model.updateFee(PlatformFee(commissionRate: Decimal(string: "0.10")!, fixedFee: 0), for: .ebay, isPro: false)
        XCTAssertEqual(error, .requiresPro)
    }

    func test_updateThresholds_persists_andRejectsNegative() {
        let model = SettingsModel(store: FeeSettingsStore(defaults: ud))
        XCTAssertNil(model.updateThresholds(minROI: Decimal(string: "0.5")!, minProfit: 8))
        XCTAssertEqual(reload().minROI, Decimal(string: "0.5"))
        XCTAssertEqual(model.updateThresholds(minROI: 1, minProfit: -1), .invalidAmount)
        XCTAssertEqual(reload().minProfit, 8)
    }

    func test_resetFees_persists() {
        let model = SettingsModel(store: FeeSettingsStore(defaults: ud))
        _ = model.updateFee(PlatformFee(commissionRate: Decimal(string: "0.10")!, fixedFee: 1), for: .ebay, isPro: true)
        model.resetFees()
        XCTAssertEqual(reload().fee(for: .ebay), FeeDefaults.fee(for: .ebay))
    }
}
