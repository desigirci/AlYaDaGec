import XCTest
import SwiftData
import AlYaDaGecCore
@testable import AlYaDaGec

@MainActor
final class SavedItemTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(for: SavedItem.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    private func referenceResult(settings: FeeSettings = referenceSettings()) -> CalculationResult {
        ProfitCalculator.calculate(settings.makeInput(buy: 20, sell: 50, shipping: nil, quantity: 6, platform: .amazonCA))!
    }

    private static func referenceSettings() -> FeeSettings {
        var s = FeeSettings.defaults
        try! s.setFee(PlatformFee(commissionRate: Decimal(string: "0.15")!, fixedFee: 6), for: .amazonCA, isPro: true)
        try! s.setThresholds(minROI: Decimal(string: "0.30")!, minProfit: 10)
        return s
    }

    private func makeItem(name: String? = "Lego Set", barcode: String? = "0123456789012") -> SavedItem {
        let s = Self.referenceSettings()
        return SavedItem(name: name, barcode: barcode, platform: .amazonCA, buyPrice: 20, sellPrice: 50,
                         shipping: 0, result: referenceResult(settings: s),
                         taxRateUsed: s.purchaseTaxRate, gstRegisteredUsed: s.gstRegistered)
    }

    func test_insertAndFetch_roundTripsValues() throws {
        context.insert(makeItem())
        try context.save()
        let items = try context.fetch(FetchDescriptor<SavedItem>())
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].netProfit, Decimal(string: "13.90"))
        XCTAssertEqual(items[0].quantity, 6)
        XCTAssertEqual(items[0].decisionValue, .buy)
        XCTAssertEqual(items[0].platformValue, .amazonCA)
    }

    func test_storedValuesDoNotChangeWhenSettingsChange() throws {
        let item = makeItem()
        context.insert(item)
        try context.save()

        var changed = Self.referenceSettings()
        changed.province = .bc
        try changed.setThresholds(minROI: 5, minProfit: 100)
        let newResult = ProfitCalculator.calculate(
            changed.makeInput(buy: 20, sell: 50, shipping: nil, quantity: 6, platform: .amazonCA))!
        XCTAssertNotEqual(newResult.netProfit, item.netProfit)

        let fetched = try context.fetch(FetchDescriptor<SavedItem>())[0]
        XCTAssertEqual(fetched.netProfit, Decimal(string: "13.90"))
        XCTAssertEqual(fetched.decisionValue, .buy)
        XCTAssertEqual(fetched.taxRateUsed, Decimal(string: "0.13"))
    }

    func test_displayNameFallbacks() {
        XCTAssertEqual(makeItem(name: "Mug", barcode: "123").displayName, "Mug")
        XCTAssertEqual(makeItem(name: nil, barcode: "123").displayName, "123")
        XCTAssertEqual(makeItem(name: "", barcode: nil).displayName, "Untitled item")
        XCTAssertEqual(makeItem(name: nil, barcode: nil).displayName, "Untitled item")
    }

    func test_recordMapping() {
        let item = makeItem()
        let r = item.record
        XCTAssertEqual(r.createdAt, item.createdAt)
        XCTAssertEqual(r.name, "Lego Set")
        XCTAssertEqual(r.barcode, "0123456789012")
        XCTAssertEqual(r.platform, .amazonCA)
        XCTAssertEqual(r.buyPrice, 20)
        XCTAssertEqual(r.sellPrice, 50)
        XCTAssertEqual(r.shipping, 0)
        XCTAssertEqual(r.quantity, 6)
        XCTAssertEqual(r.netProfit, item.netProfit)
        XCTAssertEqual(r.roi, item.roi)
        XCTAssertEqual(r.margin, item.margin)
        XCTAssertEqual(r.decision, .buy)
    }
}
