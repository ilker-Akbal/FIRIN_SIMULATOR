package com.firinsimulator.store;

import android.app.Activity;
import android.graphics.Rect;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import com.godot.game.BuildConfig;
import com.google.android.gms.ads.*;
import com.google.android.gms.ads.rewarded.*;
import com.google.android.ump.*;
import org.json.JSONObject;

/** No ad initialization, network request or fullscreen presentation during the tutorial. */
final class Ads {
    private final FirinStore bridge;
    private final Activity host;
    private final FrameLayout root;
    private final View.OnLayoutChangeListener resize;
    private final ConsentInformation consent;
    private boolean updating, deferredForm, form, initialized, initializing, allowed, removed;
    private boolean eligible;
    private Rect reserved;
    private AdView banner;
    private String attempt;
    private boolean paid;

    Ads(FirinStore bridge, Activity host) {
        this.bridge = bridge;
        this.host = host;
        root = host.findViewById(android.R.id.content);
        resize = (v, l,t,r,b, oldL,oldT,oldR,oldB) -> {
            if ((r-l) != (oldR-oldL) || (b-t) != (oldB-oldT)) {
                removeBanner();
                bridge.post(this::visibility);
            }
        };
        root.addOnLayoutChangeListener(resize);
        consent = UserMessagingPlatform.getConsentInformation(host);
    }

    void placement(boolean active) {
        eligible = active;
        if (!active) reserved = null;
        visibility();
    }

    void consent() {
        if (updating || form || initializing) return;
        if (deferredForm) {
            maybeShowForm();
            return;
        }
        updating = true;
        FirinStore.log("UMP update");
        consent.requestConsentInfoUpdate(host, new ConsentRequestParameters.Builder().build(),
            () -> bridge.post(() -> {
                updating = false;
                if (consent.getConsentStatus() == ConsentInformation.ConsentStatus.REQUIRED) {
                    deferredForm = true;
                    maybeShowForm();
                } else {
                    applyConsent(false);
                }
            }),
            error -> bridge.post(() -> {
                updating = false;
                FirinStore.log("UMP update error " + error.getErrorCode());
                // UMP may retain valid consent from a previous launch.
                applyConsent(false);
            }));
    }

    private void maybeShowForm() {
        if (!deferredForm || !eligible || form || !bridge.visible()) return;
        deferredForm = false;
        form = true;
        bridge.begin("consent");
        UserMessagingPlatform.loadAndShowConsentFormIfRequired(host, error -> bridge.post(() -> {
            form = false;
            if (error != null) FirinStore.log("UMP form error " + error.getErrorCode());
            bridge.end("consent");
            applyConsent(false);
        }));
    }

    private boolean needsPrivacy() {
        return consent.getPrivacyOptionsRequirementStatus()
            == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED;
    }

    void privacy() {
        if (!eligible || form || !needsPrivacy() || !bridge.begin("privacy")) {
            bridge.status("privacy", "unavailable");
            return;
        }
        form = true;
        UserMessagingPlatform.showPrivacyOptionsForm(host, error -> bridge.post(() -> {
            form = false;
            allowed = false;
            bridge.end("privacy");
            applyConsent(true);
            bridge.status("privacy", error == null ? "success" : "error");
        }));
    }

    private void applyConsent(boolean privacyChange) {
        allowed = consent.canRequestAds();
        FirinStore.log("UMP canRequestAds=" + allowed + " privacy=" + needsPrivacy());
        if (allowed && !initialized && !initializing) {
            initializing = true;
            // GMA may preload during initialization. Never initialize before canRequestAds.
            new Thread(() -> {
                try {
                    MobileAds.initialize(host.getApplicationContext(), status -> bridge.post(() -> {
                        initializing = false;
                        initialized = true;
                        publishAvailability();
                    }));
                } catch (RuntimeException failed) {
                    bridge.post(() -> {
                        initializing = false;
                        allowed = false;
                        publishAvailability();
                    });
                }
            }, "FirinAdInit").start();
        } else if (!initializing) {
            publishAvailability();
        }
        if (!privacyChange && !allowed) bridge.status("consent", "unavailable");
    }

    private boolean canRequest() {
        return initialized && allowed && consent.canRequestAds();
    }

    private void publishAvailability() {
        bridge.send("ads", "allowed", canRequest(), "privacy", needsPrivacy());
        visibility();
    }

    void setRemoved(boolean value) {
        removed = value;
        if (removed) reserved = null;
        visibility();
    }

    void slot(JSONObject command) {
        Rect next = null;
        if (command.optBoolean("show") && !removed && eligible) {
            int x = command.optInt("x"), y = command.optInt("y");
            next = new Rect(x, y, x + command.optInt("width"), y + command.optInt("height"));
        }
        if (reserved == null ? next == null : reserved.equals(next)) return;
        removeBanner();
        reserved = next;
        visibility();
    }

