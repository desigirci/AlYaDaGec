import XCTest
@testable import AlYaDaGecCore

final class ProductLookupTests: XCTestCase {
    private let found = """
    {"code":"OK","total":1,"offset":0,"items":[{"ean":"0673419319331","title":"LEGO Classic Medium Creative Brick Box 10696",
     "upc":"673419319331","brand":"LEGO","currency":"","lowest_recorded_price":24.99,"highest_recorded_price":59.99,
     "images":["https://example.com/lego.jpg","https://example.com/lego2.jpg"],
     "offers":[{"merchant":"Walmart","price":34.97,"currency":""}]}]}
    """

    func test_parse_found_returnsProduct() throws {
        let result = ProductLookup.parse(status: 200, data: Data(found.utf8))
        guard case .found(let p) = result else { return XCTFail("expected .found, got \(result)") }
        XCTAssertEqual(p.title, "LEGO Classic Medium Creative Brick Box 10696")
        XCTAssertEqual(p.brand, "LEGO")
        XCTAssertEqual(p.imageURL, URL(string: "https://example.com/lego.jpg"))
        XCTAssertEqual(p.lowestPrice, Decimal(string: "24.99"))
        XCTAssertEqual(p.highestPrice, Decimal(string: "59.99"))
        XCTAssertEqual(p.priceCurrency, "USD")   // blank currency means USD on UPCitemdb
    }

    func test_parse_missingOptionalFields() {
        let json = #"{"code":"OK","total":1,"items":[{"title":"Mug","images":[],"lowest_recorded_price":0}]}"#
        guard case .found(let p) = ProductLookup.parse(status: 200, data: Data(json.utf8)) else { return XCTFail() }
        XCTAssertEqual(p.title, "Mug")
        XCTAssertNil(p.brand)
        XCTAssertNil(p.imageURL)
        XCTAssertNil(p.lowestPrice)    // 0 means "no price recorded"
        XCTAssertNil(p.highestPrice)
    }

    func test_parse_emptyItems_isNotFound() {
        let json = #"{"code":"OK","total":0,"offset":0,"items":[]}"#
        XCTAssertEqual(ProductLookup.parse(status: 200, data: Data(json.utf8)), .notFound)
    }

    func test_parse_errors() {
        XCTAssertEqual(ProductLookup.parse(status: 404, data: Data(#"{"code":"NOT_FOUND"}"#.utf8)), .notFound)
        XCTAssertEqual(ProductLookup.parse(status: 400, data: Data(#"{"code":"INVALID_UPC"}"#.utf8)), .notFound)
        XCTAssertEqual(ProductLookup.parse(status: 429, data: Data(#"{"code":"EXCEED_LIMIT"}"#.utf8)), .dailyLimitReached)
        XCTAssertEqual(ProductLookup.parse(status: 429, data: Data(#"{"code":"TOO_FAST"}"#.utf8)), .tooFast)
        XCTAssertEqual(ProductLookup.parse(status: 500, data: Data("oops".utf8)), .unavailable)
        XCTAssertEqual(ProductLookup.parse(status: 200, data: Data("not json".utf8)), .unavailable)
    }

    func test_lookupURL_encodesDigitsOnly() {
        XCTAssertEqual(ProductLookup.lookupURL(barcode: " 0673419319331 ")?.absoluteString,
                       "https://api.upcitemdb.com/prod/trial/lookup?upc=0673419319331")
        XCTAssertNil(ProductLookup.lookupURL(barcode: ""))
        XCTAssertNil(ProductLookup.lookupURL(barcode: "abc"))
    }

    func test_priceCheckLinks() {
        XCTAssertEqual(PriceCheck.amazonCA.url(for: "673419319331")?.absoluteString,
                       "https://www.amazon.ca/s?k=673419319331")
        XCTAssertEqual(PriceCheck.ebaySold.url(for: "673419319331")?.absoluteString,
                       "https://www.ebay.ca/sch/i.html?_nkw=673419319331&LH_Sold=1&LH_Complete=1")
        XCTAssertEqual(PriceCheck.amazonCA.platform, .amazonCA)
        XCTAssertEqual(PriceCheck.ebaySold.platform, .ebay)
    }

    func test_priceCheck_fallsBackToName_whenNoBarcode() {
        XCTAssertEqual(PriceCheck.amazonCA.url(for: "", name: "Lego Box")?.absoluteString,
                       "https://www.amazon.ca/s?k=Lego%20Box")
        XCTAssertNil(PriceCheck.amazonCA.url(for: "", name: "  "))
    }
}
