package com.flowpomodoro.app;

import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.widget.RemoteViews;

/** Série (4 x 2): the streak and today's goal, same card and button as the timer widget. */
public class FlowPomodoroWidgetProvider extends AppWidgetProvider {
    public static final String PREFS = "FlowPomodoroWidgetPrefs";

    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        RemoteViews views = FlowTimerWidgetProvider.render(context, false);
        for (int id : ids) manager.updateAppWidget(id, views);
    }
}
