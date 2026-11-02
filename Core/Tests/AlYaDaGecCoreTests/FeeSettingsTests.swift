import XCTest
@testable import AlYaDaGecCore

final class FeeSettingsTests: XCTestCase {
    private func d(_ s: String) -> Decimal { Decimal(string: s)! }

    func test_defaults() {
        let s = FeeSettings.defaults
        XCTAssertEqual(s.province, .on)
        XCTAssertFalse(s.gstRegistered)
        XCTAssertEqual(s.minROI, d("0.30"))
        XCTAssertEqual(s.minProfit, 5)
        for p in Platform.allCases { XCTAssertEqual(s.fee(for: p), FeeDefaults.fee(for: p)) }
    }

    func test_purchaseTaxRate_registeredUsesNonRecoverable() {
        var s = FeeSettings.defaults
        XCTAssertEqual(s.purchaseTaxRate, d("0.13"))
        s.gstRegistered = true
        XCTAssertEqual(s.purchaseTaxRate, 0)
        s.province = .bc
        XCTAssertEqual(s.purchaseTaxRate, FeeDefaults.tax(for: .bc).nonRecoverable)
        XCTAssertGreaterThan(s.purchaseTaxRate, 0)
    }

    func test_freeUser_canEditAmazonFixedFeeOnly() throws {
        var s = FeeSettings.defaults
        let amazon = s.fee(for: .amazonCA)
        try s.setFee(PlatformFee(commissionRate: amazon.commissionRate, fixedFee: 6), for: .amazonCA, isPro: false)
        XCTAssertEqual(s.fee(for: .amazonCA).fixedFee, 6)
        XCTAssertThrowsError(try s.setFee(PlatformFee(commissionRate: d("0.08"), fixedFee: 6), for: .amazonCA, isPro: false)) {
            XCTAssertEqual($0 as? FeeSettingsError, .requiresPro)
        }
        XCTAssertThrowsError(try s.setFee(PlatformFee(commissionRate: d("0.10"), fixedFee: 0), for: .ebay, isPro: false)) {
            XCTAssertEqual($0 as? FeeSettingsError, .requiresPro)
        }
    }

    func test_proUser_canEditAnyFee() throws {
        var s = FeeSettings.defaults
        try s.setFee(PlatformFee(commissionRate: d("0.10"), fixedFee: 0), for: .ebay, isPro: true)
        XCTAssertEqual(s.fee(for: .ebay).commissionRate, d("0.10"))
    }

    func test_invalidValuesRejected_settingsUnchanged() {
        var s = FeeSettings.defaults
        let before = s
        XCTAssertThrowsError(try s.setFee(PlatformFee(commissionRate: d("1.5"), fixedFee: 0), for: .ebay, isPro: true)) {
            XCTAssertEqual($0 as? FeeSettingsError, .invalidRate)
        }
        XCTAssertThrowsError(try s.setFee(PlatformFee(commissionRate: d("-0.1"), fixedFee: 0), for: .ebay, isPro: true)) {
            XCTAssertEqual($0 as? FeeSettingsError, .invalidRate)
        }
        XCTAssertThrowsError(try s.setFee(PlatformFee(commissionRate: 0, fixedFee: -1), for: .ebay, isPro: true)) {
            XCTAssertEqual($0 as? FeeSettingsError, .invalidAmount)
        }
        XCTAssertThrowsError(try s.setThresholds(minROI: d("-0.1"), minProfit: 5)) {
            XCTAssertEqual($0 as? FeeSettingsError, .invalidRate)
        }
        XCTAssertEqual(s, before)
    }

    func test_resetFees() throws {
        var s = FeeSettings.defaults
        try s.setFee(PlatformFee(commissionRate: d("0.10"), fixedFee: 1), for: .ebay, isPro: true)
        s.resetFees()
        XCTAssertEqual(s.fee(for: .ebay), FeeDefaults.fee(for: .ebay))
    }

    func test_makeInput_carriesSettings() throws {
        var s = FeeSettings.defaults
        try s.setThresholds(minROI: d("0.4"), minProfit: 7)
        let i = s.makeInput(buy: 20, sell: 50, shipping: 3, quantity: 2, platform: .ebay)
        XCTAssertEqual(i.fee, FeeDefaults.fee(for: .ebay))
        XCTAssertEqual(i.purchaseTaxRate, d("0.13"))
        XCTAssertEqual(i.minROI, d("0.4"))
        XCTAssertEqual(i.minProfit, 7)
        XCTAssertEqual(i.quantity, 2)
        XCTAssertEqual(i.shipping, 3)
    }

    func test_storeRoundTrip_andCorruptFallsBackToDefaults() throws {
        let ud = UserDefaults(suiteName: UUID().uuidString)!
        let store = FeeSettingsStore(defaults: ud)
        XCTAssertEqual(store.load(), .defaults)
        var s = FeeSettings.defaults
        s.province = .qc
        s.gstRegistered = true
        try s.setFee(PlatformFee(commissionRate: d("0.12"), fixedFee: 2), for: .ebay, isPro: true)
        store.save(s)
        XCTAssertEqual(store.load(), s)
        ud.set(Data("garbage".utf8), forKey: FeeSettingsStore.key)
        XCTAssertEqual(store.load(), .defaults)
    }
}
