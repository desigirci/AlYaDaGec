import XCTest
import StoreKit
import StoreKitTest
@testable import AlYaDaGec

@MainActor
final class ProStoreTests: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Products")
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
    }

    override func tearDown() async throws {
        session.clearTransactions()
        session = nil
    }

    private func loadedStore() async throws -> ProStore {
        let store = ProStore(listenForTransactions: false)
        await store.loadProducts()
        XCTAssertEqual(store.products.count, 2)
        return store
    }

    private func product(_ id: String, in store: ProStore) throws -> Product {
        try XCTUnwrap(store.products.first { $0.id == id })
    }

    func test_loadProducts_returnsBoth() async throws {
        let store = try await loadedStore()
        XCTAssertEqual(Set(store.products.map(\.id)), Set(ProStore.productIDs))
        XCTAssertFalse(store.isPro)
    }

    func test_purchaseMonthly_setsIsPro() async throws {
        let store = try await loadedStore()
        let outcome = await store.purchase(try product("pro.monthly", in: store))
        XCTAssertEqual(outcome, .purchased)
        XCTAssertTrue(store.isPro)
    }

    func test_failedPurchase_staysFree() async throws {
        let store = try await loadedStore()
        session.failTransactionsEnabled = true
        let outcome = await store.purchase(try product("pro.yearly", in: store))
        if case .failed = outcome {} else { XCTFail("expected .failed, got \(outcome)") }
        XCTAssertFalse(store.isPro)
    }

    func test_restoreAfterClear_restoresPro() async throws {
        let first = try await loadedStore()
        _ = await first.purchase(try product("pro.yearly", in: first))
        XCTAssertTrue(first.isPro)

        let fresh = ProStore(listenForTransactions: false)
        XCTAssertFalse(fresh.isPro)
        await fresh.restore()
        XCTAssertTrue(fresh.isPro)
    }

    func test_noProducts_setsLoadFailed_andRetryClearsIt() async throws {
        let missing = ProStore(listenForTransactions: false, productIDs: ["does.not.exist"])
        await missing.loadProducts()
        XCTAssertTrue(missing.products.isEmpty)
        XCTAssertTrue(missing.loadFailed)

        let store = ProStore(listenForTransactions: false)
        await store.loadProducts()
        XCTAssertFalse(store.loadFailed)
    }
}
