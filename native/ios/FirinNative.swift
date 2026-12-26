import Foundation
import StoreKit
import UIKit
import GoogleMobileAds
import UserMessagingPlatform

// The C++ caller owns its UTF-8 buffer only for the duration of this call.
@_cdecl("firin_request")
public func firinRequest(_ generation: UInt64, _ bytes: UnsafePointer<CChar>) {
    let json = String(cString: bytes)
    DispatchQueue.main.async {
        guard let message = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              let action = message["type"] as? String else { return }
        if action == "start", FirinNative.current?.generation != generation {
            FirinNative.current?.stop()
            FirinNative.current = FirinNative(generation)
        }
        guard let service = FirinNative.current, service.generation == generation else { return }
        service.handle(action, message)
    }
}

@_cdecl("firin_stop")
public func firinStop(_ generation: UInt64) {
    DispatchQueue.main.async {
        guard FirinNative.current?.generation == generation else { return }
        FirinNative.current?.stop()
        FirinNative.current = nil
    }
}

@MainActor
final class FirinNative: NSObject {
    static var current: FirinNative?
    let generation: UInt64
    private let bundleID = "com.firinsimulator.bakery"
    private let products = [
        "coins_150": "com.firinsimulator.bakery.coins_150",
        "coins_500": "com.firinsimulator.bakery.coins_500",
        "coins_1200": "com.firinsimulator.bakery.coins_1200",
        "remove_banners": "com.firinsimulator.bakery.remove_banners",
        "neighborhood_orders": "com.firinsimulator.bakery.neighborhood_orders"
    ]
    private var storeProducts = [String: Product]()
    private var environment: String?
    private var unfinished = [String: Transaction]()
    private var updates: Task<Void, Never>?
    private var revision = 0
    private var overlay: String?
    private var placement = false
    private var noBanners = false
    private var consentChecked = false
    private var checkingConsent = false
    private var adSDKStarted = false
    private var adSDKReady = false
    private var slot: CGRect?
    private var banner: BannerView?
    private var rewarded: RewardedAd?
    private var dayAd: InterstitialAd?
    private var showingDayAd: InterstitialAd?
    private var dayAdLoadedAt: TimeInterval = 0
    private var dayRequest: UUID?
    private var attempt: String?
    private var didEarn = false
    private var observedBannerRight = "checking"

    // The simulator and the internal-only TestFlight export are the only
    // sources of this signal. No payload includes an account or transaction.
    func adCheck(_ key: String, _ value: String) {
#if !targetEnvironment(simulator)
        guard Bundle.main.object(forInfoDictionaryKey: "FirinInternalQA") as? Bool == true else { return }
#endif
        send("ad_qa", ["key": key, "value": value])
        trace("QA \(key) \(value)")
    }

