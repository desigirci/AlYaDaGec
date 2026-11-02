import XCTest
@testable import AlYaDaGecCore

final class SaveLimitPolicyTests: XCTestCase {
    func test_canSave() {
        XCTAssertTrue(SaveLimitPolicy.canSave(existingCount: 0, isPro: false))
        XCTAssertTrue(SaveLimitPolicy.canSave(existingCount: 14, isPro: false))
        XCTAssertFalse(SaveLimitPolicy.canSave(existingCount: 15, isPro: false))
        XCTAssertFalse(SaveLimitPolicy.canSave(existingCount: 16, isPro: false))
        XCTAssertTrue(SaveLimitPolicy.canSave(existingCount: 500, isPro: true))
    }
}
