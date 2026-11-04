import XCTest
import AlYaDaGecCore
@testable import AlYaDaGec

/// Serves canned responses so tests never touch the network.
final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (Int, Data))?
    nonisolated(unsafe) static var requests: [URLRequest] = []

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.requests.append(request)
        do {
            guard let handler = Self.handler else { throw URLError(.notConnectedToInternet) }
            let (status, data) = try handler(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}

    static func session() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: config)
    }
}

@MainActor
final class ProductLookupClientTests: XCTestCase {
    override func setUp() {
        StubURLProtocol.handler = nil
        StubURLProtocol.requests = []
    }

    private let found = #"{"code":"OK","total":1,"items":[{"title":"Wireless Earbuds","brand":"Acme","images":[],"lowest_recorded_price":19.99}]}"#

    func test_lookup_found() async {
        StubURLProtocol.handler = { _ in (200, Data(self.found.utf8)) }
        let client = ProductLookupClient(session: StubURLProtocol.session())
        let result = await client.lookup(barcode: "012345678905")
        guard case .found(let p) = result else { return XCTFail("got \(result)") }
        XCTAssertEqual(p.title, "Wireless Earbuds")
        XCTAssertEqual(StubURLProtocol.requests.first?.url?.absoluteString,
                       "https://api.upcitemdb.com/prod/trial/lookup?upc=012345678905")
    }

    func test_lookup_offline_isOffline() async {
        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        let client = ProductLookupClient(session: StubURLProtocol.session())
        let result = await client.lookup(barcode: "012345678905")
        XCTAssertEqual(result, .offline)
    }

    func test_lookup_invalidBarcode_makesNoRequest() async {
        let client = ProductLookupClient(session: StubURLProtocol.session())
        let result = await client.lookup(barcode: "abc")
        XCTAssertEqual(result, .notFound)
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }

    func test_lookup_limit() async {
        StubURLProtocol.handler = { _ in (429, Data(#"{"code":"EXCEED_LIMIT"}"#.utf8)) }
        let client = ProductLookupClient(session: StubURLProtocol.session())
        let result = await client.lookup(barcode: "012345678905")
        XCTAssertEqual(result, .dailyLimitReached)
    }
}
