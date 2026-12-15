package com.flowpomodoro.app;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.widget.RemoteViews;

public class FlowTimerWidgetProvider extends AppWidgetProvider {
    @Override
    public void onUpdate(Context context, AppWidgetManager appWidgetManager, int[] appWidgetIds) {
        SharedPreferences prefs = context.getSharedPreferences(FlowPomodoroWidgetProvider.PREFS, Context.MODE_PRIVATE);
        String cat = prefs.getString("activeCategory", "Focus");
        int mins = prefs.getInt("plannedMinutes", 25);
        boolean running = prefs.getBoolean("isRunning", false);

        for (int widgetId : appWidgetIds) {
            Intent intent = new Intent(context, MainActivity.class);
            intent.putExtra("action", "toggle");
            PendingIntent pendingIntent = PendingIntent.getActivity(
                context, 1, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
            );

            RemoteViews views = new RemoteViews(context.getPackageName(), android.R.layout.simple_list_item_2);
            views.setTextViewText(android.R.id.text1, "⏱️ " + cat + " • " + mins + ":00");
            views.setTextViewText(android.R.id.text2, running ? "⏸ Toucher pour arrêter" : "▶ Toucher pour lancer");
            views.setOnClickPendingIntent(android.R.id.text1, pendingIntent);
            views.setOnClickPendingIntent(android.R.id.text2, pendingIntent);
            appWidgetManager.updateAppWidget(widgetId, views);
        }
    }
}
