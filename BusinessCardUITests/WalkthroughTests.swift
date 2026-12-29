import XCTest

/// Handles the card the way a person would, saving a screenshot at each stop.
@MainActor
final class WalkthroughTests: XCTestCase {
    func testWalkthrough() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()

        let card = app.descendants(matching: .any)["card"]
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        pause(6)
        snap("1-front")
        XCTAssertFalse(link("Email", in: app).exists)

        // Swinging the card about shouldn't turn it over.
        drag(in: app, from: CGVector(dx: 0.5, dy: 0.6), to: CGVector(dx: 0.72, dy: 0.5), speed: .slow)
        snap("2-swinging")
        pause(5)
        XCTAssertFalse(link("Email", in: app).exists)

        tap(CGVector(dx: 0.5, dy: 0.5), in: app)
        pause(3)
        snap("3-back")
        for action in ["Email", "Call", "Visit", "Share"] {
            XCTAssertTrue(link(action, in: app).exists, "\(action) is missing from the back")
        }

        // Dragging from a link moves the card. It shouldn't open anything.
        drag(in: app, from: CGVector(dx: 0.4, dy: 0.7), to: CGVector(dx: 0.3, dy: 0.66), speed: .slow)
        pause(4)
        XCTAssertEqual(app.state, .runningForeground)

        // A quick flick spins it back round.
        drag(in: app, from: CGVector(dx: 0.3, dy: 0.45), to: CGVector(dx: 0.9, dy: 0.45), speed: XCUIGestureVelocity(2600))
        snap("4-flicked")
        pause(5)
        snap("5-front-again")
        XCTAssertFalse(link("Email", in: app).exists)
    }

    private func link(_ action: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", action)).firstMatch
    }

    private func tap(_ point: CGVector, in app: XCUIApplication) {
        app.windows.firstMatch.coordinate(withNormalizedOffset: point).tap()
    }

    private func drag(in app: XCUIApplication, from: CGVector, to: CGVector, speed: XCUIGestureVelocity) {
        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: from)
            .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: to), withVelocity: speed, thenHoldForDuration: 0)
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
