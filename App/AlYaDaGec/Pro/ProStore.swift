import Foundation
import Observation
import StoreKit

enum PurchaseOutcome: Equatable {
    case purchased, cancelled, pending, failed(String)
}

/// Loads the Pro subscriptions, buys and restores them, and knows whether the user is Pro.
@MainActor
@Observable
final class ProStore {
    nonisolated static let productIDs = ["pro.monthly", "pro.yearly"]

    private(set) var products: [Product] = []
    private(set) var isPro = false
    /// True after a load that returned no products (offline, or the App Store is unavailable).
    private(set) var loadFailed = false

    @ObservationIgnored private let ids: [String]
    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    init(listenForTransactions: Bool = true, productIDs: [String] = ProStore.productIDs) {
        self.ids = productIDs
        guard listenForTransactions else { return }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update { await transaction.finish() }
                await self?.refreshEntitlements()
            }
        }
    }

    deinit { updatesTask?.cancel() }

    func loadProducts() async {
        loadFailed = false
        do {
            let loaded = try await Product.products(for: ids)
            products = loaded.sorted { $0.price < $1.price }
        } catch {
            products = []
        }
        loadFailed = products.isEmpty
    }

    func purchase(_ product: Product) async -> PurchaseOutcome {
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    return .failed("The purchase couldn't be verified.")
                }
                await transaction.finish()
                await refreshEntitlements()
                return .purchased
            case .userCancelled:
                return .cancelled
            case .pending:
                return .pending
            @unknown default:
                return .failed("Unknown purchase result.")
            }
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        var active = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        isPro = active
    }
}
