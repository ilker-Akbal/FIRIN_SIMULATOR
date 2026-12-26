package com.firinsimulator.store;

import android.app.Activity;
import android.util.Base64;
import com.android.billingclient.api.*;
import com.godot.game.BuildConfig;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.security.spec.X509EncodedKeySpec;
import java.util.*;
import org.json.JSONArray;
import org.json.JSONObject;
import static com.android.billingclient.api.BillingClient.BillingResponseCode.*;
import static com.android.billingclient.api.BillingClient.ProductType.INAPP;

/** Permanent entitlements and consumable coins share validation, not fulfilment. */
final class PlayStore {
    private static final Map<String,String> IDS = new LinkedHashMap<>();
    static {
        IDS.put("coins_150", "coins_150");
        IDS.put("coins_500", "coins_500");
        IDS.put("coins_1200", "coins_1200");
        IDS.put("remove_banners", "remove_banners");
        IDS.put("neighborhood_orders", "neighborhood_orders");
    }

    private final FirinStore bridge;
    private final Activity activity;
    private final BillingClient client;
    private final PublicKey key = playKey();
    private final Map<String, String> pendingAck = new HashMap<>();
    private final Set<String> acknowledging = new HashSet<>();
    private final Set<String> owned = new HashSet<>();
    private final Set<String> waiting = new LinkedHashSet<>();
    private final Map<String, String> displayed = new HashMap<>();
    private boolean connecting, syncing, restoring, syncAgain;
    private String buying;
    private int purchaseEpoch;

    PlayStore(FirinStore bridge, Activity activity) {
        this.bridge = bridge;
        this.activity = activity;
        client = BillingClient.newBuilder(activity)
            .setListener((result, purchases) -> bridge.post(() -> updated(result, purchases)))
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .enableAutoServiceReconnection()
            .build();
        if (key == null) FirinStore.log("Play verification key not configured, offers disabled");
    }

    private static PublicKey playKey() {
        if (BuildConfig.FIRIN_PLAY_PUBLIC_KEY.isEmpty()) return null;
        try {
            byte[] der = Base64.decode(BuildConfig.FIRIN_PLAY_PUBLIC_KEY, Base64.DEFAULT);
            return KeyFactory.getInstance("RSA").generatePublic(new X509EncodedKeySpec(der));
        } catch (GeneralSecurityException | IllegalArgumentException e) {
            return null;
        }
    }

    private boolean verified(Purchase p) {
        if (key == null || p.getPurchaseState() != Purchase.PurchaseState.PURCHASED
                || p.isSuspended() || p.getPurchaseToken().isEmpty()
                || !activity.getPackageName().equals(p.getPackageName())) return false;
        try {
            // Verify Play's exact signed payload with the app's Play licensing PUBLIC key.
            // The debug signing certificate is unrelated to this key.
            String data = p.getOriginalJson();
            Signature check = Signature.getInstance("SHA1withRSA");
            check.initVerify(key);
            check.update(data.getBytes(StandardCharsets.UTF_8));
            if (!check.verify(Base64.decode(p.getSignature(), Base64.DEFAULT))) return false;
            return BuildConfig.DEBUG || new JSONObject(data).optInt("purchaseType", -1) != 0;
        } catch (GeneralSecurityException | IllegalArgumentException | org.json.JSONException e) {
            return false;
        }
    }

    private String state(int code) {
        if (key == null) return "unavailable";
        switch (code) {
            case USER_CANCELED: return "cancelled";
            case NETWORK_ERROR:
            case SERVICE_DISCONNECTED:
            case SERVICE_UNAVAILABLE: return "offline";
            case FEATURE_NOT_SUPPORTED:
            case BILLING_UNAVAILABLE:
            case ITEM_UNAVAILABLE: return "unavailable";
            default: return "error";
        }
    }

    private boolean connected(String action) {
        if (client.isReady()) return true;
        waiting.add(action);
        if (connecting) return false;
        connecting = true;
        client.startConnection(new BillingClientStateListener() {
            @Override public void onBillingSetupFinished(BillingResult result) {
                bridge.post(() -> connectedResult(result.getResponseCode()));
            }
            @Override public void onBillingServiceDisconnected() {
                bridge.post(() -> {
                    if (connecting) connectedResult(SERVICE_DISCONNECTED);
                    if (buying != null) endBuy("offline");
                });
            }
        });
        return false;
    }

