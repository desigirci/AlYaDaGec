import XCTest
import AlYaDaGecCore
@testable import AlYaDaGec

@MainActor
final class LookupFlowTests: XCTestCase {
    private func makeVM(status: Int = 200, body: String) -> CalculateViewModel {
        StubURLProtocol.requests = []
        StubURLProtocol.handler = { _ in (status, Data(body.utf8)) }
        let settings = SettingsModel(store: FeeSettingsStore(defaults: UserDefaults(suiteName: UUID().uuidString)!))
        let vm = CalculateViewModel(settings: settings)
        vm.lookupClient = ProductLookupClient(session: StubURLProtocol.session())
        return vm
    }

    private let earbuds = #"{"code":"OK","items":[{"title":"Wireless Earbuds","brand":"Acme","images":["https://example.com/e.jpg"],"lowest_recorded_price":19.99,"highest_recorded_price":49.5}]}"#

    func test_lookUp_found_fillsEmptyName() async {
        let vm = makeVM(body: earbuds)
        vm.barcode = "012345678905"
        await vm.lookUp()
        XCTAssertEqual(vm.name, "Wireless Earbuds")
        guard case .done(.found(let p)) = vm.lookupState else { return XCTFail("got \(vm.lookupState)") }
        XCTAssertEqual(p.brand, "Acme")
        XCTAssertEqual(vm.lookupHint, "Seen online: $19.99–$49.50 USD")
    }

    func test_lookUp_keepsNameTheUserTyped() async {
        let vm = makeVM(body: earbuds)
        vm.barcode = "012345678905"
        vm.name = "My earbuds"
        await vm.lookUp()
        XCTAssertEqual(vm.name, "My earbuds")
    }

    func test_lookUp_messages() async {
        let notFound = makeVM(status: 404, body: #"{"code":"NOT_FOUND"}"#)
        notFound.barcode = "012345678905"
        await notFound.lookUp()
        XCTAssertEqual(notFound.lookupMessage, "Not in the product database. You can still check prices below.")

        let limit = makeVM(status: 429, body: #"{"code":"EXCEED_LIMIT"}"#)
        limit.barcode = "012345678905"
        await limit.lookUp()
        XCTAssertEqual(limit.lookupMessage, "Daily lookup limit reached. Try again tomorrow, or check prices below.")
    }

    func test_lookUp_withoutBarcode_doesNothing() async {
        let vm = makeVM(body: earbuds)
        await vm.lookUp()
        XCTAssertEqual(vm.lookupState, .idle)
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }

    func test_applyPrice_setsSellPriceAndPlatform() {
        let vm = makeVM(body: earbuds)
        vm.buyText = "20"
        vm.applyPrice(Decimal(string: "45.5")!, from: .ebaySold)
        XCTAssertEqual(vm.sellText, "45.50")
        XCTAssertEqual(vm.platform, .ebay)
        XCTAssertNotNil(vm.result)
        vm.applyPrice(50, from: .amazonCA)
        XCTAssertEqual(vm.platform, .amazonCA)
        XCTAssertEqual(vm.sellText, "50.00")
    }

    func test_priceCheckURL_usesBarcodeThenName() {
        let vm = makeVM(body: earbuds)
        XCTAssertNil(vm.priceCheckURL(.amazonCA))
        vm.name = "Lego Box"
        XCTAssertEqual(vm.priceCheckURL(.amazonCA)?.absoluteString, "https://www.amazon.ca/s?k=Lego%20Box")
        vm.barcode = "012345678905"
        XCTAssertEqual(vm.priceCheckURL(.amazonCA)?.absoluteString, "https://www.amazon.ca/s?k=012345678905")
    }

    func test_reset_clearsLookup() async {
        let vm = makeVM(body: earbuds)
        vm.barcode = "012345678905"
        await vm.lookUp()
        vm.reset()
        XCTAssertEqual(vm.lookupState, .idle)
    }
}
