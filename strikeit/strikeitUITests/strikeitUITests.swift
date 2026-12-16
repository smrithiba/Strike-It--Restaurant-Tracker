import XCTest

final class strikeitUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchShowsPlaceholderScreen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-inMemoryStore"]
        app.launch()
        XCTAssertTrue(app.staticTexts["placeholderTitle"].waitForExistence(timeout: 10))
    }

    /// place-lookup "No connection": the message shows over the debug screen, which is a sheet.
    @MainActor
    func testNoConnectionMessageShowsOverTheDebugScreen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-inMemoryStore", "-noConnection"]
        app.launch()
        app.buttons["Debug screen"].tap()
        app.textFields["New bowl name"].tap()
        // The return key puts the keyboard away.
        app.textFields["New bowl name"].typeText("supper\n")
        app.buttons["Add bowl"].tap()
        app.swipeUp()
        app.textFields["Place ID"].tap()
        app.textFields["Place ID"].typeText("a\n")
        app.buttons["Bowl, Choose"].tap()
        app.buttons["supper"].tap()
        app.buttons["Add restaurant"].tap()

        let message = app.alerts["Can't reach Apple Maps"]
        XCTAssertTrue(message.waitForExistence(timeout: 10))
        message.buttons["Retry"].tap()
        // Still offline, so it comes back.
        XCTAssertTrue(message.waitForExistence(timeout: 10))
        message.buttons["Not now"].tap()
        XCTAssertTrue(message.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.navigationBars["Debug"].exists)
    }
}
