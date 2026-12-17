package com.flowpomodoro.app;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.webkit.JavascriptInterface;
import androidx.activity.result.ActivityResultLauncher;
import androidx.health.connect.client.HealthConnectClient;
import androidx.health.connect.client.PermissionController;
import androidx.health.connect.client.records.metadata.Metadata;
import androidx.health.connect.client.permission.HealthPermission;
import androidx.health.connect.client.records.MindfulnessSessionRecord;
import com.getcapacitor.BridgeActivity;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import java.util.concurrent.Executors;
import kotlin.coroutines.Continuation;
import kotlin.coroutines.CoroutineContext;
import kotlin.coroutines.EmptyCoroutineContext;
import kotlin.jvm.JvmClassMappingKt;
import org.json.JSONObject;

public class MainActivity extends BridgeActivity {
    // Set when the widget's button opened the app; the page takes it once it has loaded.
    static volatile String pendingWidgetAction = null;
    private ActivityResultLauncher<Set<String>> healthPermissionLauncher;

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        takeWidgetAction(getIntent());
        // Health Connect's "privacy policy" links land on the bundled policy page
        String action = getIntent() != null ? getIntent().getAction() : null;
        if ("androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE".equals(action) || "android.intent.action.VIEW_PERMISSION_USAGE".equals(action)) {
            if (this.bridge != null && this.bridge.getWebView() != null) this.bridge.getWebView().loadUrl("https://localhost/privacy.html");
        }
        // Phones stay upright; tablets (600dp and wider) keep rotating
        if (getResources().getConfiguration().smallestScreenWidthDp < 600) {
            setRequestedOrientation(android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT);
        }

        healthPermissionLauncher = registerForActivityResult(
            PermissionController.createRequestPermissionResultContract(),
            granted -> toastJs(granted.contains(mindfulPermission())
                ? "Health Connect autorisé : chaque séance terminée compte en pleine conscience."
                : "Accès refusé. Ouvre Health Connect, Autorisations des applis, Finley Pomodoro.")
        );

