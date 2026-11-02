import XCTest

/// Walks through the app on a fresh simulator and saves App Store screenshots.
/// PNGs go to $SCREENSHOT_DIR (pass TEST_RUNNER_SCREENSHOT_DIR to xcodebuild); also attached to the result bundle.
final class ScreenshotTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }

    private func snap(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"], !dir.isEmpty {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    private func type(_ id: String, _ text: String) {
        let field = app.textFields[id]
        XCTAssertTrue(field.waitForExistence(timeout: 5), id)
        field.tap()
        field.typeText(text)
    }

    /// Any element whose accessibility label contains `text` (rows and the result card combine their labels).
    private func waitFor(_ text: String, timeout: TimeInterval = 5) -> Bool {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text))
            .firstMatch.waitForExistence(timeout: timeout)
    }

    private func dismissKeyboard() {
        if app.keyboards.firstMatch.exists {
            app.buttons["Done"].firstMatch.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3), "Done should hide the keyboard")
        }
    }

    private func openTab(_ name: String) {
        dismissKeyboard()
        app.tabBars.buttons[name].tap()
    }

    private func clear() {
        app.swipeUp()
        app.buttons["Clear"].tap()
        app.swipeDown()
    }

    func test_appStoreScreenshots() {
        // 1. A clear BUY.
        type("nameField", "LEGO Classic Brick Box")
        type("buyField", "34.99")
        type("sellField", "69.99")
        type("quantityField", "4")
        dismissKeyboard()
        app.swipeDown()
        XCTAssertTrue(waitFor("BUY"))
        snap("01-buy")

        dismissKeyboard()
        app.swipeUp()
        app.buttons["saveButton"].tap()
        clear()

        // 2. A PASS: looks cheap, but fees and tax eat the profit.
        type("nameField", "Stainless Water Bottle")
        type("buyField", "18.97")
        type("sellField", "29.99")
        dismissKeyboard()
        app.swipeDown()
        XCTAssertTrue(waitFor("PASS"))
        snap("02-pass")
        dismissKeyboard()
        app.swipeUp()
        app.buttons["saveButton"].tap()
        clear()

        type("nameField", "Wireless Earbuds")
        type("buyField", "39.99")
        type("sellField", "89.99")
        dismissKeyboard()
        dismissKeyboard()
        app.swipeUp()
        app.buttons["saveButton"].tap()

        // 3. Saved list.
        openTab("Saved")
        XCTAssertTrue(waitFor("Wireless Earbuds"))
        snap("03-saved")

        // 4. Settings.
        openTab("Settings")
        XCTAssertTrue(waitFor("Province"))
        snap("04-settings")

        // 5. Pro.
        openTab("Saved")
        app.buttons["Export CSV"].tap()
        XCTAssertTrue(waitFor("Buy or Pass Pro"))
        sleep(2)
        snap("05-pro")
    }
}
