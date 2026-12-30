import XCTest

/// Uses the app the way a person would, keeping a screenshot of every step.
@MainActor
final class JourneyTests: XCTestCase {
    /// GitHub's shared Macs sometimes run many times slower than usual. Waits end as soon as they succeed,
    /// so a long limit costs nothing on a good day.
    private static let patience: TimeInterval = 120

    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app.launchEnvironment["TEST_GROUND"] = UUID().uuidString
    }

    func testBuryWaitDigRestore() {
        app.launch()
        XCTAssertTrue(layer("Quartz").waitForExistence(timeout: Self.patience))
        capture("01 First launch")

        bury("Grandad taught me to whistle with a blade of grass", as: "Copper", capturing: "02 Writing")
        bury("We missed the last train and walked home in the snow", as: "Basalt")
        bury("The kitchen smelled of oranges all morning", as: "Ochre")
        capture("03 Four layers")

        app.buttons["Let 30 days pass"].tap()
        capture("04 A month later")

        layer("Ochre").tap()
        let clear = app.buttons["Clear all the rock"]
        XCTAssertTrue(clear.waitForExistence(timeout: Self.patience))
        capture("05 Covered in rock")

        // Starts and ends inside the slab, which doesn't fill the width of an iPad.
        for y in [0.42, 0.48] {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: y))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: y + 0.03)))
        }
        capture("06 Brushing")

        clear.tap()
        let restore = app.buttons["Restore from memory"]
        XCTAssertTrue(restore.waitForExistence(timeout: Self.patience))
        settle()
        capture("07 Uncovered")

        restore.tap()
        XCTAssertTrue(app.buttons["Set in plaster"].waitForExistence(timeout: Self.patience))
        type("The kitchen smelled like oranges all morning")
        capture("08 Restoring")

        app.buttons["Set in plaster"].tap()
        settle()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Restored 1 time'")).firstMatch.waitForExistence(timeout: Self.patience))
        capture("09 Restored")

        app.buttons["Done"].tap()
        XCTAssertTrue(layer("Ochre").waitForExistence(timeout: Self.patience))
    }

    func testRemovingALayer() {
        app.launch()
        XCTAssertTrue(layer("Quartz").waitForExistence(timeout: Self.patience))
        layer("Quartz").tap()
        app.buttons["Remove layer"].firstMatch.tap()
        settle()
        capture("15 Removing")
        app.buttons.matching(identifier: "Remove layer").allElementsBoundByIndex.last?.tap()
        settle()
        XCTAssertTrue(app.buttons["Bury a memory"].waitForExistence(timeout: Self.patience))
        XCTAssertTrue(layer("Quartz").waitForNonExistence(timeout: Self.patience))
        XCTAssertTrue(app.buttons["Bury a memory"].isHittable)
        capture("16 Bare ground")
    }

    func testLargestText() {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.buttons["Bury a memory"].waitForExistence(timeout: Self.patience))
        capture("10 Largest text, ground")

        app.buttons["Bury a memory"].tap()
        settle()
        capture("11 Largest text, writing")
        app.buttons["Cancel"].tap()
        settle()

        app.swipeUp()
        settle()
        capture("12 Largest text, layer")
        layer("Quartz").tap()
        XCTAssertTrue(app.buttons["Clear all the rock"].waitForExistence(timeout: Self.patience))
        capture("13 Largest text, rock")
        app.buttons["Clear all the rock"].tap()
        settle()
        capture("14 Largest text, uncovered")
    }

    // MARK: Helpers

    private func layer(_ mineral: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", ", \(mineral), ")).firstMatch
    }

    private func bury(_ text: String, as mineral: String, capturing name: String? = nil) {
        app.buttons["Bury a memory"].tap()
        XCTAssertTrue(app.buttons["Bury"].waitForExistence(timeout: Self.patience))
        type(text)
        if let name { capture(name) }

        let choice = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "\(mineral): ")).firstMatch
        for _ in 0..<4 where !(choice.exists && choice.isHittable) { app.swipeUp() }
        choice.tap()
        if let name { capture("\(name), choosing") }

        app.buttons["Bury"].tap()
        XCTAssertTrue(layer(mineral).waitForExistence(timeout: Self.patience))
        settle()
    }

    /// The field takes focus by itself, so this also checks that you can start writing straight away.
    private func type(_ text: String) {
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: Self.patience))
        settle()
        app.typeText(text)
        // Typing returns before the app has caught up, and buttons stay disabled until it has.
        let filled = app.descendants(matching: .any).matching(NSPredicate(format: "value == %@", text)).firstMatch
        XCTAssertTrue(filled.waitForExistence(timeout: Self.patience))
        // A fresh simulator introduces its keyboard at the first key press.
        let keyboardTip = app.buttons["Continue"]
        if keyboardTip.exists { keyboardTip.tap() }
        settle()
    }

    /// Lets animations finish.
    private func settle() {
        Thread.sleep(forTimeInterval: 1.2)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
