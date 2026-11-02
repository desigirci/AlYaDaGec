import XCTest
@testable import AlYaDaGecCore

final class NumberInputTests: XCTestCase {
    func test_decimalParser() {
        XCTAssertEqual(DecimalParser.parse("12.99"), Decimal(string: "12.99"))
        XCTAssertEqual(DecimalParser.parse("12,99"), Decimal(string: "12.99"))
        XCTAssertEqual(DecimalParser.parse("$12.99"), Decimal(string: "12.99"))
        XCTAssertEqual(DecimalParser.parse(" 12.99 "), Decimal(string: "12.99"))
        XCTAssertEqual(DecimalParser.parse("1,234.50"), Decimal(string: "1234.50"))
        XCTAssertNil(DecimalParser.parse(""))
        XCTAssertNil(DecimalParser.parse("abc"))
        XCTAssertNil(DecimalParser.parse("1.2.3"))
    }

    func test_quantityParser() {
        XCTAssertEqual(QuantityParser.parse("6"), 6)
        XCTAssertEqual(QuantityParser.parse(""), 1)
        XCTAssertEqual(QuantityParser.parse("0"), 1)
        XCTAssertEqual(QuantityParser.parse("-3"), 1)
        XCTAssertEqual(QuantityParser.parse("2.5"), 1)
        XCTAssertEqual(QuantityParser.parse("10000"), 10000)
    }

    func test_editedValue_onlyReturnsRealChanges() {
        let initial = Decimal(string: "13.6")!
        XCTAssertNil(DecimalParser.editedValue("", from: initial))        // cleared field: keep saved value
        XCTAssertNil(DecimalParser.editedValue("abc", from: initial))     // invalid: keep saved value
        XCTAssertNil(DecimalParser.editedValue("13.60", from: initial))   // unchanged: don't write an override
        XCTAssertEqual(DecimalParser.editedValue("12", from: initial), 12)
        XCTAssertEqual(DecimalParser.editedValue("0", from: initial), 0)
    }
}

