import XCTest

/// Adds the widget from the Home Screen's own gallery, then taps it.
@MainActor
final class WidgetTests: XCTestCase {
    private static let patience: TimeInterval = 120

    private let app = XCUIApplication()
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() async throws {
        continueAfterFailure = false
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad, "The gallery is laid out differently on iPad")
        app.launchEnvironment["TEST_GROUND"] = UUID().uuidString
    }

    func testAddingAndTappingTheWidget() {
        app.launch()
        XCTAssertTrue(app.buttons["Bury a memory"].waitForExistence(timeout: Self.patience))
        XCUIDevice.shared.press(.home)
        settle()

        let icon = home.icons["Sediment"].firstMatch
        for _ in 0..<3 where !(icon.exists && icon.isHittable) {
            home.swipeLeft()
            settle()
        }
        capture("20 Home Screen")
        icon.press(forDuration: 1.5)
        tap(home.buttons["Edit Home Screen"])
        tap(home.buttons["Edit"])
        tap(home.buttons["Add Widget"])

        let search = home.searchFields.firstMatch
        tap(search)
        search.typeText("Sediment")
        settle()
        capture("21 Gallery search")
        tap(home.cells.containing(NSPredicate(format: "label CONTAINS 'Sediment'")).firstMatch)
        settle()
        capture("22 Gallery")
        tap(home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch)
        settle()
        XCUIDevice.shared.press(.home)
        settle()
        capture("23 Widget")

        let words = home.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Already here'")).firstMatch
        tap(words)
        XCTAssertTrue(app.buttons["Clear all the rock"].waitForExistence(timeout: Self.patience))
        capture("24 Opened from the widget")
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
