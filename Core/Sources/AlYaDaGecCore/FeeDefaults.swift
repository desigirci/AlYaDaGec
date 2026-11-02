import Foundation

/// Built-in default rates. Users can override platform fees in Settings.
public enum FeeDefaults {
    public static let minROI: Decimal = d("0.30")
    public static let minProfit: Decimal = 5

    // Sales tax rates — verified 2026-11-01.
    // Sources: https://www.canada.ca/en/revenue-agency/services/tax/businesses/topics/gst-hst-businesses/charge-collect-which-rate/calculator.html
    //          https://www.taxtips.ca/salestaxes/sales-tax-rates-2026.htm
    // NS HST is 14% since 2025-04-01. QC QST is recoverable for registrants (ITR), so non-recoverable = 0.
    // BC PST 7%, MB RST 7%, SK PST 6% are not recoverable through GST/HST registration.
    public static func tax(for province: Province) -> ProvinceTax {
        switch province {
        case .ab, .nt, .nu, .yt: return ProvinceTax(total: d("0.05"), nonRecoverable: 0)
        case .on:                return ProvinceTax(total: d("0.13"), nonRecoverable: 0)
        case .ns:                return ProvinceTax(total: d("0.14"), nonRecoverable: 0)
        case .nb, .nl, .pe:      return ProvinceTax(total: d("0.15"), nonRecoverable: 0)
        case .qc:                return ProvinceTax(total: d("0.14975"), nonRecoverable: 0)
        case .bc, .mb:           return ProvinceTax(total: d("0.12"), nonRecoverable: d("0.07"))
        case .sk:                return ProvinceTax(total: d("0.11"), nonRecoverable: d("0.06"))
        }
    }

    // Platform fees — verified 2026-11-01.
    // Amazon.ca: 15% referral fee for most categories; fixed (FBA) fee varies per item, so default 0
    //   and the user enters their own. https://sellercentral.amazon.ca (referral fee schedule)
    // eBay.ca: 13.6% final value fee for most categories (no Store, since 2025-03-03) + C$0.40 per order over C$10.
    //   https://www.ebay.ca/sellercentre/resources/seller-updates/2025-january/final-value-fees
    // Facebook Marketplace: shipped checkout is US-only; Canadian sales are local pickup with no fee.
    // Kijiji: free to list and sell.
    public static func fee(for platform: Platform) -> PlatformFee {
        switch platform {
        case .amazonCA:            return PlatformFee(commissionRate: d("0.15"), fixedFee: 0)
        case .ebay:                return PlatformFee(commissionRate: d("0.136"), fixedFee: d("0.40"))
        case .facebookMarketplace: return PlatformFee(commissionRate: 0, fixedFee: 0)
        case .kijiji:              return PlatformFee(commissionRate: 0, fixedFee: 0)
        }
    }

    static func d(_ s: String) -> Decimal { Decimal(string: s, locale: Locale(identifier: "en_US_POSIX"))! }
}
