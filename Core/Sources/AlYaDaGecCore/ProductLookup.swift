import Foundation

/// What a barcode lookup found. Prices are a hint only and never enter the calculation.
public struct ProductInfo: Equatable, Sendable {
    public let title: String
    public let brand: String?
    public let imageURL: URL?
    public let lowestPrice: Decimal?
    public let highestPrice: Decimal?
    public let priceCurrency: String
}

public enum LookupResult: Equatable, Sendable {
    case found(ProductInfo)
    case notFound
    case dailyLimitReached
    case tooFast
    case unavailable
    /// No internet connection (set by the app's network client, never by `parse`).
    case offline
}

/// UPCitemdb free trial: 100 lookups a day per device, no key.
public enum ProductLookup {
    public static func lookupURL(barcode: String) -> URL? {
        let digits = barcode.trimmingCharacters(in: .whitespaces)
        guard !digits.isEmpty, digits.allSatisfy(\.isNumber) else { return nil }
        return URL(string: "https://api.upcitemdb.com/prod/trial/lookup?upc=\(digits)")
    }

    public static func parse(status: Int, data: Data) -> LookupResult {
        let body = try? JSONDecoder().decode(Response.self, from: data)
        switch status {
        case 200:
            guard let body else { return .unavailable }
            guard let item = body.items?.first, let title = item.title?.trimmed, !title.isEmpty else { return .notFound }
            return .found(ProductInfo(
                title: title,
                brand: item.brand?.trimmed.nilIfEmpty,
                imageURL: item.images?.lazy.compactMap { URL(string: $0) }.first { $0.scheme == "https" || $0.scheme == "http" },
                lowestPrice: positive(item.lowest_recorded_price),
                highestPrice: positive(item.highest_recorded_price),
                priceCurrency: item.currency?.trimmed.nilIfEmpty ?? "USD"))
        case 400, 404:
            return .notFound
        case 429:
            return body?.code == "TOO_FAST" ? .tooFast : .dailyLimitReached
        default:
            return .unavailable
        }
    }

    /// JSON numbers arrive as Double; go through their shortest text form so 24.99 stays exactly 24.99.
    private static func positive(_ value: Double?) -> Decimal? {
        guard let value, value > 0, value.isFinite else { return nil }
        return Decimal(string: String(value), locale: Locale(identifier: "en_US_POSIX"))
    }

    private struct Response: Decodable {
        let code: String?
        let items: [Item]?
    }

    private struct Item: Decodable {
        let title: String?
        let brand: String?
        let currency: String?
        let images: [String]?
        let lowest_recorded_price: Double?
        let highest_recorded_price: Double?
    }
}

/// Search pages the user can open inside the app to see a real resale price.
public enum PriceCheck: String, CaseIterable, Sendable {
    case amazonCA, ebaySold

    public var title: String {
        switch self {
        case .amazonCA: return "Check Amazon.ca"
        case .ebaySold: return "Check eBay sold"
        }
    }

    /// The platform to select when the user takes a price from this page.
    public var platform: Platform {
        switch self {
        case .amazonCA: return .amazonCA
        case .ebaySold: return .ebay
        }
    }

    /// Searches by barcode, or by product name when there is no barcode.
    public func url(for barcode: String, name: String = "") -> URL? {
        let code = barcode.trimmingCharacters(in: .whitespaces)
        let query = code.isEmpty ? name.trimmed : code
        guard !query.isEmpty else { return nil }
        var components: URLComponents
        switch self {
        case .amazonCA:
            components = URLComponents(string: "https://www.amazon.ca/s")!
            components.queryItems = [URLQueryItem(name: "k", value: query)]
        case .ebaySold:
            components = URLComponents(string: "https://www.ebay.ca/sch/i.html")!
            components.queryItems = [URLQueryItem(name: "_nkw", value: query),
                                     URLQueryItem(name: "LH_Sold", value: "1"),
                                     URLQueryItem(name: "LH_Complete", value: "1")]
        }
        return components.url
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