    init(_ generation: UInt64) {
        self.generation = generation
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(hideBanner),
            name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(layoutBanner),
            name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    func stop() {
        updates?.cancel()
        NotificationCenter.default.removeObserver(self)
        placement = false
        discardDayAd()
        showingDayAd?.fullScreenContentDelegate = nil
        showingDayAd = nil
        hideBanner()
        rewarded?.fullScreenContentDelegate = nil
        rewarded = nil
        attempt = nil
    }

    func send(_ type: String, _ payload: [String: Any] = [:]) {
        guard Self.current === self else { return }
        var data = payload
        data["type"] = type
        guard let bytes = try? JSONSerialization.data(withJSONObject: data) else { return }
        String(decoding: bytes, as: UTF8.self).withCString { firin_emit(generation, $0) }
    }

    func status(_ action: String, _ status: String, _ token: String? = nil) {
        var data = ["action": action, "status": status]
        if let token { data["attempt"] = token }
        send("status", data)
    }

    func handle(_ action: String, _ data: [String: Any]) {
        switch action {
        case "start":
            guard updates == nil, Bundle.main.bundleIdentifier == bundleID else { return }
            trace("start from loaded scene, listening for updates")
            adCheck("rights", "checking")
            updates = Task { [weak self] in
                for await result in Transaction.updates {
                    guard let self, !Task.isCancelled else { return }
                    self.receive(result)
                }
            }
            Task { await reconcile() }
#if targetEnvironment(simulator)
            // Isolated diagnostic launch only. The result never grants rights.
            if #available(iOS 16.0, *), ProcessInfo.processInfo.environment["FIRIN_APP_TRANSACTION_PROBE"] == "1" {
                Task {
                    trace("probe: AppTransaction.shared begin")
                    _ = try? await AppTransaction.shared
                    trace("probe: AppTransaction.shared returned")
                }
            } else {
                Task {
                    for _ in 0..<45 {
                        try? await Task.sleep(nanoseconds: 2_000_000_000)
                        guard Self.current === self else { return }
                        if UIApplication.shared.applicationState == .active,
                           let root = presenter, root.viewIfLoaded?.window != nil {
                            trace("loaded scene visible with active key window")
                            return
                        }
                    }
                }
            }
#endif
        case "resume":
            trace("resume")
            if overlay != "restore" { Task { await reconcile() } }
            layoutBanner()
        case "products":
            Task { await prices() }
        case "buy":
            guard let key = data["product"] as? String, let product = storeProducts[key],
                  product.id == products[key], product.type == expectedType(key),
                  AppStore.canMakePayments, begin(action) else {
                status(action, "unavailable")
                return
            }
            Task { await buy(product) }
        case "restore":
            guard begin(action) else { status(action, "unavailable"); return }
            Task { await restore() }
        case "finish":
            // The game sends this token only after a successful durable entitlement save.
            guard let token = data["token"] as? String,
                  let transaction = unfinished.removeValue(forKey: token) else { return }
            Task { await transaction.finish() }
        case "placement":
            placement = data["active"] as? Bool == true
            if !placement { slot = nil; hideBanner() }
        case "consent", "privacy":
            guard placement, !checkingConsent else { status(action, "unavailable"); return }
            checkingConsent = true
            Task { await consent(action) }
        case "banner":
            slot = nil
            if placement, data["show"] as? Bool == true,
               let x = data["x"] as? Int, let y = data["y"] as? Int,
               let width = data["width"] as? Int, let height = data["height"] as? Int,
               width > 0, height > 0 {
                slot = CGRect(x: x, y: y, width: width, height: height)
            }
            layoutBanner()
        case "day_preload": preloadDayAd()
        case "day_discard": discardDayAd()
        case "day_show": presentDayAd()
        case "reward":
            guard let id = data["attempt"] as? String, !id.isEmpty, id != attempt else { return }
            guard placement, canRequest, attempt == nil, begin(action) else {
                status(action, "unavailable", id)
                return
            }
            attempt = id
            didEarn = false
            switch data["kind"] as? String {
            case "cashier", "assistant": loadReward(id, "FirinShiftUnit")
            case "speed": loadReward(id, "FirinSpeedUnit")
            case "daily": loadReward(id, "FirinRewardedUnit")
            default: finishReward("unavailable")
            }
        default: break
        }
    }

#if targetEnvironment(simulator)
    private var stages = ""
#endif
    private func trace(_ message: String) {
#if targetEnvironment(simulator)
        // Only constant stage names, never product receipts or account details.
        let line = "FirinStore \(message)\n"
        FileHandle.standardError.write(Data(line.utf8))
        stages += line
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("FirinStages.log")
        try? stages.write(to: output, atomically: true, encoding: .utf8)
#endif
    }

    private func begin(_ name: String) -> Bool {
        guard Self.current === self, overlay == nil else { return false }
        overlay = name
        hideBanner()
        send("overlay", ["active": true])
        return true
    }

    private func end(_ name: String) {
        guard overlay == name else { return }
        overlay = nil
        send("overlay", ["active": false])
        layoutBanner()
    }
}

// MARK: StoreKit 2

extension FirinNative {
    // An unavailable store must not guess a production or sandbox cache from
    // the build configuration. A verified transaction can also establish it.
    private func bind(_ value: String) -> Bool {
        guard Bundle.main.bundleIdentifier == bundleID else { return false }
        if let environment { return environment == value }
        environment = value
        send("ready", ["environment": value])
        return true
    }

    @available(iOS 16.0, *)
    private func domain(_ environment: AppStore.Environment) -> String? {
        if environment == .production { return "apple" }
        if environment == .sandbox || environment == .xcode { return "apple_sandbox" }
        return nil
    }

    private func expectedType(_ key: String) -> Product.ProductType {
        key.hasPrefix("coins_") ? .consumable : .nonConsumable
    }