        if (this.bridge != null && this.bridge.getWebView() != null) {
            this.bridge.getWebView().addJavascriptInterface(new WidgetBridge(this), "FlowAndroidWidget");
            this.bridge.getWebView().addJavascriptInterface(new HealthConnectBridge(this), "FlowAndroidHealth");
        }
    }

    private static String mindfulPermission() {
        return HealthPermission.getWritePermission(JvmClassMappingKt.getKotlinClass(MindfulnessSessionRecord.class));
    }

    // Shows a message in the page (fp-native-status toast)
    void toastJs(String msg) {
        if (this.bridge == null || this.bridge.getWebView() == null) return;
        String js = "window.dispatchEvent(new CustomEvent('fp-native-status',{detail:{type:'health',message:"
            + org.json.JSONObject.quote(msg) + "}}))";
        this.bridge.getWebView().post(() -> this.bridge.getWebView().evaluateJavascript(js, null));
    }

    private void launchHealthPermissionRequest() {
        try {
            int status = HealthConnectClient.getSdkStatus(this);
            if (status != HealthConnectClient.SDK_AVAILABLE) {
                toastJs(status == HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED
                    ? "Mets à jour Health Connect depuis le Play Store, puis réessaie."
                    : "Health Connect n'est pas disponible sur ce téléphone.");
                return;
            }
            if (healthPermissionLauncher != null) {
                runOnUiThread(() -> healthPermissionLauncher.launch(Collections.singleton(mindfulPermission())));
            }
        } catch (Exception e) {
            toastJs("Health Connect : " + e.getMessage());
        }
    }

    private static class HealthConnectBridge {
        private final MainActivity activity;

        HealthConnectBridge(MainActivity activity) {
            this.activity = activity;
        }

        @JavascriptInterface
        public boolean isAvailable() {
            try {
                return HealthConnectClient.getSdkStatus(activity) == HealthConnectClient.SDK_AVAILABLE;
            } catch (Exception e) {
                return false;
            }
        }

        @JavascriptInterface
        public void requestHealthPermissions() {
            activity.launchHealthPermissionRequest();
        }

        @JavascriptInterface
        public void logMindfulMinutes(int minutes, String startIso, String endIso) {
            if (minutes <= 0) return;
            Executors.newSingleThreadExecutor().execute(() -> {
                try {
                    if (HealthConnectClient.getSdkStatus(activity) != HealthConnectClient.SDK_AVAILABLE) {
                        return;
                    }
                    HealthConnectClient client = HealthConnectClient.getOrCreate(activity);
                    Instant start = Instant.parse(startIso);
                    Instant end = Instant.parse(endIso);
                    ZoneOffset offset = ZoneOffset.systemDefault().getRules().getOffset(start);

                    MindfulnessSessionRecord record = new MindfulnessSessionRecord(
                        start,
                        offset,
                        end,
                        offset,
                        MindfulnessSessionRecord.MINDFULNESS_SESSION_TYPE_MEDITATION,
                        "Finley Pomodoro, pleine conscience",
                        "Session de concentration et respiration Finley Pomodoro",
                        new Metadata()
                    );

                    List<MindfulnessSessionRecord> records = Collections.singletonList(record);
                    client.insertRecords(records, new Continuation<Object>() {
                        @Override
                        public CoroutineContext getContext() {
                            return EmptyCoroutineContext.INSTANCE;
                        }
                        @Override
                        public void resumeWith(Object result) {
                            // kotlin.Result.Failure: usually the permission was not granted
                            if (result != null && result.getClass().getName().equals("kotlin.Result$Failure")) {
                                activity.toastJs("Health Connect n'a pas enregistré la séance : autorise l'accès dans Profil.");
                            }
                        }
                    });
                } catch (Exception ignored) {}
            });
        }
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        // app already open: hand the tap to the page right away
        if (takeWidgetAction(intent) && this.bridge != null) {
            this.bridge.getWebView().post(() -> this.bridge.getWebView().evaluateJavascript("window.dispatchEvent(new Event('fp-widget-toggle'))", null));
            pendingWidgetAction = null;
        }
    }

    private static boolean takeWidgetAction(Intent intent) {
        if (intent == null || !"toggle".equals(intent.getStringExtra("action"))) return false;
        pendingWidgetAction = "toggle";
        intent.removeExtra("action");
        return true;
    }

    private static class WidgetBridge {
        private final Context ctx;
        WidgetBridge(Context ctx) { this.ctx = ctx; }

        @JavascriptInterface
        public String takePendingAction() {
            String a = pendingWidgetAction;
            pendingWidgetAction = null;
            return a == null ? "" : a;
        }

        @JavascriptInterface
        public void updateWidget(String jsonPayload) {
            try {
                JSONObject obj = new JSONObject(jsonPayload);
                SharedPreferences.Editor ed = ctx.getSharedPreferences(FlowPomodoroWidgetProvider.PREFS, Context.MODE_PRIVATE).edit();
                ed.putInt("streak", obj.optInt("streak", 0));
                ed.putInt("fishAlive", obj.optInt("fishAlive", 0));
                ed.putInt("focusMinutesToday", obj.optInt("focusMinutesToday", 0));
                // read by FlowTimerWidgetProvider
                ed.putString("activeCategory", obj.optString("activeCategory", "Focus"));
                ed.putInt("plannedMinutes", obj.optInt("plannedMinutes", 25));
                ed.putBoolean("isRunning", obj.optBoolean("isRunning", false));
                ed.putBoolean("isBreak", obj.optBoolean("isBreak", false));
                ed.putLong("endsAt", obj.optLong("endsAt", 0));
                ed.putInt("remainingSeconds", obj.optInt("remainingSeconds", 0));
                ed.putInt("dailyGoalMinutes", obj.optInt("dailyGoalMinutes", 50));
                ed.putString("theme", obj.optString("theme", "ocean"));
                ed.putString("finleySpecies", obj.optString("finleySpecies", "lagon"));
                ed.putString("lastFocusDate", obj.optString("lastFocusDate", ""));
                ed.apply();

                Intent timerIntent = new Intent(ctx, FlowTimerWidgetProvider.class);
                timerIntent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                timerIntent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, AppWidgetManager.getInstance(ctx).getAppWidgetIds(new ComponentName(ctx, FlowTimerWidgetProvider.class)));
                ctx.sendBroadcast(timerIntent);

                Intent intent = new Intent(ctx, FlowPomodoroWidgetProvider.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                int[] ids = AppWidgetManager.getInstance(ctx).getAppWidgetIds(new ComponentName(ctx, FlowPomodoroWidgetProvider.class));
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids);
                ctx.sendBroadcast(intent);
            } catch (Exception ignored) {}
        }
    }
}
