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

            RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.fp_widget);
            views.setTextViewText(R.id.widget_title, cat + "  " + mins + ":00");
            views.setTextViewText(R.id.widget_sub, running ? "Toucher pour mettre en pause" : "Toucher pour lancer");
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent);
            appWidgetManager.updateAppWidget(widgetId, views);
        }
    }
}
