import XCTest
@testable import AlYaDaGecCore

final class CSVExporterTests: XCTestCase {
    private func record(name: String?) -> SavedRecord {
        SavedRecord(createdAt: ISO8601DateFormatter().date(from: "2026-11-01T12:00:00Z")!,
                    name: name, barcode: "0123456789012", platform: .amazonCA,
                    buyPrice: 20, sellPrice: 50, shipping: 0, quantity: 6,
                    netProfit: Decimal(string: "13.90")!, roi: Decimal(string: "0.615044")!,
                    margin: Decimal(string: "0.278")!, decision: .buy)
    }

    func test_csvHeaderOnlyForEmpty() {
        XCTAssertEqual(CSVExporter.export([]),
                       "date,name,barcode,platform,buy_price,sell_price,shipping,quantity,net_profit,roi,margin,decision\r\n")
    }

    func test_csvRow() {
        let lines = CSVExporter.export([record(name: "Lego Set")]).components(separatedBy: "\r\n")
        XCTAssertEqual(lines[1], "2026-11-01T12:00:00Z,Lego Set,0123456789012,amazonCA,20.00,50.00,0.00,6,13.90,0.62,0.28,BUY")
    }

    func test_csvEscaping() {
        let csv = CSVExporter.export([record(name: "Mug, \"Big\""), record(name: nil)])
        let lines = csv.components(separatedBy: "\r\n")
        XCTAssertTrue(lines[1].hasPrefix("2026-11-01T12:00:00Z,\"Mug, \"\"Big\"\"\",0123456789012,"))
        XCTAssertTrue(lines[2].hasPrefix("2026-11-01T12:00:00Z,,0123456789012,"))
    }
}
