import XCTest
@testable import AlYaDaGecCore

final class ProfitCalculatorTests: XCTestCase {
    private func d(_ s: String) -> Decimal { Decimal(string: s)! }

    private func input(buy: Decimal?, sell: Decimal?, tax: Decimal = 0, fee: Decimal = 0, fixed: Decimal = 0,
                       ship: Decimal? = nil, qty: Int = 1,
                       minROI: Decimal = Decimal(string: "0.30")!, minProfit: Decimal = 5) -> CalculationInput {
        CalculationInput(buyPrice: buy, sellPrice: sell, shipping: ship, quantity: qty,
                         purchaseTaxRate: tax, fee: PlatformFee(commissionRate: fee, fixedFee: fixed),
                         minROI: minROI, minProfit: minProfit)
    }

    func test_referenceExample_ontarioUnregistered() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(
            input(buy: 20, sell: 50, tax: d("0.13"), fee: d("0.15"), fixed: 6, qty: 6, minProfit: 10)))
        XCTAssertEqual(r.effectiveCost, d("22.60"))
        XCTAssertEqual(r.platformFee, d("13.50"))
        XCTAssertEqual(r.netProfit, d("13.90"))
        XCTAssertEqual(r.totalProfit, d("83.40"))
        XCTAssertEqual(r.decision, .buy)
        XCTAssertEqual(MoneyFormat.percent(r.roi), "61.50%")
        XCTAssertEqual(MoneyFormat.percent(r.margin), "27.80%")
    }

    func test_registeredHST_noTaxInCost() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 20, sell: 50, tax: 0, fee: d("0.15"), fixed: 6)))
        XCTAssertEqual(r.effectiveCost, 20)
        XCTAssertEqual(r.netProfit, d("16.50"))
        XCTAssertEqual(r.roi, d("0.825"))
    }

    func test_negativeProfit_isLossAndPass() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 40, sell: 50, tax: d("0.13"), fee: d("0.15"), fixed: 6)))
        XCTAssertEqual(r.netProfit, d("-8.70"))
        XCTAssertTrue(r.isLoss)
        XCTAssertEqual(r.decision, .pass)
    }

    func test_missingOrZeroPrices_returnNil() {
        XCTAssertNil(ProfitCalculator.calculate(input(buy: nil, sell: 50)))
        XCTAssertNil(ProfitCalculator.calculate(input(buy: 20, sell: nil)))
        XCTAssertNil(ProfitCalculator.calculate(input(buy: 0, sell: 50)))
        XCTAssertNil(ProfitCalculator.calculate(input(buy: 20, sell: 0)))
        XCTAssertNil(ProfitCalculator.calculate(input(buy: -1, sell: 50)))
    }

    func test_roiExactlyAtThreshold_isBuy() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 100, sell: 130)))
        XCTAssertEqual(r.roi, d("0.30"))
        XCTAssertEqual(r.decision, .buy)
    }

    func test_profitExactlyAtMin_isBuy() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 10, sell: 15)))
        XCTAssertEqual(r.netProfit, 5)
        XCTAssertEqual(r.decision, .buy)
    }

    func test_profitJustBelowMin_isPass() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 10, sell: d("14.99"))))
        XCTAssertEqual(r.decision, .pass)
    }

    func test_shippingNilIsZero_andCounted() throws {
        let a = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 10, sell: 30, ship: nil)))
        XCTAssertEqual(a.netProfit, 20)
        let b = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 10, sell: 30, ship: 4)))
        XCTAssertEqual(b.netProfit, 16)
    }

    func test_quantityBelowOneTreatedAsOne() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 10, sell: 30, qty: 0)))
        XCTAssertEqual(r.quantity, 1)
        XCTAssertEqual(r.totalProfit, r.netProfit)
    }

    func test_fullCommission_isLossNoCrash() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 10, sell: 50, fee: 1)))
        XCTAssertEqual(r.netProfit, -10)
        XCTAssertEqual(r.decision, .pass)
    }

    func test_hugeQuantity_noOverflow() throws {
        let r = try XCTUnwrap(ProfitCalculator.calculate(input(buy: 1, sell: 3, qty: 10000)))
        XCTAssertEqual(r.totalProfit, 20000)
    }
}
