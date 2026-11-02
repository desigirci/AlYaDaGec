import XCTest
import SwiftData
import AlYaDaGecCore
@testable import AlYaDaGec

@MainActor
final class SaveActionTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }
    private var settings: SettingsModel!

    override func setUp() async throws {
        container = try ModelContainer(for: SavedItem.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        settings = SettingsModel(store: FeeSettingsStore(defaults: UserDefaults(suiteName: UUID().uuidString)!))
    }

    private func filledVM() -> CalculateViewModel {
        let vm = CalculateViewModel(settings: settings)
        vm.buyText = "20"
        vm.sellText = "50"
        vm.name = "Mug"
        return vm
    }

    private func count() throws -> Int { try context.fetchCount(FetchDescriptor<SavedItem>()) }

    private func fill(_ n: Int) throws {
        for _ in 0..<n { XCTAssertEqual(try SaveAction.save(from: filledVM(), isPro: true, context: context), .saved) }
    }

    func test_saveWithResult_insertsItem() throws {
        XCTAssertEqual(try SaveAction.save(from: filledVM(), isPro: false, context: context), .saved)
        XCTAssertEqual(try count(), 1)
    }

    func test_saveWithoutResult_nothingToSave() throws {
        let vm = CalculateViewModel(settings: settings)
        XCTAssertEqual(try SaveAction.save(from: vm, isPro: false, context: context), .nothingToSave)
        XCTAssertEqual(try count(), 0)
    }

    func test_freeUser_16thSaveNeedsPro() throws {
        try fill(15)
        XCTAssertEqual(try SaveAction.save(from: filledVM(), isPro: false, context: context), .needsPro)
        XCTAssertEqual(try count(), 15)
    }

    func test_proUser_unlimited() throws {
        try fill(15)
        XCTAssertEqual(try SaveAction.save(from: filledVM(), isPro: true, context: context), .saved)
        XCTAssertEqual(try count(), 16)
    }

    func test_savedItemUsesCurrentTaxRate() throws {
        settings.settings.province = .bc
        settings.settings.gstRegistered = true
        _ = try SaveAction.save(from: filledVM(), isPro: false, context: context)
        let item = try XCTUnwrap(try context.fetch(FetchDescriptor<SavedItem>()).first)
        XCTAssertEqual(item.taxRateUsed, settings.settings.purchaseTaxRate)
        XCTAssertEqual(item.taxRateUsed, Decimal(string: "0.07"))
        XCTAssertTrue(item.gstRegisteredUsed)
        XCTAssertEqual(item.name, "Mug")
    }

    func test_blankNameAndBarcodeStoredAsNil() throws {
        let vm = filledVM()
        vm.name = "  "
        _ = try SaveAction.save(from: vm, isPro: false, context: context)
        let item = try XCTUnwrap(try context.fetch(FetchDescriptor<SavedItem>()).first)
        XCTAssertNil(item.name)
        XCTAssertNil(item.barcode)
        XCTAssertEqual(item.displayName, "Untitled item")
    }
}
