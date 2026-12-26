package com.firinsimulator.store;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import com.godot.game.BuildConfig;
import java.util.Collections;
import java.util.Set;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONException;
import org.json.JSONObject;

/** Godot plugin v2. SDK state and views are confined to the Android main looper. */
public final class FirinStore extends GodotPlugin {
    private static final SignalInfo EVENT = new SignalInfo("event", String.class);
    private final Handler main = new Handler(Looper.getMainLooper());
    private volatile boolean dead;
    private boolean foreground = true;
    private String overlay = "";
    private PlayStore play;
    private Ads ads;

    public FirinStore(Godot godot) {
        super(godot);
    }

    @Override public String getPluginName() { return "FirinStore"; }
    @Override public Set<SignalInfo> getPluginSignals() { return Collections.singleton(EVENT); }

    @UsedByGodot public void request(String json) {
        post(() -> {
            try {
                JSONObject command = new JSONObject(json);
                String type = command.getString("type");
                if ("start".equals(type)) {
                    send("ready", "environment", BuildConfig.DEBUG ? "play_test" : "play");
                    if (play == null) {
                        ads = new Ads(this, getActivity());
                        play = new PlayStore(this, getActivity());
                    }
                    log("start " + BuildConfig.VERSION_NAME);
                    play.sync(false);
                    return;
                }
                if (play == null) return;
                switch (type) {
                    case "resume": play.sync(false); break;
                    case "products": play.query(""); break;
                    case "buy": play.query(command.getString("product")); break;
                    case "restore": play.sync(true); break;
                    case "finish": play.finish(command.getString("token")); break;
                    case "placement": ads.placement(command.optBoolean("active")); break;
                    case "consent": ads.consent(); break;
                    case "privacy": ads.privacy(); break;
                    case "banner": ads.slot(command); break;
                    case "day_preload": ads.preloadDay(); break;
                    case "day_show": ads.showDay(); break;
                    case "day_discard": ads.discardDay(); break;
                    case "reward": ads.reward(command.getString("attempt"), command.optString("kind")); break;
                    default: log("unsupported command");
                }
            } catch (JSONException malformed) {
                log("malformed command");
            }
        });
    }

    void post(Runnable callback) {
        main.post(() -> {
            Activity host = getActivity();
            if (!dead && host != null && !host.isFinishing() && !host.isDestroyed()) callback.run();
        });
    }

    void send(String type, Object... pairs) {
        if (dead) return;
        try {
            JSONObject message = new JSONObject().put("type", type);
            for (int i = 0; i < pairs.length; i += 2) message.put((String)pairs[i], pairs[i+1]);
            // GodotPlugin.emitSignal dispatches through Godot.runOnRenderThread.
            emitSignal(EVENT, message.toString());
        } catch (JSONException e) {
            log("invalid event");
        }
    }

    void status(String action, String value) {
        log(action + " " + value);
        send("status", "action", action, "status", value);
    }

    static void log(String line) {
        if (BuildConfig.DEBUG) Log.i("FirinStore", line);
    }

    boolean visible() { return foreground && overlay.isEmpty() && !dead; }

    boolean begin(String name) {
        if (!visible()) return false;
        overlay = name;
        ads.visibility();
        send("overlay", "active", true);
        return true;
    }

    void end(String name) {
        if (!overlay.equals(name)) return;
        overlay = "";
        send("overlay", "active", false);
        ads.visibility();
    }

    void bannerEntitlement(boolean remove) { ads.setRemoved(remove); }

    @Override public void onMainPause() {
        foreground = false;
        if (ads != null) ads.visibility();
    }

    @Override public void onMainResume() {
        foreground = true;
        if (ads != null) ads.visibility();
    }

    @Override public void onGodotTerminating() { dead = true; }

    @Override public void onMainDestroy() {
        dead = true;
        main.removeCallbacksAndMessages(null);
        if (ads != null) ads.destroy();
        if (play != null) play.destroy();
    }
}
