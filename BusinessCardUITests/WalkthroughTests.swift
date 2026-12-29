import XCTest

/// Plays through the screen the way a person would, saving a screenshot at each stop.
@MainActor
final class WalkthroughTests: XCTestCase {
    func testWalkthrough() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()

        let hello = app.descendants(matching: .any)["card-hearts"]
        XCTAssertTrue(hello.waitForExistence(timeout: 10))
        pause(2.6)
        snap("1-hello")

        hello.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.25)).press(forDuration: 0.6)
        tapCard(in: app)
        pause(1)
        snap("2-turned")

        for (index, name) in ["skills", "clock", "contact"].enumerated() {
            throwCard(in: app)
            pause(1.1)
            snap("\(index + 3)-\(name)")
        }

        tapCard(in: app, at: CGVector(dx: 0.2, dy: 0.5))
        pause(1)
        snap("6-contact-turned")

        let handOver = app.buttons["hand-over"]
        handOver.tap()
        pause(1.5)
        snap("7-handed-over")

        tapCard(in: app)
        pause(1)
        snap("8-facing-them")

        handOver.tap()
        pause(1)
        app.buttons["Hello"].tap()
        pause(1.2)
        XCTAssertTrue(app.buttons["Hello"].isSelected)
        snap("9-back-to-hello")
    }

    private func tapCard(in app: XCUIApplication, at point: CGVector = CGVector(dx: 0.5, dy: 0.5)) {
        app.windows.firstMatch.coordinate(withNormalizedOffset: point).tap()
    }

    private func throwCard(in app: XCUIApplication) {
        let window = app.windows.firstMatch
        let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.4))
        let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.46))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
    }

    private func pause(_ seconds: TimeInterval) {
        _ = XCTWaiter.wait(for: [expectation(description: "pause")], timeout: seconds)
    }

    private func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
