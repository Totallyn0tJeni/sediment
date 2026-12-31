import XCTest

/// Adds each widget from the Home Screen's own gallery, then taps it.
@MainActor
final class WidgetTests: XCTestCase {
    private static let patience: TimeInterval = 120

    private let app = XCUIApplication()
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchEnvironment["TEST_GROUND"] = UUID().uuidString
    }

    func testSmallWidgetOpensTheFoundLayer() {
        app.launch()
        XCTAssertTrue(app.buttons["Bury a memory"].waitForExistence(timeout: Self.patience))

        addWidget(swipes: 0, named: "20 Small")
        tap(onHomeScreen("Already here"))
        XCTAssertTrue(app.navigationBars["Already here"].waitForExistence(timeout: Self.patience))
        capture("20 Small, opened")
    }

    func testMediumWidgetSurfacesYourOwnMemory() {
        app.launch()
        tap(app.buttons["Bury a memory"])
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: Self.patience))
        settle()
        let text = "We danced in the kitchen until the lights went out"
        app.typeText(text)
        let filled = app.descendants(matching: .any).matching(NSPredicate(format: "value == %@", text)).firstMatch
        XCTAssertTrue(filled.waitForExistence(timeout: Self.patience))
        let keyboardTip = app.buttons["Continue"]
        if keyboardTip.exists { keyboardTip.tap() }
        settle()
        tap(app.buttons["Bury"])

        // Without the found layer, the only thing left to surface is the memory above.
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS ', Quartz, '")).firstMatch)
        tap(app.buttons["Remove layer"].firstMatch)
        settle()
        app.buttons.matching(identifier: "Remove layer").allElementsBoundByIndex.last?.tap()
        settle()
        tap(app.buttons["Let 30 days pass"])
        settle()

        addWidget(swipes: 1, named: "21 Medium")
        let buried = Date.now.addingTimeInterval(-30 * 86_400).formatted(date: .abbreviated, time: .omitted)
        tap(onHomeScreen(buried))
        XCTAssertTrue(app.navigationBars[buried].waitForExistence(timeout: Self.patience))
        capture("21 Medium, opened")
    }

    // MARK: Helpers

    /// Swipes through the sizes in the gallery `swipes` times before adding one.
    private func addWidget(swipes: Int, named name: String) {
        XCUIDevice.shared.press(.home)
        settle()
        let icon = home.icons["Sediment"].firstMatch
        for _ in 0..<3 where !(icon.exists && icon.isHittable) {
            home.swipeLeft()
            settle()
        }
        icon.press(forDuration: 1.5)
        tap(home.buttons["Edit Home Screen"])
        tap(home.buttons["Edit"])
        tap(home.buttons["Add Widget"])

        let search = home.searchFields.firstMatch
        tap(search)
        search.typeText("Sediment")
        settle()
        capture("\(name), search")
        tap(home.cells.containing(NSPredicate(format: "label CONTAINS 'Sediment'")).firstMatch)
        settle()
        for _ in 0..<swipes {
            home.swipeLeft()
            settle()
        }
        capture("\(name), gallery")
        tap(home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch)
        settle()
        XCUIDevice.shared.press(.home)
        settle()
        capture("\(name), Home Screen")
    }

    private func onHomeScreen(_ label: String) -> XCUIElement {
        home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", label)).firstMatch
    }

    private func tap(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: Self.patience))
        element.tap()
    }

    private func settle() {
        Thread.sleep(forTimeInterval: 2)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