    void visibility() {
        maybeShowForm();
        if (!bridge.visible() || !eligible || removed || reserved == null || !canRequest()) {
            removeBanner();
            return;
        }
        if (banner != null || root.getWidth() == 0 || root.getHeight() == 0) return;
        // GDScript already removed cutouts and the gap to the last actionable control.
        Rect area = new Rect(reserved);
        int[] offset = new int[2];
        root.getLocationOnScreen(offset);
        area.offset(-offset[0], -offset[1]);
        if (!area.intersect(0, 0, root.getWidth(), root.getHeight())) {
            bridge.send("banner_state", "status", "size");
            return;
        }
        AdSize size = fittingSize(area);
        if (size == null) {
            FirinStore.log("no adaptive size fits " + area.width() + "x" + area.height());
            bridge.send("banner_state", "status", "size");
            return;
        }
        int width = size.getWidthInPixels(host), height = size.getHeightInPixels(host);
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(width, height,
            Gravity.TOP | Gravity.LEFT);
        params.leftMargin = area.left + (area.width() - width) / 2;
        params.topMargin = area.bottom - height;
        AdView view = new AdView(host);
        banner = view;
        view.setVisibility(View.INVISIBLE);
        view.setAdUnitId(BuildConfig.FIRIN_BANNER);
        view.setAdSize(size);
        view.setAdListener(new AdListener() {
            @Override public void onAdLoaded() {
                if (banner != view || !bridge.visible() || !canRequest()) return;
                view.setVisibility(View.VISIBLE);
                bridge.send("banner_state", "status", "visible");
                FirinStore.log("adaptive banner loaded " + width + "x" + height);
            }
            @Override public void onAdFailedToLoad(LoadAdError error) {
                if (banner != view) return;
                FirinStore.log("banner error " + error.getCode());
                bridge.send("banner_state", "status", "failed", "code", error.getCode());
                removeBanner();
            }
        });
        root.addView(view, params);
        FirinStore.log("request anchored banner " + width + "x" + height);
        view.loadAd(new AdRequest.Builder().build());
    }

    @SuppressWarnings("deprecation")
    private AdSize fittingSize(Rect area) {
        int dp = (int)(area.width() / host.getResources().getDisplayMetrics().density);
        if (dp < 320) return null;
        AdSize large = AdSize.getLargeAnchoredAdaptiveBannerAdSize(host, dp);
        if (fits(large, area)) return large;
        // The large format can need 20% of the screen. A compact reserved slot
        // uses GMA's standard anchored format instead of covering the controls.
        for (int candidate = dp; candidate >= 320; candidate = Math.max(320, candidate - 32)) {
            AdSize size = AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(host, candidate);
            if (fits(size, area)) return size;
            if (candidate == 320) break;
        }
        return null;
    }

    private boolean fits(AdSize size, Rect area) {
        int w = size.getWidthInPixels(host), h = size.getHeightInPixels(host);
        return w > 0 && h > 0 && w <= area.width() && h <= area.height();
    }

    private void removeBanner() {
        if (banner == null) return;
        AdView old = banner;
        banner = null;
        old.setVisibility(View.GONE);
        old.setAdListener(null);
        if (old.getParent() instanceof ViewGroup) ((ViewGroup) old.getParent()).removeView(old);
        old.destroy();
        FirinStore.log("banner removed");
    }

    void reward(String id) {
        if (id.isEmpty() || attempt != null || !eligible || !canRequest() || !bridge.begin("reward")) {
            bridge.send("status", "action", "reward", "status", "unavailable", "attempt", id);
            return;
        }
        attempt = id;
        paid = false;
        FirinStore.log("rewarded load after explicit tap");
        RewardedAd.load(host, BuildConfig.FIRIN_REWARDED, new AdRequest.Builder().build(),
            new RewardedAdLoadCallback() {
                @Override public void onAdFailedToLoad(LoadAdError error) {
                    bridge.post(() -> {
                        FirinStore.log("rewarded load error " + error.getCode());
                        fail(id, error.getCode() == AdRequest.ERROR_CODE_NETWORK_ERROR
                            ? "offline" : "unavailable");
                    });
                }

                @Override public void onAdLoaded(RewardedAd ad) {
                    bridge.post(() -> show(id, ad));
                }
            });
    }

    private void show(String id, RewardedAd ad) {
        if (!id.equals(attempt)) return;
        if (!eligible || !host.hasWindowFocus() || !canRequest()) {
            fail(id, "cancelled");
            return;
        }
        ad.setFullScreenContentCallback(new FullScreenContentCallback() {
            @Override public void onAdFailedToShowFullScreenContent(AdError error) {
                bridge.post(() -> fail(id, "error"));
            }

            @Override public void onAdDismissedFullScreenContent() {
                bridge.post(() -> {
                    if (!id.equals(attempt)) return;
                    attempt = null;
                    bridge.send("closed", "attempt", id);
                    bridge.end("reward");
                    FirinStore.log("rewarded closed");
                });
            }
        });
        try {
            ad.show(host, reward -> bridge.post(() -> {
                if (!id.equals(attempt) || paid) return;
                paid = true;
                // Amount comes from the saved offer, never the ad unit's metadata.
                bridge.send("earned", "attempt", id);
                FirinStore.log("earned callback");
            }));
        } catch (RuntimeException failure) {
            fail(id, "error");
        }
    }

    private void fail(String id, String reason) {
        if (!id.equals(attempt)) return;
        attempt = null;
        bridge.send("status", "action", "reward", "status", reason, "attempt", id);
        bridge.end("reward");
    }

    void destroy() {
        root.removeOnLayoutChangeListener(resize);
        attempt = null;
        reserved = null;
        removeBanner();
    }
}
