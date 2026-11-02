import XCTest
@testable import AlYaDaGecCore

final class MoneyFormatTests: XCTestCase {
    func test_rounding_halfUp() {
        XCTAssertEqual(MoneyFormat.rounded(Decimal(string: "1.005")!), Decimal(string: "1.01"))
        XCTAssertEqual(MoneyFormat.rounded(Decimal(string: "-8.705")!), Decimal(string: "-8.71"))
    }

    func test_formatting_enCA() {
        XCTAssertEqual(MoneyFormat.currency(Decimal(string: "13.9")!), "$13.90")
        XCTAssertEqual(MoneyFormat.currency(Decimal(string: "-8.7")!), "-$8.70")
        XCTAssertEqual(MoneyFormat.percent(Decimal(string: "0.615044")!), "61.50%")
    }
}
