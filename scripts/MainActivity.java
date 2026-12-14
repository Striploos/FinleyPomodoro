package com.flowpomodoro.app;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.webkit.JavascriptInterface;
import com.getcapacitor.BridgeActivity;
import org.json.JSONObject;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        if (this.bridge != null && this.bridge.getWebView() != null) {
            this.bridge.getWebView().addJavascriptInterface(new WidgetBridge(this), "FlowAndroidWidget");
        }
    }

    private static class WidgetBridge {
        private final Context ctx;
        WidgetBridge(Context ctx) { this.ctx = ctx; }

        @JavascriptInterface
        public void updateWidget(String jsonPayload) {
            try {
                JSONObject obj = new JSONObject(jsonPayload);
                SharedPreferences.Editor ed = ctx.getSharedPreferences(FlowPomodoroWidgetProvider.PREFS, Context.MODE_PRIVATE).edit();
                ed.putInt("streak", obj.optInt("streak", 0));
                ed.putInt("fishAlive", obj.optInt("fishAlive", 0));
                ed.putInt("focusMinutesToday", obj.optInt("focusMinutesToday", 0));
                ed.apply();

                Intent intent = new Intent(ctx, FlowPomodoroWidgetProvider.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                int[] ids = AppWidgetManager.getInstance(ctx).getAppWidgetIds(new ComponentName(ctx, FlowPomodoroWidgetProvider.class));
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids);
                ctx.sendBroadcast(intent);
            } catch (Exception ignored) {}
        }
    }
}
