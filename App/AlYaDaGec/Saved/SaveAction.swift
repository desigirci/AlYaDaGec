import Foundation
import SwiftData
import AlYaDaGecCore

enum SaveOutcome: Equatable {
    case saved, needsPro, nothingToSave
}

enum SaveAction {
    /// Saves the current calculation, unless there's nothing to save or a free user hit the limit.
    @MainActor
    static func save(from vm: CalculateViewModel, isPro: Bool, context: ModelContext) throws -> SaveOutcome {
        guard let result = vm.result, let buy = vm.buyPrice, let sell = vm.sellPrice else { return .nothingToSave }
        let existing = try context.fetchCount(FetchDescriptor<SavedItem>())
        guard SaveLimitPolicy.canSave(existingCount: existing, isPro: isPro) else { return .needsPro }

        let settings = vm.settings.settings
        let item = SavedItem(name: cleaned(vm.name), barcode: cleaned(vm.barcode), platform: vm.platform,
                             buyPrice: buy, sellPrice: sell, shipping: vm.shipping ?? 0, result: result,
                             taxRateUsed: settings.purchaseTaxRate, gstRegisteredUsed: settings.gstRegistered)
        context.insert(item)
        try context.save()
        return .saved
    }

    private static func cleaned(_ text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
