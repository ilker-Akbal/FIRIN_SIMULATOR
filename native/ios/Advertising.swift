import Foundation
import UIKit
import GoogleMobileAds
import UserMessagingPlatform

// This extension is compiled in the same Swift file as FirinNative.
// No SDK initialization or ad request is performed by the launch path.
extension FirinNative: BannerViewDelegate, FullScreenContentDelegate {
    private var presenter: UIViewController? {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }),
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController,
              root.presentedViewController == nil else { return nil }
        return root
    }

    private var canRequest: Bool {
        placement && adSDKReady && consentChecked && ConsentInformation.shared.canRequestAds
    }

    private func consentState() {
        switch ConsentInformation.shared.consentStatus {
        case .notRequired: adCheck("ump", "not_required")
        case .required: adCheck("ump", "required")
        case .obtained: adCheck("ump", "obtained")
        default: adCheck("ump", "unknown")
        }
        adCheck("can_request", ConsentInformation.shared.canRequestAds ? "yes" : "no")
    }

    private func consent(_ action: String) async {
        defer { checkingConsent = false }
        discardDayAd()
        consentChecked = false
        hideBanner()
        var issue = "consent"
        var updating = action == "consent"
        var formSucceeded = false
        do {
            if action == "consent" {
                trace("UMP update requested")
                // The player can leave while the network request is pending.
                try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
                updating = false
            }
            guard placement, let root = presenter, begin(action) else {
                status(action, "unavailable")
                return
            }
            do {
                defer { end(action) }
                if action == "privacy" {
                    try await ConsentForm.presentPrivacyOptionsForm(from: root)
                } else {
                    try await ConsentForm.loadAndPresentIfRequired(from: root)
                }
            }
            guard Self.current === self, placement else { status(action, "unavailable"); return }
            formSucceeded = true
            consentChecked = true
            consentState()
        } catch {
            let failure = error as NSError
            let info = ConsentInformation.shared
            // UMPRequestErrorCodeNetwork is 3 on the update request.
            let networkFailure = failure.domain == NSURLErrorDomain || (updating && failure.code == 3)
            if networkFailure { issue = "network" }
            // A failed update can leave a valid previous UMP decision.
            // A missing configuration can ALSO report canRequestAds=true.
            // Never turn a configuration error, an unknown choice or a
            // failed privacy-options change into permission.
            let previousDecision = info.consentStatus == .obtained || info.consentStatus == .notRequired
            consentChecked = updating && networkFailure && previousDecision && info.canRequestAds
            consentState()
            adCheck("ump", "error \(failure.code)")
            trace("UMP failed code \(failure.code)")
            if !consentChecked { status(action, "error") }
        }
        guard Self.current === self, placement else { status(action, "unavailable"); return }
        let permitted = consentChecked && ConsentInformation.shared.canRequestAds
        trace(permitted ? "UMP canRequestAds true" : "UMP cannot start ads")
        if !permitted {
            adCheck("sdk", "blocked")
        } else if !adSDKStarted {
            adSDKStarted = true
            adCheck("sdk", "starting")
            let sdk = MobileAds.shared
            sdk.requestConfiguration.setPublisherFirstPartyIDEnabled(false)
            sdk.requestConfiguration.coarseLocationCollectionEnabled = false
            sdk.requestConfiguration.publisherPrivacyPersonalizationState = .disabled
            sdk.disableMediationInitialization()
            _ = await sdk.start()
            adSDKReady = true
            trace("Google Mobile Ads started")
        }
        if permitted {
            if adSDKReady { adCheck("sdk", "ready") }
            else { issue = "sdk" }
        }
        send("ads", [
            "allowed": adSDKReady && consentChecked && ConsentInformation.shared.canRequestAds,
            "issue": issue,
            "privacy": ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        ])
        if action == "privacy" && formSucceeded { status(action, "success") }
    }

    private func request() -> Request {
        let request = Request()
        let extras = Extras()
        extras.additionalParameters = ["npa": "1"]
        request.register(extras)
        return request
    }

    @objc func hideBanner() {
        banner?.delegate = nil
        banner?.removeFromSuperview()
        banner = nil
    }

    @objc func layoutBanner() {
        guard let slot, !noBanners, canRequest, overlay == nil,
              let controller = presenter, let window = controller.view.window,
              let id = Bundle.main.object(forInfoDictionaryKey: "FirinBannerUnit") as? String else {
            hideBanner()
            return
        }
        let scale = window.screen.scale
        let points = slot.applying(CGAffineTransform(scaleX: 1 / scale, y: 1 / scale))
        let area = points.intersection(window.safeAreaLayoutGuide.layoutFrame)
        let width = floor(area.width)
        guard !area.isNull, width >= 320, area.height > 0 else {
            hideBanner()
            adCheck("banner", "size")
            send("banner_state", ["status": "size"])
            return
        }
        var size = largeAnchoredAdaptiveBanner(width: width)
        if size.size.height > area.height || size.size.width > width {
            // Use the standard 320x50 creative only if the compact slot can fit it.
            size = AdSizeBanner
        }
        trace("Banner available \(Int(width))x\(Int(area.height)), requested \(Int(size.size.width))x\(Int(size.size.height))")
        guard size.size.height > 0, size.size.height <= area.height, size.size.width > 0, size.size.width <= width else {
            hideBanner()
            adCheck("banner", "size")
            send("banner_state", ["status": "size"])
            return
        }
        let frame = CGRect(x: area.midX - size.size.width / 2, y: area.maxY - size.size.height,
                           width: size.size.width, height: size.size.height)
        if let banner, banner.superview === window, banner.frame.size == frame.size {
            banner.frame = frame
            return
        }
        hideBanner()
        let view = BannerView(adSize: size)
        view.adUnitID = id
        view.rootViewController = controller
        view.delegate = self
        view.frame = frame
        view.isHidden = true
        banner = view
        window.addSubview(view)
        adCheck("banner", "requested")
        view.load(request())
    }

    func bannerViewDidReceiveAd(_ view: BannerView) {
        guard view === banner, canRequest, slot != nil, !noBanners, overlay == nil else { return }
        adCheck("banner", "loaded")
        layoutBanner()
        if banner === view {
            view.isHidden = false
            adCheck("banner", "visible")
            trace("Banner received and visible")
            send("banner_state", ["status": "visible"])
        }
    }

    func bannerView(_ view: BannerView, didFailToReceiveAdWithError error: Error) {
        if view === banner {
            hideBanner()
            trace("Banner failed code \((error as NSError).code)")
            adCheck("banner", "failed \((error as NSError).code)")
            // Never forward user identifiers or the raw SDK error.
            send("banner_state", ["status": "failed", "code": (error as NSError).code])
        }
    }

    private func discardDayAd() {
        dayRequest = nil
        dayAd = nil
    }

    private func preloadDayAd() {
        guard canRequest, !noBanners, showingDayAd == nil, dayRequest == nil,
              let unit = Bundle.main.object(forInfoDictionaryKey: "FirinInterstitialUnit") as? String else { return }
        let requestID = UUID()
        dayRequest = requestID
        Task { [weak self] in
            guard let self else { return }
            let ad = try? await InterstitialAd.load(with: unit, request: request())
            guard dayRequest == requestID, Self.current === self else { return }
            dayRequest = nil
            guard !noBanners, consentChecked, ConsentInformation.shared.canRequestAds else { return }
            dayAd = ad
            dayAdLoadedAt = ProcessInfo.processInfo.systemUptime
        }
    }

    private func presentDayAd() {
        // This transition consumes the opportunity, including a miss. A late load never presents.
        let cached = dayAd
        discardDayAd()
        guard let ad = cached, !noBanners, canRequest, showingDayAd == nil,
              ProcessInfo.processInfo.systemUptime - dayAdLoadedAt < 3300,
              let root = presenter, begin("day_show") else { return }
        showingDayAd = ad
        ad.fullScreenContentDelegate = self
        ad.present(from: root)
    }

    private func finishDayAd() {
        showingDayAd?.fullScreenContentDelegate = nil
        showingDayAd = nil
        end("day_show")
    }

    private func loadReward(_ id: String, _ placementKey: String) {
        guard let unit = Bundle.main.object(forInfoDictionaryKey: placementKey) as? String else {
            adCheck("reward", "failed")
            finishReward("unavailable")
            return
        }
        // Timeout applies only before presentation. A late result cannot
        // present over gameplay or complete a different attempt.
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard let self, self.attempt == id, self.rewarded == nil else { return }
            self.adCheck("reward", "timeout")
            self.finishReward("unavailable")
        }
        Task { [weak self] in
            guard let self else { return }
            do {
                adCheck("reward", "requested")
                let ad = try await RewardedAd.load(with: unit, request: request())
                guard attempt == id else { return }
                adCheck("reward", "loaded")
                guard canRequest, let root = presenter else {
                    adCheck("reward", "failed")
                    finishReward("unavailable")
                    return
                }
                rewarded = ad
                ad.fullScreenContentDelegate = self
                ad.present(from: root) { [weak self, weak ad] in
                    guard let self, let ad, self.rewarded === ad,
                          self.attempt == id, !self.didEarn else { return }
                    self.didEarn = true
                    self.adCheck("reward", "earned")
                    self.send("earned", ["attempt": id])
                }
            } catch {
                if attempt == id {
                    adCheck("reward", "failed \((error as NSError).code)")
                    finishReward("unavailable")
                }
            }
        }
    }

    func adDidRecordImpression(_ ad: FullScreenPresentingAd) {
        if rewarded === ad { adCheck("reward", "visible") }
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        if showingDayAd === ad { finishDayAd(); return }
        if rewarded === ad {
            adCheck("reward", didEarn ? "closed" : "cancelled")
            finishReward(nil)
        }
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        if showingDayAd === ad { finishDayAd(); return }
        if rewarded === ad {
            adCheck("reward", "failed \((error as NSError).code)")
            finishReward("error")
        }
    }

    private func finishReward(_ failure: String?) {
        guard let id = attempt else { return }
        attempt = nil
        rewarded?.fullScreenContentDelegate = nil
        rewarded = nil
        if let failure, !didEarn { status("reward", failure, id) }
        else { send("closed", ["attempt": id]) }
        end("reward")
    }
}
