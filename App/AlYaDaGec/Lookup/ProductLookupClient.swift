import Foundation
import AlYaDaGecCore

/// Looks a barcode up on UPCitemdb straight from the device.
struct ProductLookupClient {
    var session: URLSession = .shared

    func lookup(barcode: String) async -> LookupResult {
        guard let url = ProductLookup.lookupURL(barcode: barcode) else { return .notFound }
        var request = URLRequest(url: url, timeoutInterval: 10)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            return ProductLookup.parse(status: status, data: data)
        } catch let error as URLError where Self.offlineCodes.contains(error.code) {
            return .offline
        } catch {
            return .unavailable
        }
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff, .timedOut,
        .cannotFindHost, .cannotConnectToHost,
    ]
}