    private func key(_ transaction: Transaction) -> String? {
        guard transaction.appBundleID == bundleID,
              let key = products.first(where: { $0.value == transaction.productID })?.key,
              transaction.productType == expectedType(key) else { return nil }
        if #available(iOS 16.0, *) {
            guard let value = domain(transaction.environment), bind(value) else { return nil }
        } else if let json = try? JSONSerialization.jsonObject(with: transaction.jsonRepresentation) as? [String: Any],
                  let name = json["environment"] as? String {
            switch name {
            case "Production": guard bind("apple") else { return nil }
            case "Sandbox", "Xcode": guard bind("apple_sandbox") else { return nil }
            default: return nil
            }
        } else { return nil }
        return key
    }

    private func deliver(_ transaction: Transaction, as key: String) {
        let token = String(transaction.id)
        if key == "remove_banners" {
            noBanners = true
            hideBanner()
            observedBannerRight = "owned"
            adCheck("rights", observedBannerRight)
        }
        unfinished[token] = transaction
        send("purchase", ["product": key, "token": token, "quantity": transaction.purchasedQuantity])
    }

    @discardableResult
    private func receive(_ result: VerificationResult<Transaction>, expected: String? = nil) -> Bool {
        guard case .verified(let transaction) = result,
              expected == nil || transaction.productID == expected, let key = key(transaction) else {
            status("buy", "error")
            return false
        }
        revision += 1
        if transaction.revocationDate != nil {
            unfinished.removeValue(forKey: String(transaction.id))
            if key == "remove_banners" {
                noBanners = false
                observedBannerRight = "revoked"
                adCheck("rights", observedBannerRight)
            }
            send("rights", ["products": [String](), "complete": false, "revoked": key])
            if overlay == "buy" { status("buy", "unavailable") }
            return false
        }
        deliver(transaction, as: key)
        return true
    }

    @discardableResult
    private func reconcile() async -> Bool {
        revision += 1
        let currentRevision = revision
        // A query can return only part of the local history. Merge verified
        // grants. Absence alone never revokes another saved product.
        trace("currentEntitlements begin")
        var verified = true
        var grants = Set<String>()
        for await result in Transaction.currentEntitlements {
            guard currentRevision == revision, Self.current === self else { return false }
            guard case .verified(let transaction) = result, let product = key(transaction) else {
                verified = false
                continue
            }
            if transaction.productType == .nonConsumable, transaction.revocationDate == nil { grants.insert(product) }
        }
        guard currentRevision == revision, Self.current === self else { return false }
        trace("currentEntitlements end, unfinished begin")
        if grants.contains("remove_banners") {
            observedBannerRight = "owned"
        } else if observedBannerRight != "revoked" {
            observedBannerRight = verified ? "none" : "unknown"
        }
        adCheck("rights", observedBannerRight)
        if !grants.isEmpty {
            if grants.contains("remove_banners") { noBanners = true; hideBanner() }
            send("rights", ["products": grants.sorted(), "complete": false])
        }
        for await result in Transaction.unfinished {
            guard currentRevision == revision, Self.current === self else { return false }
            if case .verified(let transaction) = result, transaction.revocationDate == nil,
               let product = key(transaction) {
                deliver(transaction, as: product)
            }
        }
        trace("unfinished end")
        return verified && currentRevision == revision && Self.current === self
    }

    private func prices() async {
        trace("Product.products begin")
        defer { trace("Product.products end") }
        do {
            let result = try await Product.products(for: Array(products.values))
            var prices = [String: String]()
            storeProducts.removeAll()
            for (key, id) in products {
                if let product = result.first(where: { $0.id == id && $0.type == expectedType(key) }) {
                    storeProducts[key] = product
                    prices[key] = product.displayPrice
                }
            }
            send("products", ["prices": prices])
            if prices.isEmpty { status("products", "unavailable") }
        } catch { status("products", "offline") }
    }

    private func buy(_ product: Product) async {
        defer { end("buy") }
        do {
            switch try await product.purchase() {
            case .success(let result): receive(result, expected: product.id)
            case .userCancelled: status("buy", "cancelled")
            case .pending: status("buy", "pending")
            @unknown default: status("buy", "error")
            }
        } catch StoreKitError.userCancelled { status("buy", "cancelled") }
        catch StoreKitError.networkError { status("buy", "offline") }
        catch { status("buy", "error") }
    }

    private func restore() async {
        defer { end("restore") }
        do {
            trace("user restore AppStore.sync")
            try await AppStore.sync()
            let reconciled = await reconcile()
            status("restore", reconciled ? "success" : "error")
        } catch StoreKitError.userCancelled { status("restore", "cancelled") }
        catch StoreKitError.networkError { status("restore", "offline") }
        catch { status("restore", "error") }
    }
}
