import Foundation
import Observation
import AlYaDaGecCore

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

    func reset() {
        buyText = ""
        sellText = ""
        shippingText = ""
        quantityText = ""
        name = ""
        barcode = ""
    }
}
