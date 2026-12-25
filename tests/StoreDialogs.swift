import XCTest

// Standalone UI test. Never supply credentials, accept a payment, or tap
// a fallback coordinate. Run only against a fresh, signed-out simulator.
final class StoreDialogs: XCTestCase {
    @MainActor
    func testCancel() {
        continueAfterFailure = false
        let game = XCUIApplication(bundleIdentifier: "com.firinsimulator.bakery")
        game.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for action in ["buy", "restore"] {
            let deadline = Date(timeIntervalSinceNow: 145)
            var dismissed = false
            while Date() < deadline && !dismissed {
                for host in [springboard, game] {
                    let cancel = host.buttons["Cancel"].firstMatch
                    if cancel.exists && cancel.isHittable {
                        Thread.sleep(forTimeInterval: 8)
                        cancel.tap()
                        print("FirinUI tapped Cancel for " + action)
                        dismissed = true
                        break
                    }
                }
                Thread.sleep(forTimeInterval: 1)
            }
            XCTAssertTrue(dismissed, "Cancel not found for " + action)
        }
        Thread.sleep(forTimeInterval: 65)
    }
}
