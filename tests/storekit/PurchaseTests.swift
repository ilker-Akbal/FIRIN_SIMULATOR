import StoreKit
import StoreKitTest
import UIKit
import XCTest

#if !targetEnvironment(simulator)
#error("The StoreKit QA target runs only on the simulator")
#endif

// The host has no ad SDK or Godot runtime. StoreKit itself is Apple's
// framework, including verification and transaction update delivery.
final class BannerView {}
final class InterstitialAd { var fullScreenContentDelegate: AnyObject? }
final class RewardedAd { var fullScreenContentDelegate: AnyObject? }

extension FirinNative {
    var presenter: UIViewController? { nil }
    var canRequest: Bool { false }
    @objc func hideBanner() {}
    @objc func layoutBanner() {}
    func consent(_ action: String) async { XCTFail("Unexpected consent request") }
    func discardDayAd() {}
    func preloadDayAd() { XCTFail("Unexpected interstitial preload") }
    func presentDayAd() { XCTFail("Unexpected interstitial") }
    func finishReward(_ failure: String?) { XCTFail("Unexpected ad result") }
    func loadReward(_ id: String, _ unit: String) { XCTFail("Unexpected ad request") }
}

private typealias Event = [String: Any]
@MainActor private var events = [Event]()

@MainActor
func firin_emit(_ generation: UInt64, _ bytes: UnsafePointer<CChar>) {
    guard generation == FirinNative.current?.generation,
          let message = try? JSONSerialization.jsonObject(with: Data(String(cString: bytes).utf8)) as? Event
    else { XCTFail("Invalid bridge event"); return }
    events.append(message)
}

final class PurchaseTests: XCTestCase {
    @MainActor
    private func start(_ generation: UInt64) -> FirinNative {
        FirinNative.current?.stop()
        events.removeAll()
        let bridge = FirinNative(generation)
        FirinNative.current = bridge
        bridge.handle("start", [:])
        return bridge
    }

    @MainActor
    private func event(_ type: String, matching: (Event) -> Bool = { _ in true }) async throws -> Event {
        let deadline = Date(timeIntervalSinceNow: 45)
        while Date() < deadline {
            if let i = events.firstIndex(where: { $0["type"] as? String == type && matching($0) }) {
                return events.remove(at: i)
            }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        // Avoid including tokens and transaction data in assertion logs.
        let statuses = events.compactMap { $0["status"] as? String }
        XCTFail("Missing local StoreKit event \(type), statuses \(statuses)")
        throw CancellationError()
    }

    @MainActor
    func testCancelledPurchase() async throws {
        guard #available(iOS 17.0, *) else { throw XCTSkip("Requires StoreKit error simulation") }
        let url = try XCTUnwrap(Bundle.main.url(forResource: "Local", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer {
            FirinNative.current?.stop()
            FirinNative.current = nil
            session.resetToDefaultState()
        }
        let bridge = start(4)
        bridge.handle("products", [:])
        _ = try await event("products")
        try await session.setSimulatedError(.generic(.userCancelled), forAPI: .purchase)
        bridge.handle("buy", ["product": "remove_banners"])
        let status = try await event("status") { $0["action"] as? String == "buy" }
        XCTAssertEqual(status["status"] as? String, "cancelled")
        _ = try await event("overlay") { $0["active"] as? Bool == false }
        XCTAssertFalse(events.contains { $0["type"] as? String == "purchase" })
        print("FirinStoreKit LOCAL simulated user cancellation dismissed without a purchase")
    }

    @MainActor
    func testLocalStoreKit() async throws {
        let config = try XCTUnwrap(Bundle.main.url(forResource: "Local", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: config)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defer { FirinNative.current?.stop(); FirinNative.current = nil }
        let orders = "neighborhood_orders", banners = "remove_banners"
        let both = [orders, banners].sorted()
        let bridge = start(1)
        _ = try await event("ad_qa") { $0["key"] as? String == "rights" && $0["value"] as? String == "none" }
        print("FirinStoreKit LOCAL clean device reports no observed banner entitlement")
        bridge.handle("products", [:])
        let catalog = try await event("products")
        let prices = try XCTUnwrap(catalog["prices"] as? [String: String])
        let packs = ["coins_150", "coins_500", "coins_1200"]
        XCTAssertEqual(prices.keys.sorted(), (both + packs).sorted())
        XCTAssertTrue(prices.values.allSatisfy { !$0.isEmpty })
        print("FirinStoreKit LOCAL two permanent and three consumable prices")

        var tokens = Set<String>()
        for key in both + packs + ["coins_150"] {
            bridge.handle("buy", ["product": key])
            let purchase = try await event("purchase") { $0["product"] as? String == key }
            _ = try await event("overlay") { $0["active"] as? Bool == false }
            let token = try XCTUnwrap(purchase["token"] as? String)
            XCTAssertTrue(tokens.insert(token).inserted)
            XCTAssertEqual(purchase["quantity"] as? Int, 1)
            let product = "com.firinsimulator.bakery." + key
            guard case .verified(let transaction)? = await Transaction.latest(for: product),
                  transaction.environment == .xcode, String(transaction.id) == token else {
                XCTFail("Missing verified Xcode transaction")
                return
            }
            XCTAssertEqual(transaction.productType, packs.contains(key) ? .consumable : .nonConsumable)
            bridge.handle("finish", ["token": token])
            // Await finish before checking out a second copy of a consumable.
            for _ in 0..<40 {
                var pending = false
                for await update in Transaction.unfinished {
                    if case .verified(let item) = update, item.id == transaction.id { pending = true }
                }
                if !pending { break }
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            print("FirinStoreKit LOCAL verified purchase \(key)")
        }
        let restarted = start(2)
        let connection = try await event("ready")
        XCTAssertEqual(connection["environment"] as? String, "apple_sandbox")
        let replay = try await event("rights")
        XCTAssertEqual(replay["products"] as? [String], both)
        _ = try await event("ad_qa") { $0["key"] as? String == "rights" && $0["value"] as? String == "owned" }
        print("FirinStoreKit LOCAL fresh bridge recovered both entitlements")

        restarted.handle("restore", [:])
        let result = try await event("status") { $0["action"] as? String == "restore" }
        XCTAssertEqual(result["status"] as? String, "success")
        let synced = try await event("rights")
        XCTAssertEqual(synced["products"] as? [String], both)
        print("FirinStoreKit LOCAL AppStore.sync recovered both entitlements")

        let order = try XCTUnwrap(session.allTransactions().first {
            $0.productIdentifier == "com.firinsimulator.bakery." + orders
        })
        try session.refundTransaction(identifier: order.identifier)
        _ = try await event("rights") { $0["revoked"] as? String == orders }
        _ = start(3)
        let remaining = try await event("rights")
        XCTAssertEqual(remaining["products"] as? [String], [banners])
        print("FirinStoreKit LOCAL refund delivered, only banner removal remains after restart")

        let removal = try XCTUnwrap(session.allTransactions().first {
            $0.productIdentifier == "com.firinsimulator.bakery." + banners
        })
        try session.refundTransaction(identifier: removal.identifier)
        _ = try await event("rights") { $0["revoked"] as? String == banners }
        _ = try await event("ad_qa") { $0["key"] as? String == "rights" && $0["value"] as? String == "revoked" }
        print("FirinStoreKit LOCAL verified banner revocation and internal diagnostic")
    }
}
