import XCTest
@testable import AlYaDaGecCore

final class FeeDefaultsTests: XCTestCase {
    func test_ontarioIsHST13_fullyRecoverable() {
        XCTAssertEqual(FeeDefaults.tax(for: .on), ProvinceTax(total: Decimal(string: "0.13")!, nonRecoverable: 0))
    }

    func test_everyProvinceRateIsSane() {
        for p in Province.allCases {
            let t = FeeDefaults.tax(for: p)
            XCTAssertTrue(t.total >= Decimal(string: "0.05")! && t.total <= Decimal(string: "0.15")!, "\(p)")
            XCTAssertTrue(t.nonRecoverable >= 0 && t.nonRecoverable < t.total, "\(p)")
        }
    }

    func test_pstProvincesHaveNonRecoverablePart() {
        for p in [Province.bc, .mb, .sk] {
            XCTAssertGreaterThan(FeeDefaults.tax(for: p).nonRecoverable, 0, "\(p)")
        }
    }

    func test_amazonFixedFeeDefaultsToZero() {
        XCTAssertEqual(FeeDefaults.fee(for: .amazonCA).fixedFee, 0)
    }

    func test_kijijiIsFree() {
        XCTAssertEqual(FeeDefaults.fee(for: .kijiji), PlatformFee(commissionRate: 0, fixedFee: 0))
    }

    func test_thresholdDefaults() {
        XCTAssertEqual(FeeDefaults.minROI, Decimal(string: "0.30")!)
        XCTAssertEqual(FeeDefaults.minProfit, 5)
    }
}
