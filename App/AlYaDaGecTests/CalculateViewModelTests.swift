import XCTest
import AlYaDaGecCore
@testable import AlYaDaGec

@MainActor
final class CalculateViewModelTests: XCTestCase {
    private func makeSettings() -> SettingsModel {
        let ud = UserDefaults(suiteName: UUID().uuidString)!
        let model = SettingsModel(store: FeeSettingsStore(defaults: ud))
        var s = model.settings
        try! s.setFee(PlatformFee(commissionRate: Decimal(string: "0.15")!, fixedFee: 6), for: .amazonCA, isPro: true)
        try! s.setThresholds(minROI: Decimal(string: "0.30")!, minProfit: 10)
        model.settings = s
        return model
    }

    func test_emptyFields_resultNil() {
        let vm = CalculateViewModel(settings: makeSettings())
        XCTAssertNil(vm.result)
    }

    func test_referenceExample_viaText() throws {
        let vm = CalculateViewModel(settings: makeSettings())
        vm.buyText = "20"
        vm.sellText = "50"
        vm.quantityText = "6"
        let r = try XCTUnwrap(vm.result)
        XCTAssertEqual(r.netProfit, Decimal(string: "13.90"))
        XCTAssertEqual(r.totalProfit, Decimal(string: "83.40"))
        XCTAssertEqual(r.decision, .buy)
    }

    func test_commaInput() throws {
        let vm = CalculateViewModel(settings: makeSettings())
        vm.buyText = "20,00"
        vm.sellText = "$50"
        let r = try XCTUnwrap(vm.result)
        XCTAssertEqual(r.netProfit, Decimal(string: "13.90"))
    }

    func test_platformChange_recalculates() throws {
        let vm = CalculateViewModel(settings: makeSettings())
        vm.buyText = "20"
        vm.sellText = "50"
        let amazon = try XCTUnwrap(vm.result).netProfit
        vm.platform = .kijiji
        let kijiji = try XCTUnwrap(vm.result)
        XCTAssertNotEqual(kijiji.netProfit, amazon)
        XCTAssertEqual(kijiji.platformFee, 0)
        XCTAssertEqual(kijiji.netProfit, Decimal(string: "27.40"))
    }

    func test_settingsChange_recalculates() throws {
        let settings = makeSettings()
        let vm = CalculateViewModel(settings: settings)
        vm.buyText = "20"
        vm.sellText = "50"
        XCTAssertEqual(try XCTUnwrap(vm.result).effectiveCost, Decimal(string: "22.60"))
        settings.settings.province = .ab
        XCTAssertEqual(try XCTUnwrap(vm.result).effectiveCost, Decimal(string: "21.00"))
    }

    func test_reset_clearsFields() {
        let vm = CalculateViewModel(settings: makeSettings())
        vm.buyText = "20"
        vm.sellText = "50"
        vm.shippingText = "3"
        vm.quantityText = "2"
        vm.name = "Mug"
        vm.barcode = "123"
        vm.reset()
        XCTAssertEqual([vm.buyText, vm.sellText, vm.shippingText, vm.quantityText, vm.name, vm.barcode],
                       ["", "", "", "", "", ""])
        XCTAssertNil(vm.result)
    }
}