    private void connectedResult(int code) {
        connecting = false;
        Set<String> commands = new LinkedHashSet<>(waiting);
        waiting.clear();
        FirinStore.log("Play Billing connection code " + code);
        if (code != OK || !client.isReady()) {
            if (commands.contains("products")) bridge.status("products", state(code));
            if (restoring) bridge.status("restore", state(code));
            restoring = false;
            return;
        }
        sync(restoring);
        if (commands.contains("products")) query("");
    }

    void sync(boolean restore) {
        restoring |= restore;
        if (syncing) {
            syncAgain = true;
            return;
        }
        if (!connected("rights")) return;
        syncing = true;
        int started = purchaseEpoch;
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(INAPP).build(),
            (result, items) -> bridge.post(() -> {
                syncing = false;
                // A buy callback can overtake a prior stale ownership snapshot.
                if (started != purchaseEpoch) {
                    syncAgain = false;
                    sync(restoring);
                    return;
                }
                int code = result.getResponseCode();
                String outcome = code == OK ? process(items, true) : state(code);
                if (restoring) bridge.status("restore", outcome);
                restoring = false;
                if (syncAgain) {
                    syncAgain = false;
                    sync(false);
                }
            }));
    }

    private void updated(BillingResult result, List<Purchase> list) {
        int code = result.getResponseCode();
        if (code == OK && list != null && !list.isEmpty()) {
            purchaseEpoch++;
            String outcome = process(list, false);
            if (buying != null) endBuy(outcome);
            else if ("pending".equals(outcome)) bridge.status("buy", outcome);
        } else {
            if (buying != null) endBuy(state(code));
            if (code == ITEM_ALREADY_OWNED) sync(false);
        }
    }

    private String process(List<Purchase> list, boolean full) {
        // Only a successful, trustworthy *complete* query can remove a prior entitlement.
        boolean trustworthy = key != null;
        boolean pending = false;
        Set<String> active = new LinkedHashSet<>();
        Map<String,String> replay = new HashMap<>();
        Map<String,Integer> quantities = new HashMap<>();
        for (Purchase purchase : list) {
            List<Purchase.Product> products = purchase.getProductsList();
            if (products.size() != 1) {
                trustworthy = false;
                continue;
            }
            String product = null;
            for (Map.Entry<String,String> id : IDS.entrySet()) {
                if (id.getValue().equals(products.get(0).getProductId())) product = id.getKey();
            }
            if (product == null) continue;
            int quantity = products.get(0).getQuantity();
            boolean coin = product.startsWith("coins_");
            if (quantity < 1 || quantity > 999 || (!coin && quantity != 1)) {
                trustworthy = false;
                continue;
            }
            if (purchase.getPurchaseState() == Purchase.PurchaseState.PENDING) {
                pending = true;
                continue;
            }
            if (purchase.isSuspended()) continue;
            if (!verified(purchase)) {
                trustworthy = false;
                continue;
            }
            if (!coin) active.add(product);
            if (coin || !purchase.isAcknowledged()) {
                replay.put(purchase.getPurchaseToken(), product);
                quantities.put(purchase.getPurchaseToken(), quantity);
            }
        }
        boolean complete = full && trustworthy;
        if (complete) {
            owned.clear();
            pendingAck.keySet().retainAll(replay.keySet());
        }
        owned.addAll(active);
        if (complete || owned.contains("remove_banners")) {
            bridge.bannerEntitlement(owned.contains("remove_banners"));
        }
        if (complete || !active.isEmpty()) {
            bridge.send("rights", "products", new JSONArray(active), "complete", complete);
        }
        // Acknowledge only after GDScript confirms that the durable save succeeded.
        for (Map.Entry<String,String> e : replay.entrySet()) {
            pendingAck.put(e.getKey(), e.getValue());
            if (!acknowledging.contains(e.getKey())) {
                bridge.send("purchase", "product", e.getValue(), "token", e.getKey(),
                    "quantity", quantities.get(e.getKey()));
            }
        }
        if (pending) return "pending";
        if (key == null) return "unavailable";
        return trustworthy && (full || !active.isEmpty() || !replay.isEmpty()) ? "success" : "error";
    }

    void finish(String token) {
        if (!pendingAck.containsKey(token) || !acknowledging.add(token)) return;
        if (pendingAck.get(token).startsWith("coins_")) {
            client.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(token).build(),
                (result, consumed) -> bridge.post(() -> {
                    acknowledging.remove(token);
                    if (result.getResponseCode() == OK && token.equals(consumed)) pendingAck.remove(token);
                    else FirinStore.log("Play consumption deferred to next sync");
                }));
            return;
        }
        client.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(token).build(),
            result -> bridge.post(() -> {
                acknowledging.remove(token);
                if (result.getResponseCode() == OK) pendingAck.remove(token);
                else FirinStore.log("Play acknowledgement deferred to next sync");
            }));
    }

    void query(String selection) {
        boolean buyingNow = !selection.isEmpty();
        if (buyingNow) {
            if (key == null || !IDS.containsKey(selection) || !displayed.containsKey(selection)
                    || owned.contains(selection) || buying != null || !bridge.visible()) {
                bridge.status("buy", "unavailable");
                return;
            }
            if (!client.isReady()) {
                sync(false);
                bridge.status("buy", "offline");
                return;
            }
            buying = selection;
        } else if (!connected("products")) return;

        List<QueryProductDetailsParams.Product> products = new ArrayList<>();
        for (String product : IDS.values()) {
            products.add(QueryProductDetailsParams.Product.newBuilder()
                .setProductId(product).setProductType(INAPP).build());
        }
        // Refresh again on tap. Never launch with an old offer or a silently changed price.
        client.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(products).build(),
            (result, details) -> bridge.post(() -> {
                if (buyingNow && !selection.equals(buying)) return;
                int code = result.getResponseCode();
                if (code != OK || key == null) {
                    String reason = code != OK ? state(code) : "unavailable";
                    if (buyingNow) endBuy(reason);
                    else bridge.status("products", reason);
                    return;
                }
                String previous = displayed.get(selection);
                displayed.clear();
                ProductDetails picked = null;
                for (ProductDetails detail : details.getProductDetailsList()) {
                    if (!INAPP.equals(detail.getProductType())) continue;
                    ProductDetails.OneTimePurchaseOfferDetails offer = detail.getOneTimePurchaseOfferDetails();
                    if (offer == null || offer.getRentalDetails() != null || offer.getPreorderDetails() != null) continue;
                    for (Map.Entry<String,String> id : IDS.entrySet()) {
                        if (!id.getValue().equals(detail.getProductId())) continue;
                        displayed.put(id.getKey(), offer.getFormattedPrice());
                        if (id.getKey().equals(selection)) picked = detail;
                    }
                }
                bridge.send("products", "prices", new JSONObject(displayed));
                if (!buyingNow) {
                    if (displayed.isEmpty()) bridge.status("products", "unavailable");
                    return;
                }
                if (picked == null || owned.contains(selection) || !Objects.equals(previous, displayed.get(selection))) {
                    endBuy("unavailable");
                    return;
                }
                launch(picked);
            }));
    }

    private void launch(ProductDetails product) {
        BillingFlowParams.ProductDetailsParams.Builder option = BillingFlowParams.ProductDetailsParams
            .newBuilder().setProductDetails(product);
        String token = product.getOneTimePurchaseOfferDetails().getOfferToken();
        if (token != null && !token.isEmpty()) option.setOfferToken(token);
        BillingFlowParams flow = BillingFlowParams.newBuilder()
            .setProductDetailsParamsList(Collections.singletonList(option.build())).build();
        if (!bridge.begin("buy")) {
            endBuy("unavailable");
            return;
        }
        try {
            int code = client.launchBillingFlow(activity, flow).getResponseCode();
            if (code != OK) {
                endBuy(state(code));
                if (code == ITEM_ALREADY_OWNED) sync(false);
            }
        } catch (RuntimeException launchFailure) {
            endBuy("error");
        }
    }

    private void endBuy(String outcome) {
        buying = null;
        bridge.status("buy", outcome);
        bridge.end("buy");
    }

    void destroy() {
        client.endConnection();
        waiting.clear();
        pendingAck.clear();
        acknowledging.clear();
    }
}
