package com.flowpomodoro.app;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.widget.RemoteViews;

public class FlowPomodoroWidgetProvider extends AppWidgetProvider {
    public static final String PREFS = "FlowPomodoroWidgetPrefs";

    @Override
    public void onUpdate(Context context, AppWidgetManager appWidgetManager, int[] appWidgetIds) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        int streak = prefs.getInt("streak", 0);
        int fishAlive = prefs.getInt("fishAlive", 0);
        int focusToday = prefs.getInt("focusMinutesToday", 0);

        for (int widgetId : appWidgetIds) {
            Intent intent = new Intent(context, MainActivity.class);
            intent.putExtra("focus", "start");
            PendingIntent pendingIntent = PendingIntent.getActivity(
                context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
            );

            RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.fp_widget);
            views.setTextViewText(R.id.widget_title, "Série de " + streak + (streak > 1 ? " jours" : " jour"));
            views.setTextViewText(R.id.widget_sub, focusToday + " min aujourd'hui, " + fishAlive + " poissons");
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent);
            appWidgetManager.updateAppWidget(widgetId, views);
        }
    }
}
