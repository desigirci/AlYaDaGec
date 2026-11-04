import Foundation
import Observation
import AlYaDaGecCore

enum LookupState: Equatable {
    case idle
    case loading
    case done(LookupResult)
}

/// State of the Calculate screen. `result` is recomputed from the current text and settings on every read.
@MainActor
@Observable
final class CalculateViewModel {
    let settings: SettingsModel

    var buyText = ""
    var sellText = ""
    var shippingText = ""
    var quantityText = ""
    var name = ""
    var barcode = ""
    var platform: Platform = .amazonCA
    private(set) var lookupState: LookupState = .idle

    @ObservationIgnored var lookupClient = ProductLookupClient()

    init(settings: SettingsModel) {
        self.settings = settings
    }

    var buyPrice: Decimal? { DecimalParser.parse(buyText) }
    var sellPrice: Decimal? { DecimalParser.parse(sellText) }
    var shipping: Decimal? { DecimalParser.parse(shippingText) }
    var quantity: Int { QuantityParser.parse(quantityText) }

    var result: CalculationResult? {
        ProfitCalculator.calculate(settings.settings.makeInput(
            buy: buyPrice, sell: sellPrice, shipping: shipping, quantity: quantity, platform: platform))
    }

    // MARK: Barcode lookup

    /// Looks up the current barcode and fills the name if the user hasn't typed one.
    func lookUp() async {
        let code = barcode.trimmingCharacters(in: .whitespaces)
        guard !code.isEmpty else { return }
        lookupState = .loading
        let outcome = await lookupClient.lookup(barcode: code)
        guard barcode.trimmingCharacters(in: .whitespaces) == code else { return }  // barcode changed meanwhile
        lookupState = .done(outcome)
        if case .found(let product) = outcome,
           name.trimmingCharacters(in: .whitespaces).isEmpty {
            name = product.title
        }
    }

    var foundProduct: ProductInfo? {
        if case .done(.found(let p)) = lookupState { return p }
        return nil
    }

    /// "Seen online: $19.99–$49.50 USD", or nil when the database has no prices.
    var lookupHint: String? {
        guard let p = foundProduct else { return nil }
        switch (p.lowestPrice, p.highestPrice) {
        case let (low?, high?) where low != high:
            return "Seen online: \(MoneyFormat.currency(low))–\(MoneyFormat.currency(high)) \(p.priceCurrency)"
        case let (low?, _):
            return "Seen online: \(MoneyFormat.currency(low)) \(p.priceCurrency)"
        case let (nil, high?):
            return "Seen online: \(MoneyFormat.currency(high)) \(p.priceCurrency)"
        case (nil, nil):
            return nil
        }
    }

    /// What to tell the user when the lookup didn't find a product.
    var lookupMessage: String? {
        guard case .done(let outcome) = lookupState else { return nil }
        switch outcome {
        case .found: return nil
        case .notFound: return "Not in the product database. You can still check prices below."
        case .dailyLimitReached: return "Daily lookup limit reached. Try again tomorrow, or check prices below."
        case .tooFast: return "Too many lookups at once. Wait a moment and try again."
        case .unavailable: return "The product database isn't responding. You can still check prices below."
        case .offline: return "No internet connection. You can still type prices."
        }
    }

    // MARK: Price check

    func priceCheckURL(_ check: PriceCheck) -> URL? {
        check.url(for: barcode, name: name)
    }

    /// Takes the price the user saw on a marketplace page and selects that marketplace.
    func applyPrice(_ price: Decimal, from check: PriceCheck) {
        sellText = MoneyFormat.currency(price).replacingOccurrences(of: "$", with: "").replacingOccurrences(of: ",", with: "")
        platform = check.platform
    }

    func reset() {
        buyText = ""
        sellText = ""
        shippingText = ""
        quantityText = ""
        name = ""
        barcode = ""
        lookupState = .idle
    }
}
