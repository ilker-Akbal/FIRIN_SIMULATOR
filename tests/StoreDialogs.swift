import XCTest

// Standalone UI test. Never supply credentials, accept a payment, or tap
// a fallback coordinate. Run only against a fresh, signed-out simulator.
final class StoreDialogs: XCTestCase {
    @MainActor
    func testCancel() {
        continueAfterFailure = false
        let game = XCUIApplication(bundleIdentifier: "com.firinsimulator.bakery")
        game.launch()
        // StoreKit may present its sheet in a separate system process.
        let hosts = ["com.apple.springboard", "com.apple.AuthKitUIService",
                     "com.apple.AppStoreUIService", "com.apple.StoreKitUIService"]
            .map { XCUIApplication(bundleIdentifier: $0) } + [game]
        let deadline = Date(timeIntervalSinceNow: 280)
        while Date() < deadline {
            for (index, host) in hosts.enumerated() where host.state != .notRunning {
                let cancel = host.buttons["Cancel"].firstMatch
                if cancel.exists && cancel.isHittable {
                    cancel.tap()
                    print("FirinUI tapped Cancel on host \(index)")
                    Thread.sleep(forTimeInterval: 65)
                    return
                }
            }
            Thread.sleep(forTimeInterval: 1)
        }
        XCTFail("No Cancel button on the signed-out simulator")
    }
}
