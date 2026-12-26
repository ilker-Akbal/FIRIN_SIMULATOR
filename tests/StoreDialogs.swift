import XCTest
import UIKit
import Vision

// Standalone UI test. Never supply credentials, accept a payment, or tap
// a fallback coordinate. Run only against a fresh, signed-out simulator.
final class StoreDialogs: XCTestCase {
    // The account sheet used by AppStore.sync can be absent from the
    // XCTest element tree. Only tap a recognized Cancel label in the
    // signed-out landscape dialog. Never log the screenshot or OCR text.
    @MainActor
    private func cancelLabel(in game: XCUIApplication, image: URL) -> Bool {
        guard let screen = UIImage(contentsOfFile: image.path), let raw = screen.cgImage else { return false }
        let request = VNRecognizeTextRequest()
        request.usesCPUOnly = true
        request.recognitionLevel = .fast
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        let reader = VNImageRequestHandler(cgImage: raw,
            orientation: raw.width > raw.height ? .up : .right, options: [:])
        do { try reader.perform([request]) } catch {
            print("FirinUI text recognition unavailable")
            return false
        }
        guard let labels = request.results else { return false }
        func text(_ label: VNRecognizedTextObservation) -> String {
            label.topCandidates(1).first?.string.lowercased() ?? ""
        }
        guard labels.contains(where: { text($0).contains("apple account") }),
              let button = labels.first(where: { text($0) == "cancel" }) else {
            print("FirinUI account sheet not identified")
            return false
        }
        let x = button.boundingBox.midX
        let y = 1 - button.boundingBox.midY
        guard (0.32...0.48).contains(x), (0.22...0.60).contains(y),
              game.frame.width > game.frame.height else {
            print("FirinUI unexpected orientation")
            return false
        }
        game.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
        print("FirinUI tapped recognized Cancel")
        return true
    }

    @MainActor
    func testCancel() throws {
        continueAfterFailure = false
        let tmp = FileManager.default.temporaryDirectory
        try Data().write(to: tmp.appendingPathComponent("firin-dialog-driver"))
        let game = XCUIApplication(bundleIdentifier: "com.firinsimulator.bakery")
        game.launch()
        // StoreKit may present its sheet in a separate system process.
        let hosts = ["com.apple.springboard", "com.apple.AuthKitUIService",
                     "com.apple.AppStoreUIService", "com.apple.StoreKitUIService"]
            .map { XCUIApplication(bundleIdentifier: $0) } + [game]
        let deadline = Date(timeIntervalSinceNow: 620)
        let image = tmp.appendingPathComponent("sheet.png")
        while Date() < deadline {
            guard FileManager.default.fileExists(atPath: image.path) else {
                Thread.sleep(forTimeInterval: 1)
                continue
            }
            if cancelLabel(in: game, image: image) {
                try Data().write(to: tmp.appendingPathComponent("firin-cancel-tapped"))
                Thread.sleep(forTimeInterval: 65)
                return
            }
            try FileManager.default.removeItem(at: image)
            for (index, host) in hosts.enumerated() where host.state != .notRunning {
                let cancel = host.buttons["Cancel"].firstMatch
                if cancel.exists && cancel.isHittable {
                    cancel.tap()
                    print("FirinUI tapped Cancel on host \(index)")
                    try Data().write(to: tmp.appendingPathComponent("firin-cancel-tapped"))
                    Thread.sleep(forTimeInterval: 65)
                    return
                }
            }
            Thread.sleep(forTimeInterval: 4)
        }
        XCTFail("No Cancel button on the signed-out simulator")
    }
}
