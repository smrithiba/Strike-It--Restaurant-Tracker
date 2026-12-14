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
}
