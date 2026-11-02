import Foundation

/// Where the item will be sold.
public enum Platform: String, CaseIterable, Codable, Sendable {
    case amazonCA, ebay, facebookMarketplace, kijiji

    public var displayName: String {
        switch self {
        case .amazonCA: return "Amazon.ca"
        case .ebay: return "eBay"
        case .facebookMarketplace: return "Facebook Marketplace"
        case .kijiji: return "Kijiji"
        }
    }
}

/// Canadian province or territory where the item is bought.
public enum Province: String, CaseIterable, Codable, Sendable {
    case ab, bc, mb, nb, nl, ns, nt, nu, on, pe, qc, sk, yt

    public var displayName: String {
        switch self {
        case .ab: return "Alberta"
        case .bc: return "British Columbia"
        case .mb: return "Manitoba"
        case .nb: return "New Brunswick"
        case .nl: return "Newfoundland and Labrador"
        case .ns: return "Nova Scotia"
        case .nt: return "Northwest Territories"
        case .nu: return "Nunavut"
        case .on: return "Ontario"
        case .pe: return "Prince Edward Island"
        case .qc: return "Quebec"
        case .sk: return "Saskatchewan"
        case .yt: return "Yukon"
        }
    }
}

/// A platform's selling fee: a share of the sale price plus a fixed amount per item.
public struct PlatformFee: Equatable, Codable, Sendable {
    public var commissionRate: Decimal
    public var fixedFee: Decimal

    public init(commissionRate: Decimal, fixedFee: Decimal) {
        self.commissionRate = commissionRate
        self.fixedFee = fixedFee
    }
}

/// Sales tax paid when buying in a province.
/// `nonRecoverable` is the part a GST/HST registrant cannot claim back (e.g. BC/MB/SK PST).
public struct ProvinceTax: Equatable, Sendable {
    public let total: Decimal
    public let nonRecoverable: Decimal

    public init(total: Decimal, nonRecoverable: Decimal) {
        self.total = total
        self.nonRecoverable = nonRecoverable
    }
}
